# Map tiles

Every map tile the app shows comes from `https://ski-tracker.maxkendall.com`:

| Path | What | Where it comes from |
|------|------|---------------------|
| `/tiles/base/{z}/{x}/{y}.png` | Base map, 256 px PNG, zoom 0 to 18 | Drawn on server1 by tileserver-gl from a Protomaps extract of OpenStreetMap data; kept by nginx |
| `/tiles/terrain/{z}/{x}/{y}.png` | Elevation ("terrarium" PNG), zoom 0 to 12; the phone turns it into relief shading | Fetched once from the Terrain Tiles open data set on AWS; kept by nginx |
| `/api/pistes/9/{x}/{y}` | Pistes and lifts as vector data | The friend server (`server.js`), not part of this directory |

Nothing here asks OpenStreetMap's own tile servers for anything. The base map is drawn from
OpenStreetMap *data* (the daily Protomaps build of the planet), which the Open Database Licence
allows with credit.

This directory is copied to `/opt/ski-tracker-server/tiles/` by the server deploy, with the rest
of `server/`. The friend server does not load anything from it; the scripts are run by hand.

## Files

| File | For |
|------|-----|
| `regions.geojson` | The areas with a detailed base map |
| `install.sh` | One-time setup: directories, nginx files, `nginx -t`. Never edits the site, never reloads |
| `build-basemap.sh` | Build or refresh the base map data and style, restart the renderer, empty the base tile cache |
| `gen-style.mjs` | Writes the map style (used by `build-basemap.sh`) |
| `docker-compose.yml` | tileserver-gl, `127.0.0.1:3078` only |
| `nginx-tiles-http.conf` | Cache and rate-limit zones → `/etc/nginx/conf.d/ski-tiles.conf` |
| `nginx-tiles.conf` | The two locations → `/etc/nginx/snippets/ski-tiles.conf`, included in the server block |
| `verify.sh` | Checks the whole thing from outside |
| `ski-tiles-refresh.service`, `.timer` | Optional quarterly refresh, not enabled |
| `common.sh` | Paths shared by the scripts |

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

Disk on server1:

- `/srv/ski-tiles/data`: about 27 GB, and **twice that while a refresh runs** (the new extract is
  written next to the one in use). The build refuses to start with less than 40 GB free.
- `/var/cache/nginx/ski-tiles/base`: rendered tiles, at most 20 GB (nginx removes the least
  recently used beyond that, and anything not asked for in a year). A tile is 2 to 50 kB.
- `/var/cache/nginx/ski-tiles/terrain`: at most 10 GB. A mountain tile at zoom 12 is about 130 kB.

So allow about 60 GB steady, 90 GB during a refresh. If that is too much, `MAXZOOM=14` halves the
data (zoom 15 to 18 are then drawn from zoom 14 data: buildings and paths a little coarser).

CPU and memory: a tile takes 0.1 to 0.3 s of one core to draw the first time, and is then a file
read by nginx. The container is limited to 2 CPUs and 1.5 GB (`docker-compose.yml`). The first
build downloads 29 GB by range requests; the planet (over 100 GB) is never downloaded.

## How it fits together

```
app ──https──> Cloudflare ──> nginx (server1)
                               ├─ /tiles/base/z/x/y.png    cache ski_tiles_base ──> 127.0.0.1:3078  tileserver-gl (Docker)
                               │                                                      └─ /srv/ski-tiles/data (read-only)
                               ├─ /tiles/terrain/z/x/y.png cache ski_tiles_terrain ─> https://s3.amazonaws.com/elevation-tiles-prod/terrarium/
                               ├─ /api/, /health, /j/...   friend server 127.0.0.1:3077 (unchanged)
                               └─ /, /privacy/, /ios/      static files (unchanged)
```

