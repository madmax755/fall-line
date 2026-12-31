#!/usr/bin/env bash
# Send a one-shot ntfy alert. Needs NTFY_URL and NTFY_TOPIC; NTFY_TOKEN if the
# topic is protected. Never force-merge on the back of a failed alert.
# Usage: tool/ci_alert.sh "Title" "body"
set -euo pipefail

title="${1:-ski-tracker CI}"
body="${2:-}"

if [[ -z "${NTFY_URL:-}" || -z "${NTFY_TOPIC:-}" ]]; then
  echo "::warning::NTFY_URL or NTFY_TOPIC is not set; cannot send alert: $title" >&2
  exit 0
fi

url="${NTFY_URL%/}/${NTFY_TOPIC}"
headers=(
  -A "ski-tracker-ci/1.0"
  -H "Title: ${title}"
  -H "Priority: high"
  -H "Tags: warning,ski-tracker"
  -H "Content-Type: text/plain; charset=utf-8"
)
if [[ -n "${NTFY_TOKEN:-}" ]]; then
  escaped_token="${NTFY_TOKEN//\\/\\\\}"
  escaped_token="${escaped_token//\"/\\\"}"
  ok=0
  if printf 'header = "Authorization: Bearer %s"\n' "$escaped_token" | \
    curl -sS --fail --connect-timeout 10 --max-time 20 -o /dev/null --config - "${headers[@]}" -d "$body" "$url"; then
    ok=1
  fi
else
  ok=0
  if curl -sS --fail --connect-timeout 10 --max-time 20 -o /dev/null "${headers[@]}" -d "$body" "$url"; then
    ok=1
  fi
fi

if [[ "$ok" -eq 1 ]]; then
  echo "Sent ntfy alert: $title" >&2
else
  echo "::warning::ntfy alert failed to send: $title" >&2
fi
exit 0
