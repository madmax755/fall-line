#!/bin/bash
# Idempotent deploy of the ski-tracker friend server on server1.
# Usage: ski-tracker-deploy /path/to/repo-checkout [commit-sha]
# Copies repo/server/* into /opt/ski-tracker-server, restarts ski-tracker.service,
# health-checks, and rolls back the code (not group data) if health fails.
set -euo pipefail

SRC_ROOT="${1:-}"
COMMIT="${2:-unknown}"
APP_DIR=/opt/ski-tracker-server
DATA_DIR=/var/lib/ski-tracker
BACKUP_ROOT=/var/backups/ski-tracker-server
SERVICE=ski-tracker.service
HEALTH_URL=http://127.0.0.1:3077/health
HEALTH_RETRIES=15
HEALTH_SLEEP=0.4

log() { printf '%s %s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$*"; }
die() { log "ERROR: $*"; exit 1; }

[[ $EUID -eq 0 ]] || die "must run as root (via sudo)"
[[ -n "$SRC_ROOT" && -d "$SRC_ROOT" ]] || die "usage: ski-tracker-deploy /path/to/repo-checkout [commit-sha]"

SRC="$SRC_ROOT/server"
if [[ ! -f "$SRC/server.js" ]]; then
  # Allow passing the server/ directory itself.
  if [[ -f "$SRC_ROOT/server.js" ]]; then
    SRC="$SRC_ROOT"
  else
    die "no server.js under $SRC_ROOT/server or $SRC_ROOT"
  fi
fi
[[ -f "$SRC/server.js" ]] || die "missing $SRC/server.js"

command -v rsync >/dev/null || die "rsync is required"
command -v curl >/dev/null || die "curl is required"
command -v /usr/bin/node >/dev/null || die "/usr/bin/node is required"
/usr/bin/node --check "$SRC/server.js" || die "syntax check failed for $SRC/server.js"

fingerprint_state() {
  if [[ -f "$DATA_DIR/state.json" ]]; then
    sha256sum "$DATA_DIR/state.json" | awk '{print $1}'
  else
    echo "missing"
  fi
}

group_summary() {
  python3 - <<'PY'
import json, hashlib
from pathlib import Path
p = Path("/var/lib/ski-tracker/state.json")
if not p.exists():
    print("groups=0 state=missing id_hash=none parse=missing")
    raise SystemExit
try:
    d = json.loads(p.read_text())
except Exception:
    print(f"groups=0 state=corrupt id_hash=none parse=bad bytes={p.stat().st_size}")
    raise SystemExit
if not isinstance(d, dict) or not isinstance(d.get("groups"), (list, dict)):
    print(f"groups=0 state=bad_shape id_hash=none parse=bad bytes={p.stat().st_size}")
    raise SystemExit
groups = d.get("groups") or []
n = len(groups)
# hash identities only — never print codes or tokens
ids = []
if isinstance(groups, list):
    for g in groups:
        if isinstance(g, dict):
            ids.append(str(g.get("id") or g.get("code") or ""))
        else:
            ids.append("")
else:
    ids = list(groups.keys())
    n = len(ids)
h = hashlib.sha256("\n".join(sorted(ids)).encode()).hexdigest()[:16]
print(f"groups={n} id_hash={h} parse=ok version={d.get('version')} bytes={p.stat().st_size}")
PY
}

health_ok() {
  local body
  body="$(curl -sS -m 3 --noproxy '*' "$HEALTH_URL" || true)"
  [[ "$body" == '{"ok":true}' ]]
}

wait_health() {
  local i
  for i in $(seq 1 "$HEALTH_RETRIES"); do
    if health_ok; then
      return 0
    fi
    sleep "$HEALTH_SLEEP"
  done
  return 1
}

restore_code() {
  local bak="$1"
  log "rolling back code from $bak"
  rsync -a --delete "$bak/" "$APP_DIR/"
  chown -R ski-tracker:ski-tracker "$APP_DIR"
  chmod 2775 "$APP_DIR"
}

restore_from() {
  local bak="$1"
  restore_code "$bak"
  systemctl restart "$SERVICE"
  if wait_health; then
    log "rollback health check passed"
  else
    log "rollback health check FAILED"
  fi
}

restore_state_atomic() {
  local src="$1"
  local tmp
  tmp="$(mktemp "$DATA_DIR/state.json.restore.XXXXXX")"
  cp -a "$src" "$tmp"
  chown ski-tracker:ski-tracker "$tmp"
  chmod 600 "$tmp"
  mv -f "$tmp" "$DATA_DIR/state.json"
}

# Record pre-deploy group data so we can confirm it survived. Never modify DATA_DIR.
pre_fp="$(fingerprint_state)"
pre_sum="$(group_summary)"
log "pre-deploy state $pre_sum sha256=$pre_fp"

STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
BAK="$BACKUP_ROOT/$STAMP"
mkdir -p "$BACKUP_ROOT"
# Backup current code only (not group data).
rsync -a --delete "$APP_DIR/" "$BAK/"
log "backed up $APP_DIR -> $BAK"

# Optional: also snapshot state.json next to the backup, for disaster recovery only.
if [[ -f "$DATA_DIR/state.json" ]]; then
  mkdir -p "$BAK.data"
  cp -a "$DATA_DIR/state.json" "$BAK.data/state.json"
  chmod 600 "$BAK.data/state.json"
fi

# Stage into a temp dir then rsync, so a partial copy cannot leave a broken tree mid-way.
STAGE="$(mktemp -d /tmp/ski-tracker-stage.XXXXXX)"
trap 'rm -rf "$STAGE"' EXIT
rsync -a --exclude 'node_modules' --exclude '.git' "$SRC/" "$STAGE/"
# Keep existing local-only files (placeholder backups, old package.json) if the
# incoming tree has no replacement.
if [[ ! -f "$STAGE/package.json" && -f "$APP_DIR/package.json" ]]; then
  cp -a "$APP_DIR/package.json" "$STAGE/package.json"
fi
printf 'commit=%s\ndeployed_at=%s\n' "$COMMIT" "$STAMP" > "$STAGE/DEPLOYED"
chown -R ski-tracker:ski-tracker "$STAGE"
chmod 2775 "$STAGE"

rsync -a --delete \
  --exclude 'DEPLOYED' \
  --exclude '*.placeholder-bak' \
  "$STAGE/" "$APP_DIR/"
cp -a "$STAGE/DEPLOYED" "$APP_DIR/DEPLOYED"
chown -R ski-tracker:ski-tracker "$APP_DIR"
chmod 2775 "$APP_DIR"
# State dir must stay exclusive to the service.
# (We never rsync into DATA_DIR.)

log "restarting $SERVICE"
restart_epoch="$(date +%s)"
if ! systemctl restart "$SERVICE" || ! wait_health; then
  log "health check failed after deploy of $COMMIT"
  restore_from "$BAK"
  die "deploy of $COMMIT failed health check; rolled back to $BAK"
fi

post_fp="$(fingerprint_state)"
post_sum="$(group_summary)"
log "post-deploy state $post_sum sha256=$post_fp"
if [[ "$pre_fp" != "$post_fp" ]]; then
  # Only roll back state if the file became corrupt or unexpectedly dropped from
  # non-empty to zero without a startup purge log. Benign purges and live client
  # writes during startup must not trigger a false rollback.
  pre_n="${pre_sum##*groups=}"; pre_n="${pre_n%% *}"
  post_n="${post_sum##*groups=}"; post_n="${post_n%% *}"
  pre_parse="$(echo "$pre_sum" | sed -n 's/.*parse=\([^ ]*\).*/\1/p')"
  post_parse="$(echo "$post_sum" | sed -n 's/.*parse=\([^ ]*\).*/\1/p')"
  need_state_rollback=0
  if [[ "$pre_parse" == "ok" && "$post_parse" != "ok" ]]; then
    log "state.json became unreadable after deploy ($post_sum)"
    need_state_rollback=1
  elif [[ "$pre_parse" == "ok" && "$pre_n" -gt 0 && "$post_n" -eq 0 ]]; then
    if journalctl -u "$SERVICE" --since "@$restart_epoch" --no-pager 2>/dev/null |
        grep -E 'purged [1-9][0-9]* groups,' >/dev/null; then
      log "state.json went from $pre_n to 0 groups during startup purge; not rolling back"
    else
      log "state.json dropped from $pre_n to 0 groups without purge log"
      need_state_rollback=1
    fi
  else
    log "state.json changed after deploy ($pre_sum -> $post_sum); leaving live state intact"
  fi

  if (( need_state_rollback )); then
    # Stop service BEFORE restoring state.json so shutdown snapshot cannot overwrite the backup.
    systemctl stop "$SERVICE" || die "could not stop $SERVICE for state rollback"
    restore_code "$BAK"
    if [[ -f "$BAK.data/state.json" ]]; then
      restore_state_atomic "$BAK.data/state.json"
      log "restored state.json from $BAK.data/state.json"
    fi
    systemctl start "$SERVICE"
    wait_health || log "rollback health check FAILED"
    die "deploy of $COMMIT corrupted group data; rolled back"
  fi
fi

# Rotate code backups and .data snapshots separately (keep 7 each; drop .data older than 7 days).
ls -1dt "$BACKUP_ROOT"/20*Z 2>/dev/null | tail -n +8 | xargs -r rm -rf
ls -1dt "$BACKUP_ROOT"/20*.data 2>/dev/null | tail -n +8 | xargs -r rm -rf
find "$BACKUP_ROOT" -maxdepth 1 -name '20*.data' -mtime +7 -exec rm -rf {} + 2>/dev/null || true

log "deploy $COMMIT ok"
log "local health: $(curl -sS -m 3 --noproxy '*' "$HEALTH_URL")"
