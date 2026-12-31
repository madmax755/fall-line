# ski-tracker-server infrastructure

Public URL: `https://falllineapp.co.uk` (canonical, apex; `www.falllineapp.co.uk` redirects to it).
The old host `https://ski-tracker.maxkendall.com` (Cloudflare-proxied HTTPS) stays up for good for
installs of older app versions; see "Domains" below.

## Domains

| Host | Role |
|------|------|
| `falllineapp.co.uk` | Canonical. Website, privacy page, `/api/`, `/tiles/`, `/j/<code>`, `/health`, `/strava/`. Own nginx vhost `/etc/nginx/sites-available/falllineapp.co.uk`; TLS from Let's Encrypt (certbot, webroot). `www.falllineapp.co.uk` 301s to the apex. The app's default server since this move (`lib/core/server_hosts.dart`) |
| `ski-tracker.maxkendall.com` | Kept for old installs, forever. `/api/`, `/tiles/`, `/j/<code>`, `/health`, `/privacy/`, `/ios/` (SideStore source) and `/strava/callback` keep working there, unredirected; only the website's HTML pages 301 to the same path on `falllineapp.co.uk`. Vhost `/etc/nginx/sites-available/ski-tracker.maxkendall.com`, Cloudflare Origin cert (below) |

Both vhosts proxy to the same Node service on `127.0.0.1:3077`, so groups, accounts and invite
codes are the same on either host. The app treats a stored server address equal to the old host as
the default and moves to the new one by itself; a self-hosted address is left alone. The Strava
Authorization Callback Domain stays `ski-tracker.maxkendall.com` (see "Strava" in
[README.md](README.md)), so `/strava/callback` must keep working on the old host.

`ski.maxkendall.com` is already the live ski-trip participant/organiser app (`ski-trip.service` on port 4317). Do not reuse that hostname.

## Layout

| What | Where |
|------|--------|
| App code | `/opt/ski-tracker-server` |
| systemd unit | `ski-tracker.service` |
| Service user | `ski-tracker` (group `ski-tracker`; `max-kendall` is a member) |
| Environment / secrets | `/etc/ski-tracker.env` (root-only, mode 600; systemd `EnvironmentFile`) |
| Data directory | `/var/lib/ski-tracker` (writable by the service; `state.json` holds groups; once accounts are switched on, `accounts.json` and `accounts/` hold the accounts and their backed-up ski days) |
| Piste tiles | `/var/lib/ski-tracker/pistes/9/<x>/<y>.json.gz`, created by the service itself (systemd `StateDirectory=ski-tracker` keeps the data directory writable under `ProtectSystem=strict`). Rebuilt from Overpass if lost, so not backed up. Deploys never write to the data directory, so they keep the tiles. `PISTE_SEED=0` / `PISTES=0` in `/etc/ski-tracker.env` stop seeding / switch tiles off (see `server/README.md`) |
| Listen address | `127.0.0.1:3077` |
| Node | `/usr/bin/node` (v20 on server1) |
| nginx site | `/etc/nginx/sites-available/falllineapp.co.uk` (canonical) and `/etc/nginx/sites-available/ski-tracker.maxkendall.com` (old installs) |
| Rate-limit zone | `/etc/nginx/conf.d/ski-tracker-limit.conf` (`ski_tracker`, 10r/s) |
| TLS | `falllineapp.co.uk`: Let's Encrypt, certbot webroot. `ski-tracker.maxkendall.com`: Cloudflare Origin wildcard `/etc/ssl/cert-sterling.pem` (same as other `*.maxkendall.com` sites), no certbot cert. Auto-renew is not needed for the Origin cert (valid to 2040); Cloudflare Universal SSL covers the public hostname. |
| DNS | CNAME `ski-tracker.maxkendall.com` → `ms.maxkendall.com`, proxied (orange cloud). `ms` is the A record updated by `cloudflare-ddns`. |
| Health monitor | Uptime Kuma on `https://status.maxkendall.com`, monitor 59, `Public | ski-tracker /health` |
| Map tiles | `/tiles/base/` and `/tiles/terrain/` served by nginx on server1 (cache `/var/cache/nginx/ski-tiles`, base 8g / terrain 4g). Base map rendered by tileserver-gl in Docker in Proxmox CT 110 "ski-tiles" (`192.168.0.209:3078`, firewalled to server1), data on the OMV NFS share `/export/ski-tiles` (`/srv/ski-tiles` in CT 110). See "Map tiles" below |
| Deploy script | `/usr/local/sbin/ski-tracker-deploy` (source in this repo: `server/tools/ski-tracker-deploy.sh`) |
| Code backups | `/var/backups/ski-tracker-server/<UTC stamp>/` (plus a copy of `state.json` beside it, for disaster recovery only; not of `accounts.json` or `accounts/`, which need a backup of `/var/lib/ski-tracker` of their own, see "Accounts" in [README.md](README.md)) |
| GitHub runner | `server1-ski-tracker` (user `ski-tracker-gha`, `/opt/ski-tracker-gha`), labels `self-hosted`, `server1`, `ski-tracker` |

