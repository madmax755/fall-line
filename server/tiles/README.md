# Map tiles

Every map tile the app shows comes from `https://falllineapp.co.uk` (older app versions: `https://ski-tracker.maxkendall.com`, same server):

| Path | What | Where it comes from |
|------|------|---------------------|
| `/tiles/base/{z}/{x}/{y}.png` | Base map, 256 px PNG, zoom 0 to 18 | Drawn in Proxmox CT 110 by tileserver-gl from a Protomaps extract of OpenStreetMap data; kept by nginx on server1 |
| `/tiles/terrain/{z}/{x}/{y}.png` | Elevation ("terrarium" PNG), zoom 0 to 12; the phone turns it into relief shading | Fetched once from the Terrain Tiles open data set on AWS; kept by nginx on server1 |
| `/api/pistes/9/{x}/{y}` | Pistes and lifts as vector data | The friend server (`server.js`), not part of this directory |

Nothing here asks OpenStreetMap's own tile servers for anything. The base map is drawn from
OpenStreetMap *data* (the daily Protomaps build of the planet), which the Open Database Licence
allows with credit.

The service is **live** (`verify.sh` passes). It is split over two machines; see "Live layout".
The server deploy copies this directory to `/opt/ski-tracker-server/tiles/` on **server1** with the
rest of `server/`, but the scripts that matter run in **CT 110**, whose copy in the same path is
separate and is **not** updated by deploys. The friend server does not load anything from here.

> **`install.sh` is for a fresh single-host setup only. Do NOT run it on server1 or CT 110**: it
> would replace the live nginx files. It refuses when it finds the live setup.

## Files

| File | For |
|------|-----|
| `regions.geojson` | The areas with a detailed base map |
| `build-basemap.sh` | Build or refresh the base map data and style, restart the renderer, empty the base tile cache (over SSH on server1). Run in CT 110 |
| `gen-style.mjs` | Writes the map style (used by `build-basemap.sh`) |
| `docker-compose.yml` | tileserver-gl, port 3078 on CT 110's interfaces (firewalled to server1). `build-basemap.sh` recreates the container from it |
| `nginx-tiles-http.conf` | Cache and rate-limit zones; live as `/etc/nginx/conf.d/ski-tiles.conf` on server1 |
| `nginx-tiles.conf` | The two locations; live as `/etc/nginx/snippets/ski-tiles.conf` on server1, included in the 443 server block |
| `verify.sh` | Checks the whole thing from outside |
| `common.sh` | Paths and settings shared by the scripts (reads `/etc/ski-tiles.env` if present) |
| `ski-tiles-refresh.service`, `.timer` | Optional quarterly refresh. **Not enabled** |
| `install.sh` | Fresh single-host setup only (directories, nginx files, `nginx -t`). **Not for the live servers** |

## Coverage

`regions.geojson` is one MultiPolygon of six generous boxes (west, south, east, north):

| Region | Box |
|--------|-----|
| European Alps, with Jura, Dolomites, Slovenia | 4.8, 43.4, 16.6, 48.7 |
| Pyrenees and Andorra | -2.3, 41.8, 3.4, 43.6 |
| Norway, Sweden, Finland | 4.0, 54.5, 32.0, 71.5 |
| United Kingdom, with Scotland and Northern Ireland | -8.8, 49.8, 2.0, 61.0 |
| North America west: Rockies, Sierra Nevada, Cascades, Wasatch, BC, Alberta | -129.0, 33.5, -104.0, 56.0 |
| North America east: Vermont, New Hampshire, Maine, Adirondacks, Catskills, Quebec | -76.6, 41.5, -66.5, 48.6 |

Inside these the map has full detail (vector data to zoom 15, drawn up to zoom 18).

**Everywhere else** the map is the whole-world overview (data to zoom 7) enlarged: coast, lakes,
borders, big roads and towns, soft when zoomed in, and no streets or paths. Pistes and lifts do
not depend on this (they come from `/api/pistes`), nor does relief. To add an area (Japan, the
Tatras, New Zealand ...), add a box to `regions.geojson` and to the table above, look at the size
with `./build-basemap.sh --dry-run`, and run a build.

## Size and cost

Measured on 15 December 2026 with `pmtiles extract --dry-run` against the Protomaps build of
14 December (`./build-basemap.sh --dry-run` repeats it):

