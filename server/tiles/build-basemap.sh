#!/bin/bash
# Build (or refresh) the base map tileserver-gl renders. Runs where the
# container runs: in the live setup that is CT 110, from the Proxmox host:
#
#   pct exec 110 -- /opt/ski-tracker-server/tiles/build-basemap.sh
#   pct exec 110 -- /opt/ski-tracker-server/tiles/build-basemap.sh --style-only
#
# (CT 110's copy of these scripts is NOT updated by server deploys; see
# README.md.) Modes:
#
#   sudo ./build-basemap.sh              full build: data, style, restart, purge
#   sudo ./build-basemap.sh --style-only keep the data, redo style/fonts/config
#        ./build-basemap.sh --dry-run    only say how big the extract would be
#
# The nginx cache of base tiles lives on server1; it is emptied over SSH
# (CACHE_PURGE_SSH / CACHE_PURGE_KEY in common.sh). If that is not set up the
# build still succeeds and says what to run on server1 by hand.
#
# Safe to run again at any time. The running map keeps being served from the
# old data until the new extract is complete; if the server does not render
# with the new data, the old data is put back.
#
# Environment (all optional):
#   BUILD_DATE=YYYYMMDD   Protomaps daily build to use (default: newest found)
#   MAXZOOM=15            deepest zoom of the regional extract
#   WORLD_MAXZOOM=7       deepest zoom of the whole-world overview
#   SKI_TILES_ROOT=/srv/ski-tiles
#   SKI_TILES_PURGE_SSH=user@192.168.0.151   where to empty the base tile cache
#   SKI_TILES_PURGE_KEY=/root/.ssh/ski-tiles-purge
#   REGIONS_FILE=...      another area than regions.geojson (for trying things
#                         out; set MIN_EXTRACT_MB=1 with a small one)
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "$HERE/common.sh"

# Pinned versions. Change them here, on purpose, and run the build again.
PMTILES_VERSION=1.31.2
PMTILES_SHA256_x86_64=3ed7dbf4ec2e6dfe5e25b6f70d1ffc932729f93c86db353bf514dd71010a312f
PMTILES_SHA256_arm64=f8bd47e7ea866863489cad588fbaf2f31f42e5821f7a03f009b3769f05801cb1
BASEMAPS_VERSION=5.7.2            # npm @protomaps/basemaps: the style
BASEMAPS_SHA256=2d5d41b29cdd2364f7092ad439bd9d170b4f38cbec8858cefbe84d0f98125ce6
ASSETS_COMMIT=028c18f713baecad011301ff7a69acc39bcc2ae7   # protomaps/basemaps-assets: fonts, sprites
# Optional SHA-256 pin for the basemaps-assets tarball. Set this after
# verifying the archive on CT 110 (`sha256sum assets.tgz`).
ASSETS_SHA256="${ASSETS_SHA256:-}"
SPRITE_SET=sprites/v4/light       # what basemaps 5.x draws its icons from

MAXZOOM="${MAXZOOM:-15}"
WORLD_MAXZOOM="${WORLD_MAXZOOM:-7}"
export WORLD_MAXZOOM
PLANET_BASE=https://build.protomaps.com
REGIONS="${REGIONS_FILE:-$HERE/regions.geojson}"
MIN_EXTRACT_MB="${MIN_EXTRACT_MB:-1024}"
COMPOSE=(docker compose -f "$HERE/docker-compose.yml" -p ski-tiles)

MODE=full
case "${1:-}" in
  "") ;;
  --style-only) MODE=style ;;
  --dry-run) MODE=dry ;;
  *) die "usage: $0 [--style-only|--dry-run]" ;;
esac

need curl; need tar; need sha256sum
# Every tar below also reads TAR_OPTIONS (common.sh exports --no-same-owner,
# which the NFS share on CT 110 needs).
[[ -f "$REGIONS" ]] || die "missing $REGIONS"

