# shellcheck shell=bash
# Shared by the scripts in this directory (sourced, not run).
# shellcheck disable=SC2034

# Live layout (README.md): the renderer and its data are in Proxmox CT 110
# "ski-tiles" (192.168.0.209); nginx and its tile caches are on server1
# (192.168.0.151). The build runs on CT 110.

# Machine-local settings (e.g. SKI_TILES_PURGE_SSH on CT 110), kept out of the
# repo: plain VAR=value lines, mode 0600 root:root. Optional.
SKI_TILES_ENV="${SKI_TILES_ENV:-/etc/ski-tiles.env}"
if [[ -e "$SKI_TILES_ENV" ]]; then
  if [[ -L "$SKI_TILES_ENV" || ! -f "$SKI_TILES_ENV" ]]; then
    echo "ERROR: $SKI_TILES_ENV must be a regular file (not a symlink)" >&2
    exit 1
  fi
  env_owner="$(stat -c '%u' "$SKI_TILES_ENV")"
  env_mode="$(stat -c '%a' "$SKI_TILES_ENV")"
  if [[ $EUID -eq 0 && "$env_owner" != "0" ]]; then
    echo "ERROR: $SKI_TILES_ENV must be owned by root (found uid $env_owner)" >&2
    exit 1
  fi
  if (( (8#$env_mode & 022) != 0 )); then
    echo "ERROR: $SKI_TILES_ENV must not be group/world-writable (mode $env_mode)" >&2
    exit 1
  fi
  if [[ -r "$SKI_TILES_ENV" ]]; then
    # shellcheck source=/dev/null
    source "$SKI_TILES_ENV"
  fi
fi

# Everything the tile service owns on the renderer's machine. On CT 110 this
# is an NFS share from OMV (/export/ski-tiles), passed in as mp0.
TILES_ROOT="${SKI_TILES_ROOT:-/srv/ski-tiles}"
DATA_DIR="$TILES_ROOT/data"       # mounted read-only into the container
BUILD_DIR="$TILES_ROOT/build"     # tools and downloads; safe to delete
# nginx cache on the nginx host. Only touched by build-basemap.sh when it
# exists locally (fresh single-host setup); see CACHE_PURGE_SSH below.
CACHE_ROOT=/var/cache/nginx/ski-tiles
# Render checks run on the renderer's machine, so loopback works (the port is
# published on all of the guest's interfaces, loopback included).
TILESERVER_URL="${SKI_TILES_TILESERVER_URL:-http://127.0.0.1:3078}"
PUBLIC_URL="${SKI_TILES_PUBLIC_URL:-https://falllineapp.co.uk}"

# Emptying the base tile cache on server1 after a rebuild on CT 110: SSH to
# server1 with a key whose authorized_keys entry there has a forced command
# (/usr/local/sbin/ski-tiles-purge-base) and from="192.168.0.209", so the key
# can do nothing else. The command sent is ignored by the forced command.
# Set these in the environment or in /etc/ski-tiles.env on CT 110:
#   SKI_TILES_PURGE_SSH  user@host on server1 that holds the key, e.g.
#                        <user>@192.168.0.151. Not set here on purpose: the
#                        account is whatever the operator put the key under.
#                        Empty means: no remote purge; the build warns.
#   SKI_TILES_PURGE_KEY  private key on CT 110 (default below).
CACHE_PURGE_SSH="${SKI_TILES_PURGE_SSH:-}"
CACHE_PURGE_KEY="${SKI_TILES_PURGE_KEY:-/root/.ssh/ski-tiles-purge}"
CACHE_PURGE_CMD=/usr/local/sbin/ski-tiles-purge-base

# The data directory is an NFS share that squashes ownership: tar must not try
# to give extracted files the owner recorded in the archive, or it fails.
export TAR_OPTIONS=--no-same-owner

log() { printf '%s %s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$*"; }
die() { log "ERROR: $*" >&2; exit 1; }
need() { command -v "$1" >/dev/null 2>&1 || die "$1 is required"; }

# True when the file starts with the PNG signature.
is_png() { [[ "$(head -c 8 "$1" | od -An -tx1 | tr -d ' \n')" == "89504e470d0a1a0a" ]]; }