| What | Size |
|------|------|
| All six regions, zoom 0-15 | **27 GB** (29 GB downloaded) |
| ... Alps | 5.7 GB |
| ... Pyrenees | 0.7 GB |
| ... Norway, Sweden, Finland | 10 GB |
| ... United Kingdom | 3.0 GB |
| ... North America west | 6.1 GB |
| ... North America east | 1.8 GB |
| Whole world, zoom 0-7 | 0.2 GB |
| The same regions at zoom 0-14 only | 14 GB |

Disk:

- `/srv/ski-tiles` in CT 110, which is the NFS share `/export/ski-tiles` on OMV: about 27 GB of
  data, and **twice that while a refresh runs** (the new extract is written next to the one in
  use). The build refuses to start with less than 40 GB free there.
- server1, `/var/cache/nginx/ski-tiles/base`: rendered tiles, at most **8 GB** (nginx removes the
  least recently used beyond that, and anything not asked for in a year). A tile is 2 to 50 kB.
- server1, `/var/cache/nginx/ski-tiles/terrain`: at most **4 GB**. A mountain tile at zoom 12 is
  about 130 kB.

So allow about 30 GB steady and 60 GB during a refresh on the share, and 12 GB on server1. If that
is too much, `MAXZOOM=14` halves the data (zoom 15 to 18 are then drawn from zoom 14 data:
buildings and paths a little coarser).

CPU and memory: a tile takes 0.1 to 0.3 s of one core in CT 110 to draw the first time, and is
then a file read by nginx on server1. The container is limited to 2 CPUs and 1.5 GB (`docker-compose.yml`). The first
build downloads 29 GB by range requests; the planet (over 100 GB) is never downloaded.

## Live layout

```
app ──https──> Cloudflare ──> nginx (server1, 192.168.0.151)
                               ├─ /tiles/base/z/x/y.png    cache ski_tiles_base (8g) ──> 192.168.0.209:3078
                               │                              Proxmox CT 110 "ski-tiles": tileserver-gl (Docker)
                               │                                └─ /srv/ski-tiles/data (read-only) = NFS from OMV
                               ├─ /tiles/terrain/z/x/y.png cache ski_tiles_terrain (4g) ─> https://s3.amazonaws.com/elevation-tiles-prod/terrarium/
                               ├─ /api/, /health, /j/...   friend server 127.0.0.1:3077 (unchanged)
                               └─ /, /privacy/, /ios/      static files (unchanged)
```

| Machine | What is there |
|---------|---------------|
| **CT 110 "ski-tiles"** (192.168.0.209, Debian 12, Docker, on the Proxmox host) | Container `ski-tiles`, `maptiler/tileserver-gl:v5.7.0`, compose project `ski-tiles`, published as `3078:8080`. A `DOCKER-USER` iptables rule lets only server1 (192.168.0.151) reach 3078. Scripts in `/opt/ski-tracker-server/tiles/` (a one-off copy; the files it replaced are kept as `*.orig`). Build log `/root/build-basemap.log`, tmux session `ski-tiles-build` |
| **OMV** | NFS export `/export/ski-tiles`: all the data. Mounted on the Proxmox host at `/mnt/omv/ski-tiles` and passed into CT 110 as `mp0` at `/srv/ski-tiles`. The share squashes ownership, so `common.sh` exports `TAR_OPTIONS=--no-same-owner` |
| **server1** (192.168.0.151) | `/etc/nginx/conf.d/ski-tiles.conf` (= `nginx-tiles-http.conf`: base cache 8g, terrain 4g, rate limit), `/etc/nginx/snippets/ski-tiles.conf` (= `nginx-tiles.conf`: base → `http://192.168.0.209:3078/styles/base/...`, terrain → AWS), included by `include /etc/nginx/snippets/ski-tiles.conf;` in the 443 server block above `location /`. Caches in `/var/cache/nginx/ski-tiles/{base,terrain}`. `/usr/local/sbin/ski-tiles-purge-base` empties the base cache |