if [[ "$MODE" == dry ]]; then
  BUILD_DIR="$(mktemp -d /tmp/ski-tiles-dry.XXXXXX)"
  trap 'rm -rf "${BUILD_DIR:?}"' EXIT
else
  [[ $EUID -eq 0 ]] || die "must run as root (sudo); --dry-run does not need it"
  need docker; need node; need flock
  [[ -d "$DATA_DIR" ]] || die "$DATA_DIR is missing: run install.sh first"
  exec 9>"$TILES_ROOT/.build.lock"
  flock -n 9 || die "another build is running"
fi
mkdir -p "$BUILD_DIR"

# Replace directory $2 with directory $1 (same file system).
swap_dir() {
  local new="$1" dest="$2"
  rm -rf "${dest:?}.old"
  if [[ -e "$dest" ]]; then mv "$dest" "$dest.old"; fi
  mv "$new" "$dest"
  rm -rf "${dest:?}.old"
}

# --- pmtiles CLI ------------------------------------------------------------
fetch_pmtiles() {
  local arch sum dir="$BUILD_DIR/pmtiles-$PMTILES_VERSION"
  PMTILES="$dir/pmtiles"
  [[ -x "$PMTILES" ]] && return 0
  case "$(uname -m)" in
    x86_64) arch=x86_64; sum=$PMTILES_SHA256_x86_64 ;;
    aarch64 | arm64) arch=arm64; sum=$PMTILES_SHA256_arm64 ;;
    *) die "no pmtiles build pinned for $(uname -m)" ;;
  esac
  log "downloading pmtiles $PMTILES_VERSION ($arch)"
  rm -rf "${dir:?}.part"
  mkdir -p "$dir.part"
  curl -fsSL --retry 3 -o "$dir.part/pmtiles.tgz" \
    "https://github.com/protomaps/go-pmtiles/releases/download/v$PMTILES_VERSION/go-pmtiles_${PMTILES_VERSION}_Linux_$arch.tar.gz"
  echo "$sum  $dir.part/pmtiles.tgz" | sha256sum -c --quiet - || die "pmtiles download does not match its pinned checksum"
  tar -xzf "$dir.part/pmtiles.tgz" -C "$dir.part" pmtiles
  rm -f "$dir.part/pmtiles.tgz"
  swap_dir "$dir.part" "$dir"
}

# --- newest Protomaps daily build --------------------------------------------
pick_build() {
  if [[ -n "${BUILD_DATE:-}" ]]; then
    [[ "$BUILD_DATE" =~ ^[0-9]{8}$ ]] || die "BUILD_DATE must be YYYYMMDD"
    curl -fsSI -m 30 -o /dev/null "$PLANET_BASE/$BUILD_DATE.pmtiles" || die "no build $BUILD_DATE at $PLANET_BASE"
    return 0
  fi
  local i d
  for i in $(seq 0 9); do
    d="$(date -u -d "-$i day" +%Y%m%d)"
    if curl -fsSI -m 30 -o /dev/null "$PLANET_BASE/$d.pmtiles" 2>/dev/null; then
      BUILD_DATE="$d"
      return 0
    fi
  done
  die "no Protomaps build found for the last 10 days at $PLANET_BASE"
}

# extract <output> <maxzoom> [more pmtiles flags]: range requests only, the
# planet (over 100 GB) is never downloaded.
extract() {
  local out="$1" maxzoom="$2"
  shift 2
  "$PMTILES" extract "$PLANET_BASE/$BUILD_DATE.pmtiles" "$out" --maxzoom="$maxzoom" --download-threads=4 "$@"
}

