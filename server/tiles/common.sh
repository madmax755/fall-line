# shellcheck shell=bash
# Shared by the scripts in this directory (sourced, not run).
# shellcheck disable=SC2034

# Everything the tile service owns on the machine.
TILES_ROOT="${SKI_TILES_ROOT:-/srv/ski-tiles}"
DATA_DIR="$TILES_ROOT/data"       # mounted read-only into the container
BUILD_DIR="$TILES_ROOT/build"     # tools and downloads; safe to delete
CACHE_ROOT=/var/cache/nginx/ski-tiles
TILESERVER_URL=http://127.0.0.1:3078
PUBLIC_URL="${SKI_TILES_PUBLIC_URL:-https://ski-tracker.maxkendall.com}"

log() { printf '%s %s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$*"; }
die() { log "ERROR: $*" >&2; exit 1; }
need() { command -v "$1" >/dev/null 2>&1 || die "$1 is required"; }

# True when the file starts with the PNG signature.
is_png() { [[ "$(head -c 8 "$1" | od -An -tx1 | tr -d ' \n')" == "89504e470d0a1a0a" ]]; }