The base cache is purged from CT 110 after a rebuild: `build-basemap.sh` runs
`ssh -i $SKI_TILES_PURGE_KEY $SKI_TILES_PURGE_SSH`, and the key's line in `authorized_keys` on
server1 has `command="/usr/local/sbin/ski-tiles-purge-base"` and `from="192.168.0.209"`, so the key
can do nothing else. The repo does not name the account: set `SKI_TILES_PURGE_SSH=<user>@192.168.0.151`
(and `SKI_TILES_PURGE_KEY` if the key is not `/root/.ssh/ski-tiles-purge`) in `/etc/ski-tiles.env`
on CT 110. Without it the build still succeeds and logs a warning saying to run
`sudo /usr/local/sbin/ski-tiles-purge-base` on server1 by hand. server1 must be in CT 110's
`known_hosts` (the SSH call is non-interactive).

Files on CT 110:

```
/srv/ski-tiles/          NFS (OMV /export/ski-tiles via the Proxmox host, mp0)
  data/                  mounted read-only at /data in the container
    config.json          tileserver-gl configuration
    basemap.pmtiles      the regions, zoom 0-15
    world.pmtiles        the whole world, zoom 0-7
    styles/base.json     Protomaps "light" style over both archives
    fonts/               Noto Sans glyphs (the style's fonts; tileserver-gl has no other source)
    sprites/base*.{json,png}
  build/                 pinned tools and downloads (pmtiles CLI, style package, assets); deletable
  BUILD.txt              what the data in use was built from
/etc/ski-tiles.env       optional: SKI_TILES_PURGE_SSH=..., SKI_TILES_PURGE_KEY=...
/opt/ski-tracker-server/tiles/   the scripts (copied by hand, see below)
```

Files on server1:

```
/var/cache/nginx/ski-tiles/{base,terrain}/
/etc/nginx/conf.d/ski-tiles.conf        cache + rate-limit zones
/etc/nginx/snippets/ski-tiles.conf      the two locations
/usr/local/sbin/ski-tiles-purge-base    empties the base cache (run by the forced-command key)
/opt/ski-tracker-server/tiles/          copy from the server deploy; not used to run anything
```

Pinned: `maptiler/tileserver-gl:v5.7.0` (reads PMTiles archives directly), go-pmtiles 1.31.2 and
`@protomaps/basemaps` 5.7.2 (both checked against a SHA-256 in `build-basemap.sh`), and
`protomaps/basemaps-assets` at a fixed commit. The style package is fetched as a tarball from the
npm registry and imported by Node: no `npm install`, nothing added to the friend server.

### nginx

- Both locations are `location ^~ /tiles/.../`: once the prefix matches, nginx looks no further, so
  the static website (`location /` with its `@node` fallback) and any regex location never see
  `/tiles/`. Inside, only `z/x/y.png` with numbers in range is passed on (zoom 0-18 for the base
  map, 0-12 for relief); anything else is a 404 from nginx. Only GET and HEAD.
- Cache: 200 answers are kept 30 days (base) or a year (relief), 404 one hour. One request draws
  a missing tile while others for the same tile wait (`proxy_cache_lock`); a stale tile is served
  if the renderer is down. Responses carry `X-Cache-Status` (`MISS`, `HIT`, `STALE` ...) and
  `Cache-Control: public, max-age=2592000` (relief: a year, immutable), so Cloudflare and the
  phones keep them too.
- Rate limit: zone `ski_tiles`, 50 requests a second per address with a burst of 200, separate
  from the API's `ski_tracker` zone. "Save an area" asks for about 10 tiles a second. If the
  server block does not restore visitor addresses from Cloudflare, the limit counts per
  Cloudflare edge address.
- The relief location names `s3.amazonaws.com` through a variable with a `resolver` (1.1.1.1), so
  nginx looks the name up when asked and starts even when DNS is not up yet. No visitor header
  is passed to AWS.
- The server block's own `add_header` lines are not inherited by these locations (they set their
  own); tiles need none of them.
- The base location sends `Host: 127.0.0.1` to the renderer, which is in tileserver-gl's
  `allowedHosts` (`config.json`, written by `build-basemap.sh`). If that header is ever changed
  to `192.168.0.209`, add that to `allowedHosts` first.
- nginx files are changed on server1 by hand (copy the repo file over the live one,
  `sudo nginx -t && sudo systemctl reload nginx`); never with `install.sh`.

## Rebuilding and refreshing

Everything below runs **in CT 110**, from the Proxmox host as root, with `pct exec 110 -- ...`
(or `pct enter 110` and the same command without the prefix).

