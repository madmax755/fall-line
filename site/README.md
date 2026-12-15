# Fall Line website

The public site at https://ski-tracker.maxkendall.com/ : twelve pages, a 404 page, and the files search
engines and AI assistants read (`sitemap.xml`, `robots.txt`, `llms.txt`, `llms-full.txt`, JSON-LD).
Plain HTML and one stylesheet. No JavaScript, no web fonts, no npm dependencies.

## Build and check

```sh
node site/build.mjs     # writes site/dist/ (gitignored)
node site/check.mjs     # validates dist; exits 1 with a list of problems
cd site/dist && python3 -m http.server 8765   # look at it: http://127.0.0.1:8765/
```

Node 20 or later, built-ins only. The build is deterministic: dates come from `src/config.json`, not
from the clock.

## Fall Line stands alone

The site presents Fall Line on its own merits. It is not branded as an alternative to any other app,
and no other ski app is named on the home page, the tracking and friends guides, the FAQ, the 404
page, the header, the footer, `llms.txt` or `llms-full.txt`.

The exception is a set of guides for people who are searching for the Slopes app. They are honest,
sourced pages that also say where Fall Line fits:

| Page | For someone asking |
|---|---|
| `/slopes-free-version-and-prices/` | what Slopes' free version includes and what its tiers, family plans and day passes cost |
| `/slopes-vs-fall-line/` | how the two differ, feature by feature, and who each suits |
| `/slopes-for-android/` | whether Slopes is on Android, what is iOS only, Wear OS |
| `/slopes-friends-location-free/` | how Slopes' friend location works and whether it is free |
| `/apps-like-slopes/` | which other ski trackers exist (a roundup of five) |
| `/free-slopes-alternative/` | whether there is a free alternative |

Those six (`slopesIntent: true` in the page module), the comparison table `/compare/` and the index
`/guides/` (`otherApps: true`) are the only pages where the word "Slopes" may appear, in any sense
and including link addresses. `check.mjs` fails otherwise, so the shared header and footer link only
to `/guides/` and `/compare/`, and pages that are not Slopes guides must not link to one. To add a
Slopes guide: write the page with a distinct question, title and H1, at least 500 words, the
disclosure and Sources sections from `src/data/slopes.mjs`, mark it `guide: true` and
`slopesIntent: true`, then add it to `src/pages/index.mjs`, `RELATED` in `src/data/slopes.mjs`, the
list in `src/pages/guides.mjs` and `SLOPES_PAGES` in `check.mjs`.

`check.mjs` verifies that every page has a unique title and description, a canonical, Open Graph and
Twitter tags and JSON-LD that parses; that internal links, anchors and images resolve; that the
sitemap lists exactly the pages; that robots.txt names every crawler; that JSON-LD and the home page
do not claim a store that is not live; and that nothing is produced under `/privacy`, `/api`, `/j`,
`/health`, `/strava` or `/ios`, which belong to the friend server and other directories on the host. It also enforces the rule above,
and that each Slopes guide has 500 words or more, a Sources section, a "checked <month>" statement,
the not-affiliated disclosure, a Guides breadcrumb and links to the other Slopes guides.

## Layout

```
site/
  build.mjs            the build
  check.mjs            the checks
  indexnow.mjs         submit the sitemap's URLs to IndexNow (run by hand)
  src/config.json      site URL, STORE STATES, dates, contact, IndexNow key
  src/layout.mjs       page shell, store buttons, JSON-LD helpers
  src/style.css        the one stylesheet (light and dark)
  src/pages/*.mjs      one module per page; index.mjs lists them (`guide: true` puts a page
                       under the Guides breadcrumb)
  src/data/faq.mjs     questions and answers (FAQ page, home teaser, FAQPage JSON-LD, llms-full.txt)
  src/data/compare.mjs facts about other apps and their sources (/compare/ and /apps-like-slopes/ only)
  src/data/slopes.mjs  Slopes prices and sources, and the shared parts of the Slopes guides
  src/llms.mjs         llms.txt and llms-full.txt
  assets/img/          screenshots (WebP, 360 and 720 px wide) and the header icon; hashed into dist/assets/
  public/              copied as is: favicons, og.png (share picture), app icons, the IndexNow key file
  tools/make-images.py regenerates assets/img and public/*.png from the store artwork (needs Pillow)
```

