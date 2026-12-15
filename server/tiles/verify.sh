#!/bin/bash
# Check the tile service from the outside, as the app sees it.
#
#   ./verify.sh [base-url]        default https://ski-tracker.maxkendall.com
#
# Needs no privileges and changes nothing. Exit status 0 only if all pass.
set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "$HERE/common.sh"
BASE="${1:-$PUBLIC_URL}"
BASE="${BASE%/}"
UA="ski-tiles-verify/1.0"

need curl
tmp="$(mktemp -d)"
trap 'rm -rf "${tmp:?}"' EXIT
fail=0

ok() { printf 'ok    %s\n' "$*"; }
bad() { printf 'FAIL  %s\n' "$*"; fail=1; }

# tile <what> <path> <min bytes>: 200, image/png, PNG signature, at least that big.
tile() {
  local what="$1" path="$2" min="$3" out="$tmp/tile" meta code type size cache
  meta="$(curl -sS -m 60 -A "$UA" -o "$out" -D "$tmp/headers" -w '%{http_code} %{content_type} %{size_download}' "$BASE$path" 2>"$tmp/err")" || {
    bad "$what: $path: $(head -1 "$tmp/err")"
    return
  }
  read -r code type size <<<"$meta"
  cache="$(tr -d '\r' <"$tmp/headers" | awk -F': ' 'tolower($1) == "x-cache-status" {print $2}')"
  if [[ "$code" != 200 ]]; then
    bad "$what: $path: HTTP $code"
  elif [[ "$type" != image/png* ]]; then
    bad "$what: $path: content type '$type', not image/png"
  elif ! is_png "$out"; then
    bad "$what: $path: not a PNG file"
  elif (( size < min )); then
    bad "$what: $path: only $size bytes (expected at least $min): an empty tile?"
  else
    ok "$what: $path ($size bytes, cache ${cache:-?})"
  fi
}

# status <what> <path> <expected code> [text the body must contain]
status() {
  local what="$1" path="$2" want="$3" needle="${4:-}" code
  code="$(curl -sS -m 30 -A "$UA" -o "$tmp/body" -w '%{http_code}' "$BASE$path" 2>/dev/null)" || code=000
  if [[ "$code" != "$want" ]]; then
    bad "$what: $path: HTTP $code (expected $want)"
  elif [[ -n "$needle" ]] && ! grep -qF "$needle" "$tmp/body"; then
    bad "$what: $path: answer does not contain '$needle'"
  else
    ok "$what: $path (HTTP $code)"
  fi
}

echo "Checking $BASE"
# Base map. Chamonix: 45.92 N, 6.87 E.
tile "base map, the world" /tiles/base/0/0/0.png 5000
tile "base map, Chamonix z14" /tiles/base/14/8504/5833.png 5000
tile "base map, Chamonix z17 (drawn from z15 data)" /tiles/base/17/68037/46671.png 3000
# Relief.
tile "relief, Chamonix z12" /tiles/terrain/12/2126/1458.png 20000
# What must not be served.
status "zoom 19 is refused" /tiles/base/19/0/0.png 404
status "relief deeper than zoom 12 is refused" /tiles/terrain/13/4252/2916.png 404
status "other paths under /tiles/base/ are refused" /tiles/base/styles/base/style.json 404
# The rest of the site is as before.
status "friend server health" /health 200 '"ok":true'
status "friend API still reaches Node (its JSON 404)" /api/ 404 '"error"'
status "privacy page" /privacy/ 200

if (( fail )); then
  echo "Some checks failed."
  exit 1
fi
echo "All checks passed."