### 1. Bring CT 110's scripts up to date

Server deploys only update server1. If a script, `gen-style.mjs`, `regions.geojson` or
`docker-compose.yml` changed in the repo, copy it to CT 110 first. The build recreates the
container from CT 110's `docker-compose.yml`, so that file must stay as in the repo (port
`3078:8080`). Look at what is there before overwriting it (the deployed originals are `*.orig`):

```bash
# on the Proxmox host, with the repo's server/tiles/ in /root/ski-tiles-src (e.g. scp'd from
# server1:/opt/ski-tracker-server/tiles/ after a deploy)
for f in common.sh build-basemap.sh verify.sh gen-style.mjs regions.geojson docker-compose.yml; do
  pct exec 110 -- cat /opt/ski-tracker-server/tiles/$f | diff - /root/ski-tiles-src/$f
done
for f in common.sh build-basemap.sh verify.sh; do
  pct push 110 /root/ski-tiles-src/$f /opt/ski-tracker-server/tiles/$f --perms 0755
done
for f in gen-style.mjs regions.geojson docker-compose.yml; do
  pct push 110 /root/ski-tiles-src/$f /opt/ski-tracker-server/tiles/$f --perms 0644
done
```

### 2. Run the build

A full build is an hour or more (mostly the 29 GB download), so run it in the tmux session and
keep the log:

```bash
pct exec 110 -- /opt/ski-tracker-server/tiles/build-basemap.sh --dry-run    # optional: sizes
pct exec 110 -- tmux new-session -d -s ski-tiles-build \
  'bash -o pipefail -c "/opt/ski-tracker-server/tiles/build-basemap.sh 2>&1 | tee /root/build-basemap.log"'
pct exec 110 -- tail -f /root/build-basemap.log      # or: pct enter 110; tmux attach -t ski-tiles-build
```

Style, fonts or tileserver settings only (a minute; keeps the data):

```bash
pct exec 110 -- /opt/ski-tracker-server/tiles/build-basemap.sh --style-only
```

The old map is served until the new extract is complete and verified; then the container is
restarted (a few seconds of 502 or stale tiles), a render check is made, and the base tile cache
on server1 is emptied over SSH (see "Live layout"). If the render check fails the old data is put
back. If the log says the cache was **not** emptied, run on server1:

```bash
sudo /usr/local/sbin/ski-tiles-purge-base
```

Cloudflare and phones may show the old tile for up to 30 days more; that is harmless (purge the
Cloudflare cache for `/tiles/base/` by hand if it ever matters).

### 3. Check

From any machine: `./verify.sh`. All lines must say `ok`: three base tiles, a relief tile, the
refusals, and `/health`, `/api/` and `/privacy/` as before.

### Quarterly refresh

The data is a snapshot; roads and lifts change slowly, so a few times a year is plenty. The
timer in `ski-tiles-refresh.{service,timer}` is **not enabled** anywhere. If it ever is, it
belongs in CT 110 (not server1), with `SKI_TILES_PURGE_SSH` in `/etc/ski-tiles.env` so the purge
works unattended:

```bash
pct exec 110 -- cp /opt/ski-tracker-server/tiles/ski-tiles-refresh.service \
  /opt/ski-tracker-server/tiles/ski-tiles-refresh.timer /etc/systemd/system/
pct exec 110 -- systemctl daemon-reload
pct exec 110 -- systemctl enable --now ski-tiles-refresh.timer
```

### Other things

| To | Do |
|----|-----|
| Change the look, the fonts or the tileserver settings | edit `gen-style.mjs` / `build-basemap.sh`, copy to CT 110 (step 1), then `--style-only` |
| Use a particular Protomaps build | `pct exec 110 -- env BUILD_DATE=20261214 /opt/ski-tracker-server/tiles/build-basemap.sh` |
| See the renderer's log | `pct exec 110 -- docker logs --tail 50 ski-tiles` |
| Restart the renderer | `pct exec 110 -- docker restart ski-tiles` |
| Empty the base tile cache | on server1: `sudo /usr/local/sbin/ski-tiles-purge-base` |
| See what is in use | `pct exec 110 -- cat /srv/ski-tiles/BUILD.txt` |
| Change an nginx file | edit it here, copy it over the live file on server1, `sudo nginx -t && sudo systemctl reload nginx` |
| Move to a newer tileserver-gl / pmtiles / style | change the pin (and checksum) in `docker-compose.yml` or `build-basemap.sh`, copy to CT 110, run a build, run `verify.sh` |