CSS and images get a content hash in their file name (`/assets/style.21896cf8b4.css`), so they can be
cached for a year. HTML is not hashed.

## When a store goes live

One line each in `src/config.json`, then build, check and deploy:

```json
"ios":     { "state": "live", ... }     // was "coming-soon"
"android": { "state": "live", ... }     // was "testing"
```

That changes the buttons on every page, the availability sentences in the FAQ, `llms.txt` and
`llms-full.txt`, the comparison table's Fall Line column, the availability sentences in the Slopes
guides, and the JSON-LD (`downloadUrl` and
`InStock` appear only for live stores). Also set `updated` to today's date (it is the sitemap's
`lastmod` and the pages' `dateModified`). The `note` strings are shown only while a store is not live.

Hand-written sentences that mention the December 2026 release state and are worth a read at the same
time: the "Slopes is established; Fall Line is new" points in `src/pages/slopes.mjs`, "About Fall
Line's own column" in `src/pages/compare.mjs`, the "Track record" row in `src/pages/slopes-vs.mjs`,
and the Fall Line sections of `src/pages/apps-like-slopes.mjs` and `src/pages/slopes-android.mjs`.

## Keeping the comparison honest

`src/data/compare.mjs` holds what other apps' own websites and store listings said on 15 December
2026, with the source of each. Prices and tiers change: re-read the sources before each season,
update the cells and `SOURCES`, and set `comparisonChecked` in `config.json`. Say "not stated" where
a source says nothing; never guess. Slopes' prices are in
`src/data/slopes.mjs` (`PRICES`, with the source list `SRC`); the Slopes guides in `src/pages/`
quote some of them in sentences, as do `src/pages/apps-like-slopes.mjs` for the other apps, so
search those files for an old figure when one changes.

The site must stay true to the app: no reviews, ratings, user numbers or awards, and no feature the
repository does not have. `check.mjs` rejects `aggregateRating` and `review` in JSON-LD.

## Deploy

Pushing to `main` with changes under `site/` runs the **Deploy site** workflow
(`.github/workflows/deploy-site.yml`) on the server1 runner: build, check, then
`rsync -a --delete site/dist/ /var/www/ski-tracker-site/`, then it fetches `/`, `/privacy/` and
`/health` and fails unless all three answer 200. It can also be started by hand
(`gh workflow run deploy-site.yml --ref main`), which is needed after an automatic merge of a
`claude/**` branch, because merges made with `GITHUB_TOKEN` do not start push workflows.

The server needs two things once (details in [`../server/README-infra.md`](../server/README-infra.md),
"Website"): the directory `/var/www/ski-tracker-site` owned by `ski-tracker-gha`, and this in the
nginx vhost, replacing the present `location /` that proxies everything to Node:

```nginx
# Static website first; anything it does not have goes to the friend server as before.
location / {
    root /var/www/ski-tracker-site;
    try_files $uri $uri/index.html @node;
}
location /assets/ {
    root /var/www/ski-tracker-site;
    try_files $uri =404;
    add_header Cache-Control "public, max-age=31536000, immutable";
}
location @node {
    # ... the proxy_pass, headers and limit_req that "location /" has today ...
}
# location /privacy/, /ios/ and /api/ stay exactly as they are.
```

`/api/`, `/health`, `/j/<code>` and `/strava/` are not in the site directory, so they fall through
to Node unchanged.

## IndexNow

`public/a4ef8129b6686a048afedf2520e53b5d.txt` is the IndexNow key (the same value is `indexNowKey`
in `config.json`). After a deploy that changed content:

```sh
node site/build.mjs && node site/indexnow.mjs --dry-run   # shows what would be sent
node site/indexnow.mjs                                    # sends it
```

It refuses to send until the key file is live on the site.

## Images

The screenshots are the App Store set (iPhone 6.9"), resized to WebP. To regenerate after the store
screenshots or the icon change: `python3 site/tools/make-images.py --shots <dir> --icon <png>`
(defaults are the paths on the build machine). It also redraws `public/og.png` (1200×630) and the
favicons. `public/favicon.svg` is drawn by hand to match the icon.