## Automatic deploys

A push to **`main`** that changes anything under `server/` (or `.github/workflows/deploy-server.yml`) runs the **Deploy server** workflow: it tests the server on server1, then deploys. You can also use *Actions → Deploy server → Run workflow* and pick a branch.

A green push to a `claude/**` branch is merged into `main` by the **Tests** workflow using `GITHUB_TOKEN` (since 8 Dec 2026; the Build workflow did this before). That merge push does **not** start Deploy server (GitHub does not run workflows for `GITHUB_TOKEN` pushes or tags). If the branch also changed `server/`, the same Tests run deploys after the merge succeeds, so the server still updates. Direct (human or PAT) pushes to `main` are unchanged and still use this workflow.

The job runs on a **repo-scoped self-hosted runner** on server1. It never opens SSH to the internet and there is no deploy key or Tailscale key in GitHub secrets. The runner user can only `sudo /usr/local/sbin/ski-tracker-deploy` (see `/etc/sudoers.d/ski-tracker-deploy`).

The deploy script is idempotent: it syntax-checks `server.js`, backs up `/opt/ski-tracker-server`
(plus a snapshot of `state.json` rotated separately: up to 7 code backups and up to 7 `.data`
snapshots, none older than 7 days), copies the new `server/` tree, restarts `ski-tracker.service`,
waits for `GET /health` to return `{"ok":true}`, and **rolls the code back** if health fails. It
never writes into `/var/lib/ski-tracker` on a healthy deploy (benign startup purges and live client
writes do not trigger a rollback). If `state.json` becomes unreadable or unexpectedly drops from
non-empty to zero without a startup purge log, it stops `ski-tracker.service` first, restores code
and atomically replaces `state.json` from the snapshot, then starts the service again;
`accounts.json` and `accounts/` are never touched by a deploy or a rollback.

To ship a server change:

```bash
# on main (or merge the change into main), then:
git push origin main
```

Or *Run workflow*. App-only changes that do not touch `server/` do not deploy.

To update the deploy script itself, install the new copy on server1 first, then push:

```bash
sudo install -o root -g root -m 755 server/tools/ski-tracker-deploy.sh /usr/local/sbin/ski-tracker-deploy
```

## Manual deploy

From a checkout, as someone who can SSH to server1 and sudo:

```bash
# run tests first, from the repo:
node --test server/test/*.test.js

# copy the tree and run the same script CI uses:
rsync -a --delete --exclude node_modules ./server/ server1:/tmp/ski-tracker-src/server/
ssh server1 "sudo /usr/local/sbin/ski-tracker-deploy /tmp/ski-tracker-src \$(git rev-parse HEAD)"
```

Do not `chown -R max-kendall` `/opt/ski-tracker-server` — that breaks the service user. Keep ownership `ski-tracker:ski-tracker` and mode `2775` on the directory.

`GET /health` must return JSON `{ok:true}` with HTTP 200, at `http://127.0.0.1:3077/health`, `https://falllineapp.co.uk/health` and `https://ski-tracker.maxkendall.com/health`.

A two-client smoke test (does not keep a leftover group unless you pass `--keep`):

```bash
ssh server1 'node /opt/ski-tracker-server/tools/simulate.js http://127.0.0.1:3077 --clients 2 --rounds 4 --interval 0'
```

## Restart and logs

```bash
sudo systemctl restart ski-tracker.service
sudo systemctl reload nginx          # only if the vhost changed; run nginx -t first
journalctl -u ski-tracker.service -f
journalctl -u ski-tracker.service -n 100 --no-pager
```

The `DEPLOYED` file in `/opt/ski-tracker-server` records the commit and UTC time of the last successful deploy.

## SideStore / iOS source

Unsigned IPAs and the AltStore-format source JSON are served as static files, not through the
Node service:

| What | Where |
|------|--------|
| Files | `/var/www/ski-tracker-ios` (owner `ski-tracker-gha`, mode 755; nginx reads as `www-data`) |
| Public source | `https://ski-tracker.maxkendall.com/ios/source.json` |
| Public IPA | `https://ski-tracker.maxkendall.com/ios/ski-tracker-<version>.ipa` |
| Icon | `https://ski-tracker.maxkendall.com/ios/icon.png` |
| nginx | `location /ios/` and `location = /ios/source.json` on the existing vhost (CORS enabled; `source.json` cached 60s) |
| Publisher | `tool/publish-ios-source.py` (run by the self-hosted runner; no sudo) |

