#!/bin/bash
# One-time setup of the map tile service on ONE fresh host that runs both
# nginx and the tileserver-gl container. Safe to run again on such a host.
#
#   sudo ./install.sh
#
# NOT for the live servers. The live setup is split (README.md): the renderer
# is in Proxmox CT 110 (192.168.0.209), nginx and its caches on server1. This
# script would overwrite server1's live nginx files with these, so it refuses
# when it finds that setup; FORCE_FRESH_INSTALL=1 overrides (do not, there).
#
# Creates the directories, installs the nginx files and checks the nginx
# configuration. It does NOT edit the site's server block and does NOT reload
# nginx: it prints the two things left to do by hand.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "$HERE/common.sh"

VHOST=/etc/nginx/sites-available/ski-tracker.maxkendall.com
HTTP_CONF=/etc/nginx/conf.d/ski-tiles.conf
SNIPPET=/etc/nginx/snippets/ski-tiles.conf
INCLUDE_LINE="include $SNIPPET;"
LIVE_RENDERER=192.168.0.209

log "WARNING: install.sh is for a FRESH single-host setup only, never for the live servers"
live=""
if [[ -f "$SNIPPET" ]] && grep -qF "$LIVE_RENDERER" "$SNIPPET"; then
  live="$SNIPPET proxies to the renderer in CT 110 ($LIVE_RENDERER)"
elif [[ "$(hostname -s 2>/dev/null || true)" == ski-tiles ]] || [[ "$(hostname -I 2>/dev/null || true)" == *"$LIVE_RENDERER"* ]]; then
  live="this is CT 110 \"ski-tiles\", the live renderer"
fi
if [[ -n "$live" && "${FORCE_FRESH_INSTALL:-}" != 1 ]]; then
  die "refusing: the live split tile setup is here ($live). install.sh would overwrite live files and can break the base map. See README.md for rebuilds; set FORCE_FRESH_INSTALL=1 only on a host you mean to set up from scratch"
fi
if [[ -n "$live" ]]; then log "FORCE_FRESH_INSTALL=1: going on although $live"; fi

[[ $EUID -eq 0 ]] || die "must run as root (sudo)"
need nginx; need docker; need curl; need node
docker compose version >/dev/null 2>&1 || die "the docker compose plugin is required"
[[ -d /etc/nginx/conf.d ]] || die "/etc/nginx/conf.d is missing: is this the nginx host?"

# The container runs as an unprivileged user and only reads: world-readable.
install -d -m 755 "$TILES_ROOT" "$DATA_DIR" "$BUILD_DIR"
# nginx's cache manager runs as the nginx worker user.
NGINX_USER="$(awk '$1 == "user" {gsub(";", "", $2); print $2; exit}' /etc/nginx/nginx.conf 2>/dev/null || true)"
NGINX_USER="${NGINX_USER:-www-data}"
install -d -m 755 /var/cache/nginx
install -d -m 700 -o "$NGINX_USER" -g "$NGINX_USER" "$CACHE_ROOT" "$CACHE_ROOT/base" "$CACHE_ROOT/terrain"
log "directories ready: $TILES_ROOT, $CACHE_ROOT (cache owner $NGINX_USER)"

# Put a file in place, but take it out again if nginx does not accept it, so
# a mistake here can never stop the next reload of the other sites.
place() {
  local src="$1" dest="$2" backup=""
  if [[ -f "$dest" ]] && cmp -s "$src" "$dest"; then
    log "unchanged: $dest"
    return 0
  fi
  if [[ -f "$dest" ]]; then
    backup="$dest.bak-$(date -u +%Y%m%dT%H%M%SZ)"
    cp -a "$dest" "$backup"
  fi
  install -m 644 "$src" "$dest"
  if nginx -t 2>/dev/null; then
    log "installed: $dest"
    # A *.conf backup inside conf.d would be loaded too; it has served its purpose.
    if [[ -n "$backup" ]]; then rm -f "$backup"; fi
  else
    if [[ -n "$backup" ]]; then mv "$backup" "$dest"; else rm -f "$dest"; fi
    nginx -t || true
    die "nginx does not accept $(basename "$src"); $dest was put back as it was"
  fi
}

install -d -m 755 /etc/nginx/snippets
nginx -t 2>/dev/null || die "nginx -t fails before anything was changed; fix that first"
place "$HERE/nginx-tiles-http.conf" "$HTTP_CONF"
# The repo file proxies to the live renderer in CT 110; on a single host the
# renderer is this machine's own port 3078.
fresh_snippet="$(mktemp)"
trap 'rm -f "$fresh_snippet"' EXIT
sed "s|http://$LIVE_RENDERER:3078/|http://127.0.0.1:3078/|" "$HERE/nginx-tiles.conf" > "$fresh_snippet"
grep -qF "http://127.0.0.1:3078/styles/base/" "$fresh_snippet" || die "could not point nginx-tiles.conf at 127.0.0.1:3078"
place "$fresh_snippet" "$SNIPPET"

echo
if [[ -f "$VHOST" ]] && grep -qF "$INCLUDE_LINE" "$VHOST"; then
  log "the server block already includes the tile locations"
  echo "Left to do:"
  echo "  1. sudo nginx -t && sudo systemctl reload nginx     (if the files above changed)"
  echo "  2. sudo $HERE/build-basemap.sh                      (first build: about 27 GB, needs 40 GB free)"
else
  echo "Left to do by hand:"
  echo "  1. Add this line inside the server { } block that has the /api/ location in"
  echo "     $VHOST"
  echo "     (next to the other locations; it only adds /tiles/base/ and /tiles/terrain/):"
  echo
  echo "         $INCLUDE_LINE"
  echo
  echo "  2. sudo nginx -t && sudo systemctl reload nginx     (reload only if the test passes)"
  echo "  3. sudo $HERE/build-basemap.sh                      (first build: about 27 GB, needs 40 GB free)"
fi
echo "Then: $HERE/verify.sh"
echo
echo "Note: docker-compose.yml publishes port 3078 on every interface (the live renderer"
echo "needs that for server1). On a single host, firewall it (DOCKER-USER chain) or change it"
echo "to \"127.0.0.1:3078:8080\" locally."