```
/srv/ski-tiles/
  data/                  mounted read-only at /data in the container
    config.json          tileserver-gl configuration
    basemap.pmtiles      the regions, zoom 0-15
    world.pmtiles        the whole world, zoom 0-7
    styles/base.json     Protomaps "light" style over both archives
    fonts/               Noto Sans glyphs (the style's fonts; tileserver-gl has no other source)
    sprites/base*.{json,png}
  build/                 pinned tools and downloads (pmtiles CLI, style package, assets); deletable
  BUILD.txt              what the data in use was built from
/var/cache/nginx/ski-tiles/{base,terrain}/
/etc/nginx/conf.d/ski-tiles.conf        cache + rate-limit zones
/etc/nginx/snippets/ski-tiles.conf      the two locations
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

## Deploy runbook (first time)

Do this **before** an app build with the new default tile address reaches anyone: until it is
done, that app shows pistes and lifts on an empty background.

1. Get the files onto server1. Merging to `main` deploys `server/` to `/opt/ski-tracker-server`,
   so they are then at `/opt/ski-tracker-server/tiles/`. (Or copy this directory anywhere.)

2. Check disk: `df -h /srv /var/cache` (about 90 GB wanted, see above), and that Docker works:
   `docker compose version`.

3. One-time setup:

   ```bash
   cd /opt/ski-tracker-server/tiles
   sudo ./install.sh
   ```

   It creates `/srv/ski-tiles` and the cache directories, installs the two nginx files and runs
   `nginx -t` (a file nginx refuses is taken out again). It does not touch the site.

4. Add one line inside the `server { }` block of
   `/etc/nginx/sites-available/ski-tracker.maxkendall.com`, beside the `/api/`, `/privacy/` and
   `/ios/` locations (order does not matter):

   ```nginx
   include /etc/nginx/snippets/ski-tiles.conf;
   ```

   Then, and only if the test passes:

   ```bash
   sudo nginx -t && sudo systemctl reload nginx
   ```

   From now on `/tiles/terrain/` works, and `/tiles/base/` answers 502 until step 5 is done.

5. Build the base map (an hour or more, mostly the 29 GB download; run it in `tmux`):

   ```bash
   ./build-basemap.sh --dry-run      # optional: what it would fetch
   sudo ./build-basemap.sh
   ```

   It ends by starting the container and drawing a world tile and a Chamonix tile.

6. Check from outside (any machine):

   ```bash
   ./verify.sh
   ```

   All lines must say `ok`: three base tiles, a relief tile, the refusals, and `/health`, `/api/`
   and `/privacy/` as before.

7. Only now run *Actions → Build* for the app.

## Refreshing

The map data is a snapshot. To take a newer one (roads and lifts change slowly; a few times a
year is plenty):

```bash
sudo /opt/ski-tracker-server/tiles/build-basemap.sh
```

The old map is served until the new extract is complete and verified; then the container is
restarted (a few seconds of 502 or stale tiles), a render check is made, and the nginx cache of
base tiles is emptied. If the render check fails the old data is put back. Cloudflare and phones
may show the old tile for up to 30 days more; that is harmless (purge the Cloudflare cache for
`/tiles/base/` by hand if it ever matters).

To have it happen by itself four times a year:

```bash
sudo cp /opt/ski-tracker-server/tiles/ski-tiles-refresh.{service,timer} /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now ski-tiles-refresh.timer
systemctl list-timers ski-tiles-refresh.timer
journalctl -u ski-tiles-refresh.service        # afterwards
```

Other things:

| To | Do |
|----|-----|
| Change the look, the fonts or the tileserver settings | edit `gen-style.mjs` / `build-basemap.sh`, then `sudo ./build-basemap.sh --style-only` |
| Use a particular Protomaps build | `sudo BUILD_DATE=20261214 ./build-basemap.sh` |
| See the renderer's log | `docker logs --tail 50 ski-tiles` |
| Restart the renderer | `docker restart ski-tiles` |
| Empty the base tile cache | `sudo find /var/cache/nginx/ski-tiles/base -type f -delete` |
| See what is in use | `cat /srv/ski-tiles/BUILD.txt` |
| Move to a newer tileserver-gl / pmtiles / style | change the pin (and checksum) in `docker-compose.yml` or `build-basemap.sh`, run a build, run `verify.sh` |

## Taking it out again

Remove the `include` line, `sudo nginx -t && sudo systemctl reload nginx`, then
`docker compose -f docker-compose.yml -p ski-tiles down`, and delete `/srv/ski-tiles`,
`/var/cache/nginx/ski-tiles`, `/etc/nginx/conf.d/ski-tiles.conf` and
`/etc/nginx/snippets/ski-tiles.conf`. Apps then have no base map, so do not.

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

Not tried: the Docker image itself (same tileserver-gl version, but the container limits, the
read-only mount and `--config /data/config.json` have only been read, not run), the full 27 GB
extract, and anything on server1 or through Cloudflare.