# --- style, fonts, sprites, config -------------------------------------------
build_style() {
  local pkg="$BUILD_DIR/basemaps-$BASEMAPS_VERSION" assets="$BUILD_DIR/assets-$ASSETS_COMMIT" stage="$BUILD_DIR/stage"
  if [[ ! -f "$pkg/dist/esm/index.js" ]]; then
    log "downloading @protomaps/basemaps $BASEMAPS_VERSION"
    rm -rf "${pkg:?}.part"
    mkdir -p "$pkg.part"
    curl -fsSL --retry 3 -o "$pkg.part/pkg.tgz" "https://registry.npmjs.org/@protomaps/basemaps/-/basemaps-$BASEMAPS_VERSION.tgz"
    echo "$BASEMAPS_SHA256  $pkg.part/pkg.tgz" | sha256sum -c --quiet - || die "basemaps download does not match its pinned checksum"
    tar -xzf "$pkg.part/pkg.tgz" -C "$pkg.part" --strip-components=1
    rm -f "$pkg.part/pkg.tgz"
    swap_dir "$pkg.part" "$pkg"
  fi
  if [[ ! -f "$assets/$SPRITE_SET.png" ]]; then
    log "downloading fonts and sprites (protomaps/basemaps-assets ${ASSETS_COMMIT:0:12})"
    rm -rf "${assets:?}.part"
    mkdir -p "$assets.part"
    curl -fsSL --retry 3 -o "$assets.part/assets.tgz" "https://codeload.github.com/protomaps/basemaps-assets/tar.gz/$ASSETS_COMMIT"
    if [[ -n "$ASSETS_SHA256" ]]; then
      echo "$ASSETS_SHA256  $assets.part/assets.tgz" | sha256sum -c --quiet - || die "basemaps-assets download does not match its pinned checksum"
    else
      log "WARNING: ASSETS_SHA256 is not pinned; verify archive SHA-256 ($(sha256sum "$assets.part/assets.tgz" | awk '{print $1}')) and pin it in build-basemap.sh"
    fi
    tar -xzf "$assets.part/assets.tgz" -C "$assets.part" --strip-components=1
    rm -f "$assets.part/assets.tgz"
    swap_dir "$assets.part" "$assets"
  fi

  rm -rf "${stage:?}"
  mkdir -p "$stage/styles" "$stage/sprites" "$stage/fonts"
  local summary
  summary="$(node "$HERE/gen-style.mjs" "$pkg" "$stage/styles/base.json")"
  log "style: $summary"
  # The style names its fonts; every one must be on disk, tileserver-gl has
  # no other place to get glyphs from.
  local f
  while IFS= read -r f; do
    [[ -n "$f" ]] || continue
    [[ -f "$assets/fonts/$f/0-255.pbf" ]] || die "the style uses font '$f', which is not in basemaps-assets"
    cp -r "$assets/fonts/$f" "$stage/fonts/"
  done < <(printf '%s\n' "${summary#*fonts: }" | sed 's/, /\n/g')
  cp "$assets/fonts/OFL.txt" "$stage/fonts/" 2>/dev/null || true
  # "sprite": "{style}" in the style means sprites/base(.json|.png|@2x...).
  local ext
  for ext in .json .png @2x.json @2x.png; do
    cp "$assets/$SPRITE_SET$ext" "$stage/sprites/base$ext"
  done

  # allowedHosts: nginx on server1 sends "Host: 127.0.0.1" (nginx-tiles.conf),
  # and the render checks here use 127.0.0.1, so 192.168.0.209 is not needed.
  # Add it only if nginx is ever changed to pass the upstream's own address.
  cat > "$stage/config.json" <<'JSON'
{
  "options": {
    "paths": { "root": "/data", "fonts": "fonts", "sprites": "sprites", "styles": "styles", "pmtiles": "", "mbtiles": "" },
    "allowedHosts": "127.0.0.1,localhost",
    "maxScaleFactor": 1,
    "maxSize": 1024,
    "tileMargin": 64,
    "serveAllFonts": false,
    "serveAllStyles": false,
    "serveStaticMaps": false,
    "minRendererPoolSizes": [2],
    "maxRendererPoolSizes": [4]
  },
  "styles": {
    "base": {
      "style": "base.json",
      "serve_rendered": true,
      "serve_data": false,
      "tilejson": {
        "format": "png",
        "attribution": "© OpenStreetMap contributors (ODbL), Protomaps"
      }
    }
  },
  "data": {
    "world": { "pmtiles": "world.pmtiles" },
    "basemap": { "pmtiles": "basemap.pmtiles" }
  }
}
JSON

  # Swap the small files in. tileserver-gl reads them at start only.
  local d
  for d in styles sprites fonts; do
    swap_dir "$stage/$d" "$DATA_DIR/$d"
  done
  mv "$stage/config.json" "$DATA_DIR/config.json"
  chmod -R a+rX "$DATA_DIR"
}