## A fresh single-host setup (not the live one)

`install.sh` sets the service up on **one new machine** that runs both nginx and the container
(directories, the two nginx files with the base map pointed at `127.0.0.1:3078`, `nginx -t`; it
never edits the site and never reloads). It refuses to run where it finds the live setup (a
snippet proxying to 192.168.0.209, or CT 110 itself) unless `FORCE_FRESH_INSTALL=1`; never set
that on server1 or CT 110. On such a host, firewall port 3078 (it is published on every
interface) or publish it as `127.0.0.1:3078:8080` there. Then: add the `include` line to the
server block, `sudo nginx -t && sudo systemctl reload nginx`, `sudo ./build-basemap.sh`,
`./verify.sh`.

## Taking it out again

On server1: remove the `include` line, `sudo nginx -t && sudo systemctl reload nginx`, delete
`/var/cache/nginx/ski-tiles`, `/etc/nginx/conf.d/ski-tiles.conf`,
`/etc/nginx/snippets/ski-tiles.conf`, `/usr/local/sbin/ski-tiles-purge-base` and the purge key's
`authorized_keys` line. In CT 110: `docker compose -f docker-compose.yml -p ski-tiles down`; the
data is on the OMV share `/export/ski-tiles`. Apps then have no base map, so do not.

## Credit

Shown in the app (map corner, *Settings → About → Credits*, *Offline maps*) and to be kept
wherever these tiles are shown:

- Base map: **© OpenStreetMap contributors (ODbL), Protomaps**. The data is OpenStreetMap's, under
  the Open Database Licence (openstreetmap.org/copyright); the tile schema and style are the
  Protomaps basemap (BSD-3-Clause); fonts are Noto Sans (SIL Open Font Licence).
- Relief: Terrain Tiles (Mapzen/Tilezen "joerd", hosted in the AWS Open Data programme). Their
  required wording, from
  <https://github.com/tilezen/joerd/blob/master/docs/attribution.md>:

  > Mapzen; ArcticDEM terrain data DEM(s) were created from DigitalGlobe, Inc., imagery and funded
  > under National Science Foundation awards 1043681, 1559691, and 1542736; Australia terrain data
  > © Commonwealth of Australia (Geoscience Australia) 2017; Austria terrain data © offene Daten
  > Österreichs – Digitales Geländemodell (DGM) Österreich; Canada terrain data contains
  > information licensed under the Open Government Licence – Canada; Europe terrain data produced
  > using Copernicus data and information funded by the European Union - EU-DEM layers; Global
  > ETOPO1 terrain data U.S. National Oceanic and Atmospheric Administration; Mexico terrain data
  > source: INEGI, Continental relief, 2016; New Zealand terrain data Copyright 2011 Crown copyright
  > (c) Land Information New Zealand and the New Zealand Government (All rights reserved); Norway
  > terrain data © Kartverket; United Kingdom terrain data © Environment Agency copyright and/or
  > database right 2015. All rights reserved; United States 3DEP (formerly NED) and global GMTED2010
  > and SRTM terrain data courtesy of the U.S. Geological Survey.

## What was tried, and what was not

Tried on 15 December 2026, on a development machine without Docker:

- Both nginx files in a real nginx (1.26): syntax, the `^~` locations beside `/api/`, `/privacy/`,
  `/ios/`, a static `location /` with `@node` and a hostile regex location; the refusals; cache
  MISS then HIT; relief really fetched from AWS through the proxy.
- `install.sh` twice (the second run changes nothing).
- `build-basemap.sh` in all three modes against the real Protomaps build, with a small area, and
  tileserver-gl 5.7.0 from npm standing in for the container: the configuration, the style with
  two PMTiles sources, the fonts and sprites, drawing at zoom 0 to 18. Also the failure path.
- `verify.sh` against that.

Not tried then: the Docker image itself, the full 27 GB extract, and anything on server1 or
through Cloudflare. Since then the service has been deployed in the split layout above (CT 110 +
server1) and `verify.sh` passes against the public URL.