When a Build publishes a Release (a manual *Run workflow*, with the tag blank for the next
patch version or set to a specific one, or a GitHub Release published by hand), its **Start iOS build** job starts the separate
**iOS release** workflow. That workflow builds the IPA on GitHub's macOS runner, attaches it to
the Release, and then the `server1-ski-tracker` runner publishes it and updates `source.json`,
keeping the last five versions. See "When the iOS IPA is built" below. To publish an already-cut
Release's IPA to the feed again without rebuilding, run **Publish iOS source** and pass the tag
(for example `v1.0.4`).

The directory is writable only by `ski-tracker-gha`. Do not point `/ios/` at `/opt/ski-tracker-server`.

## CI runners

| Job | Where | Labels |
|------|--------|--------|
| **Tests**: Flutter analyze, Flutter test shards, server tests, and the required-check aggregator | GitHub-hosted `ubuntu-latest` (free on this public repo) | (GitHub-hosted) |
| **Tests**: merge `claude/**` into `main` | `action-runner` (`ski-tracker-linux`) | `self-hosted`, `Linux`, `X64`, `ski-tracker-linux` |
| Every **Build** job: Version and plan, Android AAB, GitHub Release, Google Play internal track, Start iOS build | `action-runner` (100.92.207.53), user `ski-tracker-runner`, two runners: `ski-tracker-linux-1` and `ski-tracker-linux-2` | `self-hosted`, `Linux`, `X64`, `ski-tracker-linux` |
| iOS unsigned IPA (separate **iOS release** workflow) | GitHub-hosted `macos-latest` | (GitHub-hosted) |
| iOS signed IPA to TestFlight (separate **iOS TestFlight** workflow) | GitHub-hosted `macos-latest` | (GitHub-hosted) |
| Deploy server, publish SideStore source, deploy server after a `claude/**` merge | `server1`, user `ski-tracker-gha` | `self-hosted`, `server1`, `ski-tracker` |

Since 8 Dec 2026 all Build jobs except the macOS iOS IPA (which is in the separate **iOS release**
workflow) run on `ski-tracker-linux`. Until then the small plan, Release, Play and Start iOS jobs
used GitHub-hosted `ubuntu-latest`; they moved because the GitHub-hosted minutes ran out and GitHub
stopped starting hosted jobs at all. The GitHub Release and Start iOS build jobs call `gh` (GitHub
CLI), so the runner host needs `gh` on `PATH` (it is installed in `/usr/local/bin` on
`action-runner`). Those jobs do not check out the repo and the runners keep their `_work` folders,
so the Release and Play jobs empty `dist/` before downloading this run's artifacts.

The action-runner box also hosts the Sterling (DealerOS) and Groundwork runners; do not change those. The ski-tracker runners are a separate user and separate directories under `/home/ski-tracker-runner`. Flutter 3.50.2, JDK 21 and the Android SDK live in `/opt/ski-tracker-ci` and are shared by the two `ski-tracker-linux` runners, with `PUB_CACHE` and `GRADLE_USER_HOME` there too so later builds stay warm.

### Runner layout (checked 7 Dec 2026)

| Runner | Host | Directory | systemd unit | Labels |
|--------|------|-----------|--------------|--------|
| `ski-tracker-linux-1` | `action-runner` (10 vCPU, 10 GB RAM) | `/home/ski-tracker-runner/ski-tracker-linux-1` | `actions.runner.madmax755-ski-tracker.ski-tracker-linux-1.service` | `self-hosted`, `Linux`, `X64`, `ski-tracker-linux` |
| `ski-tracker-linux-2` | `action-runner` | `/home/ski-tracker-runner/ski-tracker-linux-2` | `actions.runner.madmax755-ski-tracker.ski-tracker-linux-2.service` | `self-hosted`, `Linux`, `X64`, `ski-tracker-linux` |
| `server1-ski-tracker` | `server1` | `/opt/ski-tracker-gha` | `actions.runner.madmax755-ski-tracker.server1-ski-tracker.service` | `self-hosted`, `Linux`, `X64`, `server1`, `ski-tracker` |

All three units are enabled, so they come back after a reboot. Each runner has its own `_work` folder.

Inside one Build run, `prepare` runs first; then the GitHub Release is created (or reused) and
`android` builds at the same time; Start iOS build runs as soon as the Release exists, so the Mac
builds overlap the Android AAB; Play upload and attaching the AAB wait for Android.