# --- container ---------------------------------------------------------------
# Start (or restart) tileserver-gl and wait until it really draws: the world
# at zoom 0 and a tile inside the regions (Chamonix, zoom 14).
restart_and_check() {
  local i tmp
  tmp="$(mktemp)"
  "${COMPOSE[@]}" up -d --force-recreate --remove-orphans >/dev/null
  for i in $(seq 1 60); do
    if curl -fsS -m 20 -o "$tmp" "$TILESERVER_URL/styles/base/0/0/0.png" 2>/dev/null && is_png "$tmp" &&
      curl -fsS -m 30 -o "$tmp" "$TILESERVER_URL/styles/base/14/8504/5833.png" 2>/dev/null && is_png "$tmp" &&
      (( $(stat -c %s "$tmp") > 2000 )); then
      rm -f "$tmp"
      return 0
    fi
    sleep 2
  done
  rm -f "$tmp"
  return 1
}

purge_base_cache() {
  # Only the base map: relief tiles never change. nginx copes with files
  # vanishing from a cache directory; it fetches them again when asked.
  # Never fails the build: the new map is already live, the cache only
  # delays it (tiles are kept 30 days).
  if [[ -n "$CACHE_PURGE_SSH" ]]; then
    # The key's forced command on server1 runs ski-tiles-purge-base whatever
    # is sent; the command is named here only for the log on the far side.
    if ssh -i "$CACHE_PURGE_KEY" -o IdentitiesOnly=yes -o BatchMode=yes \
      -o ConnectTimeout=15 "$CACHE_PURGE_SSH" "$CACHE_PURGE_CMD" </dev/null; then
      log "emptied the nginx cache of base map tiles on $CACHE_PURGE_SSH"
      return 0
    fi
    log "WARNING: the cache purge over SSH ($CACHE_PURGE_SSH, key $CACHE_PURGE_KEY) failed;" \
      "run sudo $CACHE_PURGE_CMD on server1 by hand"
    return 0
  fi
  if [[ -d "$CACHE_ROOT/base" ]]; then
    # nginx on this machine (fresh single-host setup).
    find "$CACHE_ROOT/base" -mindepth 1 -type f -delete
    log "emptied the nginx cache of base map tiles"
    return 0
  fi
  log "WARNING: base tile cache NOT emptied: SKI_TILES_PURGE_SSH is not set and there is no" \
    "$CACHE_ROOT/base here. Run sudo $CACHE_PURGE_CMD on server1, or old tiles stay up to 30 days"
}

# -----------------------------------------------------------------------------
fetch_pmtiles

if [[ "$MODE" == dry ]]; then
  pick_build
  log "Protomaps build $BUILD_DATE, regions of $(basename "$REGIONS"), zoom 0-$MAXZOOM:"
  extract "$BUILD_DIR/x.pmtiles" "$MAXZOOM" --region="$REGIONS" --dry-run 2>&1 | grep -E "archive size|tile entries" || true
  log "whole world, zoom 0-$WORLD_MAXZOOM:"
  extract "$BUILD_DIR/x.pmtiles" "$WORLD_MAXZOOM" --dry-run 2>&1 | grep -E "archive size|tile entries" || true
  exit 0
fi