Separate Build runs (manual runs and published GitHub Releases) are serialised on purpose by
the `ski-tracker-build-release` concurrency group, so two releases cannot get the same version. Until 7 Dec 2026 the `ios` job was part of Build, so
when it waited for a GitHub Mac (that day at least three `ios` jobs waited about 15 minutes and
were cancelled with "The job was not acquired by Runner of type hosted even after multiple
attempts"), later Build runs waited behind it. The iOS build now lives in its own workflow.

### When tests run and when builds run (since 8 Dec 2026)

Pushes to `main` and `claude/**` and pull requests only run tests. Builds, version bumps,
GitHub Releases, the Play upload and the iOS IPA only happen when someone runs Build by hand or
publishes a GitHub Release. Before 8 Dec 2026 every app-changing push to `main` or `claude/**`
cut a release, and pushes to a `claude/**` branch whose workflow still had the macOS `ios` job
built the IPA too.

| Workflow | Trigger | Concurrency group |
|----------|---------|-------------------|
| **Tests** (`.github/workflows/tests.yml`): flutter analyze, 16 Flutter test shards, server tests, merge `claude/**` into `main`, deploy server after such a merge | pushes to `main` / `claude/**`, PRs, manual; skipped for docs-only changes (`docs/**`, `**/*.md`) | `ski-tracker-tests-<pr or ref>`, newer runs cancel older ones |
| **Build** (`.github/workflows/ios.yml`): prepare, android, server, Release, Play, start iOS, all on `ski-tracker-linux` | manual `workflow_dispatch` (inputs `bump`, `tag`, `platforms`, `publish`), GitHub Release `published` | `ski-tracker-build-release` |
| **iOS release** (`.github/workflows/ios-release.yml`): iOS IPA on `macos-latest`, attach to Release, publish SideStore feed | only `workflow_dispatch` (started by Build or by hand) | `ski-tracker-ios-release` |
| **iOS TestFlight** (`.github/workflows/ios-testflight.yml`): signed IPA on `macos-latest`, upload to App Store Connect / TestFlight | only `workflow_dispatch` (started by Build or by hand; inputs `tag`, `upload`) | `ski-tracker-ios-testflight` |
| **macOS runner probe** (`.github/workflows/macos-probe.yml`): prints the hosted runner's macOS and Xcode versions | manual | none |
| **Deploy server** (`.github/workflows/deploy-server.yml`): server tests + deploy on server1 | pushes to `main` touching `server/`, manual | `ski-tracker-server-deploy` |
| **Publish iOS source** (`.github/workflows/publish-ios-source.yml`) | manual | none |

- A manual Build run with the tag left blank publishes the next version after the latest
  `vX.Y.Z` tag, bumped by the `bump` input. The tags are fetched when the run starts, so a tag
  pushed a moment ago (even one whose Release is still a draft) counts:
  - `patch` (default): `1.0.13` -> `1.0.14`
  - `minor`: `1.0.13` -> `1.1.0`
  - `major`: `1.0.13` -> `2.0.0`

  Minor and patch must stay 0-99 because `build_number` is `X*10000 + Y*100 + Z`; a patch bump
  from `.99` carries into the next minor (`1.0.99` -> `1.1.0`) and a minor overflow into the next
  major. The "Version and plan" log shows the bump, the latest tag found, the new version, its
  `build_number` (universal APK versionCode) and `2000 + build_number` (arm64 APK and Play AAB
  versionCode). The scheme stays strictly increasing across patch, minor and major bumps, e.g.
  `1.0.13` -> 10013/12013, `1.1.0` -> 10100/12100, `2.0.0` -> 20000/22000.
- `tag` is an optional advanced override and is normally left blank. When set, Build publishes
  exactly that tag and ignores `bump`. A published GitHub Release always uses its own tag. If the
  Release already exists, Build only uploads the Android assets to it (`gh release upload
  --clobber`) and leaves its notes alone.
- A manual Build run has two more inputs, `platforms` and `publish` (a published GitHub Release has none and always behaves
  like `platforms=all`, `publish=true`):
  - `platforms` (`all` by default): `all` does everything described here. `android` builds
    Android, creates/updates the GitHub Release and uploads to Play, but does **not** start the iOS
    release workflow, so it uses no macOS minutes. `ios` skips the Android build and the Play
    upload, still creates the GitHub Release (without Android assets) or reuses an existing one,
    since that is where the IPA is attached, and starts iOS release.
  - `publish` (`true` by default): `false` makes the run a build-only test. No GitHub Release or
    tag is created or changed, nothing is uploaded to Google Play and iOS release is not started.
    The Android build (unless `platforms=ios`) and server tests still run; the APKs/AAB are kept
    only as run artifacts. With the tag blank the build is stamped with the next version (by
    `bump`), but no tag is made.

  ```bash
  # Patch release (default; Android, Play, iOS):
  gh workflow run ios.yml -R madmax755/fall-line --ref main
  # Minor release:
  gh workflow run ios.yml -R madmax755/fall-line --ref main -f bump=minor
  # Major release:
  gh workflow run ios.yml -R madmax755/fall-line --ref main -f bump=major
  # Android-only variants (no macOS minutes) add -f platforms=android, e.g.:
  gh workflow run ios.yml -R madmax755/fall-line --ref main -f platforms=android
  gh workflow run ios.yml -R madmax755/fall-line --ref main -f bump=minor -f platforms=android
  # Build-only test that publishes nothing:
  gh workflow run ios.yml -R madmax755/fall-line --ref main -f platforms=android -f publish=false
  # Advanced: publish one exact tag (bump ignored):
  gh workflow run ios.yml -R madmax755/fall-line --ref main -f tag=v1.0.13
  ```
- A Release that Build creates with `GITHUB_TOKEN` does not start Build again. Pushing a bare
  `v*` tag no longer starts anything.
- After the **GitHub Release** job succeeds, Build's **Start iOS build** job runs
  `gh workflow run ios-release.yml --ref main -f tag=<tag>` and
  `gh workflow run ios-testflight.yml --ref main -f tag=<tag>` (only for `platforms` `all` or
  `ios` with `publish=true`). It tries both and fails if either could not be started.
- **iOS release** with a tag checks out that tag, builds the IPA, uploads it to the Release
  (`gh release upload --clobber`) and checks it is listed there. Only then does **Publish
  SideStore source** run on server1. It downloads the IPA from the Release and runs
  `tool/publish-ios-source.py`, which copies the IPA into `/var/www/ski-tracker-ios` before it
  rewrites `source.json`. So the feed never points at an IPA that is not on the server, and it is
  only updated once the IPA is on the Release.
- The iOS workflow is always started from `main`, so it also works for older tags that do not
  contain `ios-release.yml`.
- If GitHub's Mac queue cancels the iOS job, the Android Release is already out. To fill in the
  IPA and the feed, run *Actions → Build → Run workflow* with the tag (or *Actions → iOS release*
  with the tag; Build with `-f platforms=ios` skips rebuilding Android). A manual Build run with a
  tag starts iOS even if its own Release job did not succeed, as long as that Release exists, but
  never with `platforms=android` or `publish=false`.
- `ski-tracker-ios-release` runs one iOS release at a time, so a newer release's feed entry is not
  overwritten by an older one. As with any GitHub concurrency group, if two runs are already
  waiting, a third cancels the older waiting one. If a release ends up without an IPA, start iOS
  for that tag by hand.
- **iOS TestFlight** checks out the tag (or `main` at the `pubspec.yaml` version when the tag is
  blank) and archives with `xcodebuild` using automatic signing and the App Store Connect API key
  (team `WTVU9PZ3SM`, bundle id `com.maxkendall.skitracker`). The export cannot use automatic
  signing: the key (App Manager role) has no Cloud-signing permission, so xcodebuild cannot use a
  cloud-managed distribution certificate. Instead `tool/asc_dist_signing.py setup` creates, through
  the App Store Connect REST API, a distribution certificate (fresh key and CSR on the Mac) and an
  App Store profile named `Fall Line CI <UTC time>`, imports them into a temporary keychain, and
  the export re-signs the archive with them (manual signing). The always-run **Clean up signing**
  step (`cleanup`) revokes that certificate, deletes the profile and the temporary keychain, and
  also deletes the `Created via API` development certificates xcodebuild creates on every run. So
  a distribution certificate exists only while a run is going; setup also deletes any
  `Created via API` distribution certificate (and `Fall Line CI` profile) a failed cleanup left
  behind. Certificates made in the developer portal or by Xcode on a Mac are never touched.
  Because of the `ski-tracker-ios-testflight` concurrency group at most one run (and so one CI
  distribution certificate) exists at a time; do not run the script by hand while a run is going.
  No certificates, keys or profiles are stored in the repo or in secrets. With
  `upload=true` (default) it validates and uploads the IPA with `xcrun altool`; it appears in
  TestFlight once Apple has processed it. The IPA is also kept as a run artifact for 14 days.
  `CFBundleVersion` is `2000 + build_number`, the same as the Play versionCode (`v1.2.9` ->
  `12209`), so a tag can only be uploaded once. It needs four repository secrets:
  `APP_STORE_CONNECT_API_KEY_BASE64` (the `AuthKey_<KEYID>.p8` file, base64),
  `APP_STORE_CONNECT_KEY_ID`, `APP_STORE_CONNECT_ISSUER_ID` and `APPLE_TEAM_ID`. The key is written
  to the Mac only for the job and deleted at the end. To retry one version:
  `gh workflow run ios-testflight.yml -R madmax755/fall-line --ref main -f tag=v1.2.9`.

The two `ski-tracker-linux` runners share `PUB_CACHE` and `GRADLE_USER_HOME` under `/opt/ski-tracker-ci`.
Both caches lock their files, so sharing them is safe. Within one run only `android` uses them, and
the workflow concurrency group stops two non-PR runs from overlapping. If more than one Android build
regularly has to run at the same time (for example overlapping pull-request runs), give each runner
its own `GRADLE_USER_HOME` and `PUB_CACHE` in its `.env` file. `action-runner` also runs the Sterling
runners, and one Android build already uses about 1.3 GB for the Kotlin daemon plus Gradle, so more
`ski-tracker-linux` runners would mostly add load.

List the runners with `gh api repos/madmax755/fall-line/actions/runners`. From the Grok Bot box,
SSH straight to `action-runner` is refused (its key is not accepted there). Go through server1 and
use quotes so the whole command runs on `action-runner`:
`ssh server1 "ssh root@100.92.207.53 'systemctl status actions.runner.madmax755-ski-tracker.ski-tracker-linux-2.service'"`.

## Privacy policy

Public URL: `https://falllineapp.co.uk/privacy/` (and `/privacy`; the same page stays at
`https://ski-tracker.maxkendall.com/privacy/`, unredirected). Contact email
`support@falllineapp.co.uk`.

| What | Where |
|------|--------|
| HTML | `/var/www/ski-tracker-public/privacy/index.html` (mode 644, directory 755) |
| Source in repo | `docs/privacy/index.html` (from `docs/privacy-policy.md`) |
| Publish | `tool/publish-privacy.sh` (from the checkout, copies the HTML to server1) |
| nginx | `/privacy` 301s to `/privacy/`; `/privacy/` is an alias to that directory (headers re-stated, cache 300s) |

`/privacy/` is static; it does not go through the Node friend server. After editing the HTML, run
`tool/publish-privacy.sh`. The nginx location is in `sites-available/falllineapp.co.uk` and in
`sites-available/ski-tracker.maxkendall.com` (both alias the same directory).
A `<!--email_off-->` comment around the contact address stops Cloudflare email obfuscation.


## Map tiles

The app takes every map tile from this host; nothing is asked of OpenStreetMap's tile servers or
opensnowmap. Scripts, nginx files and the full runbook are in [`tiles/`](tiles/README.md).
The service is live and `tiles/verify.sh` passes. It is split: nginx and its caches on server1,
the renderer in Proxmox CT 110. The scripts that are run live in CT 110's
`/opt/ski-tracker-server/tiles/`, a copy made by hand that **server deploys do not update**
(deploys only refresh server1's copy, which runs nothing).

**Do not run `tiles/install.sh` on server1 or CT 110.** It is for a fresh single-host setup and
would overwrite the live nginx files; it refuses when it detects the live setup.

| What | Where |
|------|--------|
| Base map URL | `https://falllineapp.co.uk/tiles/base/{z}/{x}/{y}.png` (256 px, zoom 0-18; older app versions use the same path on `ski-tracker.maxkendall.com`) |
| Relief URL | `https://falllineapp.co.uk/tiles/terrain/{z}/{x}/{y}.png` (zoom 0-12; likewise) |
| Renderer | Proxmox CT 110 "ski-tiles" (192.168.0.209, Debian 12): Docker container `ski-tiles` (`maptiler/tileserver-gl:v5.7.0`, compose project `ski-tiles`, `tiles/docker-compose.yml`), published `3078:8080`; a `DOCKER-USER` rule in CT 110 admits only server1 (192.168.0.151). 2 CPUs, 1.5 GB, restarts by itself |
| Map data | `/srv/ski-tiles/data` in CT 110 (read-only in the container): `basemap.pmtiles` (six regions, zoom 0-15, about 27 GB), `world.pmtiles` (0.2 GB), style, fonts, sprites, `config.json`. What it was built from: `/srv/ski-tiles/BUILD.txt`. `/srv/ski-tiles` is NFS from OMV (`/export/ski-tiles`), mounted on the Proxmox host at `/mnt/omv/ski-tiles` and passed into CT 110 as `mp0` |
| Source of the data | Daily Protomaps planet build (`https://build.protomaps.com/<YYYYMMDD>.pmtiles`), cut by `pmtiles extract` with range requests. OpenStreetMap data, ODbL |
| Relief | nginx fetches `https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png` once and keeps it |
| nginx (server1) | `/etc/nginx/conf.d/ski-tiles.conf` (cache zones `ski_tiles_base`, `ski_tiles_terrain`; rate-limit zone `ski_tiles`, 50r/s burst 200) and `/etc/nginx/snippets/ski-tiles.conf` (`location ^~ /tiles/base/` → `http://192.168.0.209:3078/styles/base/...`, `location ^~ /tiles/terrain/` → AWS), included by one line in the 443 server block, above `location /` |
| Cache (server1) | `/var/cache/nginx/ski-tiles/base` (max 8 GB, 30 days) and `.../terrain` (max 4 GB, a year). `X-Cache-Status` on every answer |
| Cache purge | `/usr/local/sbin/ski-tiles-purge-base` on server1 empties the base cache. `build-basemap.sh` calls it from CT 110 over SSH with a forced-command key limited to `from="192.168.0.209"` (`SKI_TILES_PURGE_SSH` / `SKI_TILES_PURGE_KEY`, e.g. in `/etc/ski-tiles.env` in CT 110); without those it only warns |
| Disk | OMV share: about 30 GB steady, 60 GB while a refresh runs. server1: up to 12 GB of cache |
| CPU | 0.1-0.3 s of a core per tile the first time; nginx file reads afterwards |
| Refresh | By hand from the Proxmox host: `pct exec 110 -- /opt/ski-tracker-server/tiles/build-basemap.sh` (in tmux session `ski-tiles-build`, log `/root/build-basemap.log` in CT 110). The quarterly timer is not enabled |
| Credit | "© OpenStreetMap contributors (ODbL), Protomaps"; relief: Terrain Tiles (Mapzen, with the sources listed in `tiles/README.md`) |
| Backups | None needed: everything can be rebuilt by `build-basemap.sh` |

### Rebuild runbook

In short (details, including copying the scripts to CT 110 first, in
[`tiles/README.md`](tiles/README.md), "Rebuilding and refreshing"). From the Proxmox host:

```bash
# CT 110's scripts are not updated by deploys: pct push any changed file first
pct exec 110 -- /opt/ski-tracker-server/tiles/build-basemap.sh --dry-run      # optional: sizes
pct exec 110 -- tmux new-session -d -s ski-tiles-build \
  'bash -o pipefail -c "/opt/ski-tracker-server/tiles/build-basemap.sh 2>&1 | tee /root/build-basemap.log"'
pct exec 110 -- /opt/ski-tracker-server/tiles/build-basemap.sh --style-only   # style/config only
```

If the log says the base cache was not emptied, run `sudo /usr/local/sbin/ski-tiles-purge-base`
on server1. Then `tiles/verify.sh` from anywhere: every line must say ok.

### Notes

- **With the website change** ("Website" below): the two tile locations are `^~` prefix locations,
  so `location /` (static root) and `@node` never see `/tiles/...`, whichever is applied first.
  The site build must never write a `tiles/` directory; it has no reason to.
- **Server deploys** copy `server/tiles/` to server1 along with the rest and restart only
  `ski-tracker.service`. They do not touch CT 110, its scripts, the container or nginx. After a
  change to the nginx files, copy them over the live ones on server1 by hand and
  `sudo nginx -t && sudo systemctl reload nginx` (not `install.sh`). After a change to the style
  or scripts, copy them to CT 110 and run `build-basemap.sh --style-only` there.
- **Old app versions** keep asking OpenStreetMap, opensnowmap and AWS directly, as before; nothing
  here changes for them.
- **Outside the six regions** the base map is a soft world overview only; see "Coverage" in
  `tiles/README.md` for adding a region.
- **Uptime.** Worth a second Uptime Kuma monitor on
  `https://falllineapp.co.uk/tiles/base/0/0/0.png`.


## Website

The public website is a static directory, like the SideStore files and the privacy page. It does not
go through the Node friend server.

| What | Where |
|------|--------|
| Files | `/var/www/ski-tracker-site` (owner `ski-tracker-gha`, mode 755; nginx reads as `www-data`) |
| Source in repo | `site/` (see [`../site/README.md`](../site/README.md)); built into `site/dist/` |
| Deploy | **Deploy site** workflow (`.github/workflows/deploy-site.yml`) on the `server1-ski-tracker` runner: `node site/build.mjs`, `node site/check.mjs`, `rsync -a --delete site/dist/ /var/www/ski-tracker-site/`, then it checks that `/`, `/privacy/` and `/health` answer 200. No sudo. Runs on pushes to `main` that change `site/`, or by hand |
| Deployed commit | `/var/www/ski-tracker-site/DEPLOYED.txt` |
| Pages | `/`, `/guides/`, `/how-to-track-skiing-with-your-phone/`, `/ski-with-friends-location-sharing/`, `/faq/`, `/compare/`, `/apps-like-slopes/`, `/slopes-free-version-and-prices/`, `/slopes-vs-fall-line/`, `/slopes-for-android/`, `/slopes-friends-location-free/`, `/free-slopes-alternative/`, `/404.html` |
| Other files | `/assets/*` (hashed names), `/sitemap.xml`, `/robots.txt`, `/llms.txt`, `/llms-full.txt`, `/site.webmanifest`, favicons, `/og.png`, the IndexNow key `/a4ef8129b6686a048afedf2520e53b5d.txt` |

The build refuses to write anything under `/privacy`, `/api`, `/j`, `/health`, `/strava` or `/ios`,
and the privacy page stays where it is (`/var/www/ski-tracker-public/privacy/`, above).

### One-time setup on server1

1. Create the directory (the workflow fails early with this command in its message if it is missing):

   ```bash
   sudo install -d -o ski-tracker-gha -g ski-tracker-gha -m 755 /var/www/ski-tracker-site
   ```

2. In `/etc/nginx/sites-available/ski-tracker.maxkendall.com`, turn the present `location /` (which
   proxies everything to `127.0.0.1:3077`) into a static root that falls back to the proxy. Leave
   the `/privacy/`, `/ios/` and `/api/` locations exactly as they are.

   ```nginx
   # Static website first; anything it does not have goes to the friend server as before
   # (/health, /j/<code>, /strava/..., and /api/... if that has no location of its own).
   location / {
       root /var/www/ski-tracker-site;
       try_files $uri $uri/index.html @node;
   }

   # Hashed file names: cache for a year.
   location /assets/ {
       root /var/www/ski-tracker-site;
       try_files $uri =404;
       add_header Cache-Control "public, max-age=31536000, immutable";
   }

   location @node {
       # Move here, unchanged, everything "location /" contains today:
       # proxy_pass http://127.0.0.1:3077; the proxy_set_header lines (X-Real-IP);
       # limit_req zone=ski_tracker ...; and so on.
   }
   ```

   Then `sudo nginx -t && sudo systemctl reload nginx`.

3. Run *Actions → Deploy site → Run workflow* on `main` (or push a change under `site/`).

Check afterwards:

```bash
curl -sI https://falllineapp.co.uk/ | head -1                          # 200, text/html
curl -s  https://falllineapp.co.uk/health                              # {"ok":true}, still from Node
curl -sI https://falllineapp.co.uk/privacy/ | head -1                  # 200, unchanged
curl -s  https://falllineapp.co.uk/api/ | head -c 80                   # JSON from Node
curl -sI https://falllineapp.co.uk/j/4XXD-1VFT | head -1               # the invite page, from Node
node server/tools/simulate.js https://falllineapp.co.uk                # friend API end to end
# The old host, for old installs:
curl -sI https://ski-tracker.maxkendall.com/faq/ | head -3             # 301 to https://falllineapp.co.uk/faq/
curl -s  https://ski-tracker.maxkendall.com/health                     # {"ok":true}, not redirected
curl -s  https://ski-tracker.maxkendall.com/api/ | head -c 80          # JSON from Node, not redirected
```

### Notes on the nginx change

- **Order of safety.** Until the directory has files in it, `try_files` finds nothing and every
  request goes to `@node`, exactly as today. So the nginx change can be applied before the first
  deploy without anything changing for the apps.
- **Old app versions** call `/api/...`, `/health`, `/j/...` and (if ever switched on) `/strava/...`.
  None of those exists in the site directory, and the site build and `site/check.mjs` both refuse to
  produce them, so they keep reaching Node.
- **Headers.** If the server block sets security headers with `add_header`, note that a location
  with its own `add_header` (as `/assets/` above) does not inherit them; re-state them there, as the
  `/privacy/` location does.
- **A path without its trailing slash** (`/faq`) is not a file, so it falls through to Node and gets
  the JSON 404. The site only ever links to `/faq/`. To redirect instead, use
  `index index.html; try_files $uri $uri/ @node;` with `absolute_redirect off;` in `location /`
  (nginx then answers `/faq` with a 301 to `/faq/`). Not tested here.
- **`/404.html`** is deployed but is only shown if nginx is told to use it. Unknown paths reach Node,
  which answers with its JSON 404, and that must stay so for `/api/`. If a friendly 404 for browsers
  is wanted later, give `/api/`, `/health`, `/j/` and `/strava/` their own proxy locations first and
  only then end `location /` with `=404` and `error_page 404 /404.html;`.
- **Cloudflare** caches by file extension: after a deploy, HTML is fetched fresh (it is not cached by
  default), and hashed assets get new names, so no purge is needed. `<!--email_off-->` around the
  contact address stops Cloudflare's email obfuscation from adding a script to the pages.
- **IndexNow.** After the first deploy, and after content changes: `node site/build.mjs && node
  site/indexnow.mjs` (see `site/README.md`). It is never run by CI.