if [[ "$MODE" == style ]]; then
  [[ -s "$DATA_DIR/basemap.pmtiles" && -s "$DATA_DIR/world.pmtiles" ]] || die "no data yet: run a full build first"
  build_style
  restart_and_check || die "tileserver-gl does not render with the new style (docker logs ski-tiles)"
  purge_base_cache
  log "style rebuilt"
  exit 0
fi

pick_build
log "using Protomaps build $BUILD_DATE"

# Room for the new extract next to the old one.
avail_kb="$(df -Pk "$DATA_DIR" | awk 'NR==2 {print $4}')"
(( avail_kb > 40 * 1024 * 1024 )) || die "less than 40 GB free under $DATA_DIR ($((avail_kb / 1024 / 1024)) GB): the extract is about 27 GB and is written beside the one in use"

rm -f "$DATA_DIR"/world.pmtiles.new "$DATA_DIR"/basemap.pmtiles.new
log "extracting the world overview (zoom 0-$WORLD_MAXZOOM, about 0.2 GB)"
extract "$DATA_DIR/world.pmtiles.new" "$WORLD_MAXZOOM" --quiet
log "extracting the regions (zoom 0-$MAXZOOM, about 27 GB; this takes a while)"
extract "$DATA_DIR/basemap.pmtiles.new" "$MAXZOOM" --region="$REGIONS" --quiet
for f in world basemap; do
  "$PMTILES" verify "$DATA_DIR/$f.pmtiles.new" >/dev/null || die "$f.pmtiles.new is not a sound archive; the map in use is untouched"
done
(( $(stat -c %s "$DATA_DIR/basemap.pmtiles.new") > MIN_EXTRACT_MB * 1024 * 1024 )) || die "the regional extract is under $MIN_EXTRACT_MB MB, which cannot be right; the map in use is untouched"

build_style

# Swap: a rename each, so a reader sees the old file or the new, never half.
for f in world basemap; do
  rm -f "$DATA_DIR/$f.pmtiles.prev"
  if [[ -e "$DATA_DIR/$f.pmtiles" ]]; then mv "$DATA_DIR/$f.pmtiles" "$DATA_DIR/$f.pmtiles.prev"; fi
  mv "$DATA_DIR/$f.pmtiles.new" "$DATA_DIR/$f.pmtiles"
  chmod a+r "$DATA_DIR/$f.pmtiles"
done

if ! restart_and_check; then
  log "tileserver-gl does not render with the new data; putting the old data back"
  restored=0
  for f in world basemap; do
    if [[ -e "$DATA_DIR/$f.pmtiles.prev" ]]; then
      mv "$DATA_DIR/$f.pmtiles" "$DATA_DIR/$f.pmtiles.failed"
      mv "$DATA_DIR/$f.pmtiles.prev" "$DATA_DIR/$f.pmtiles"
      restored=1
    fi
  done
  if (( restored )); then restart_and_check || log "it does not render with the old data either"; fi
  die "build $BUILD_DATE failed its render check (docker logs ski-tiles); look at $DATA_DIR/*.pmtiles.failed if there are any, then delete them"
fi
for f in world basemap; do
  rm -f "$DATA_DIR/$f.pmtiles.prev" "$DATA_DIR/$f.pmtiles.failed"
done

printf 'protomaps_build=%s\nmaxzoom=%s\nworld_maxzoom=%s\npmtiles=%s\nbasemaps=%s\nassets=%s\nbuilt_at=%s\n' \
  "$BUILD_DATE" "$MAXZOOM" "$WORLD_MAXZOOM" "$PMTILES_VERSION" "$BASEMAPS_VERSION" "$ASSETS_COMMIT" \
  "$(date -u +%Y-%m-%dT%H:%M:%SZ)" > "$TILES_ROOT/BUILD.txt"
purge_base_cache
log "base map is now Protomaps build $BUILD_DATE ($(du -sh "$DATA_DIR" | cut -f1) in $DATA_DIR)"
log "check from outside with: $HERE/verify.sh"
