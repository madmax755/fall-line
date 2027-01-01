# Fall Line website

The public site at https://falllineapp.co.uk/ (canonical; the old host https://ski-tracker.maxkendall.com 301s its HTML pages here) : fourteen pages, including German and French home pages, a 404 page, and the files search
engines and AI assistants read (`sitemap.xml`, `robots.txt`, `llms.txt`, `llms-full.txt`, JSON-LD).
Plain HTML and one stylesheet. No JavaScript, no web fonts, no npm dependencies.

## House style

- **Phone first.** Design at 390 px wide, then scale up. Comparisons are tables on wide screens and
  stacked cards on phones (`cmpTable` in `src/layout.mjs`, `.cmp` in `src/style.css`). Store
  buttons are at least 56 px tall. The header is sticky and carries "Get the app", which jumps to the
  page's one call to action (`id="get"`).
- **Sell in this order:** the best ski tracker first: automatic run and lift tracking; offline piste
  maps; directions by piste and lift; friends on the map. Free (no ads, no account needed, no subscription)
  comes second, as the bonus, never as the headline. Then history, health apps, GPX export, open
  source. "Best" is a headline claim only: on the pages that name other apps, every claim about a
  specific feature must be something the sources say.
- **Short.** No page's main content may exceed 700 words (900 for `/compare/`, 500 for the home page);
  `check.mjs` enforces it. Plain, confident British English. No hedging, no disclaimer boxes: if a
  source does not say something, leave the cell or sentence out. `check.mjs` rejects "not stated",
  "who is writing" and similar.
- **True.** No reviews, ratings, rankings, user numbers or awards, and no feature the repository does
  not have. `check.mjs` rejects `aggregateRating` and `review` in JSON-LD, and "#1", "award", "rated"
  and "stars" anywhere.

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

The exception is a set of short pages for people who are searching for the Slopes app. Each has a
quick answer in the page head, a comparison card, the call to action with store buttons, and its
sources as small footnote links:

| Page | For someone asking |
|---|---|
| `/slopes-vs-fall-line/` | how the two differ, feature by feature |
| `/slopes-free-version-and-prices/` | what Slopes' free version includes and what its tiers and day passes cost |
| `/slopes-for-android/` | whether Slopes is on Android, what is iPhone only, Wear OS |
| `/slopes-friends-location-free/` | whether Slopes' friend location is free and how it works |
| `/apps-like-slopes/` | which other ski trackers exist (five of them) |

Those five (`slopesIntent: true` in the page module), the comparison table `/compare/` and the index
`/guides/` (`otherApps: true`) are the only pages where the word "Slopes" may appear, in any sense
and including link addresses. `check.mjs` fails otherwise, so the shared header and footer link only
to `/guides/` and `/compare/`, and pages that are not Slopes guides must not link to one. The one
affiliation note is a single footer line on these pages, added by `src/layout.mjs`. To add a Slopes
guide: write the page with a distinct question, title, H1 and quick answer, in 200 to 400 words, with
`vsTable` or `cmpTable`, `ctx.cta()`, `related()` and `sources()` from `src/data/slopes.mjs`; mark it
`guide: true` and `slopesIntent: true`; then add it to `src/pages/index.mjs`, `RELATED` in
`src/data/slopes.mjs`, the list in `src/pages/guides.mjs` and `SLOPES_PAGES` in `check.mjs`.

`check.mjs` verifies that every page has a unique title and description, a canonical, Open Graph and
Twitter tags and JSON-LD that parses; that internal links, anchors and images resolve; that the
sitemap lists exactly the pages; that robots.txt names every crawler; that JSON-LD and the home page
do not claim a store that is not live; that every page has exactly one call to action; and that
nothing is produced under `/privacy`, `/api`, `/j`, `/health`, `/strava`, `/ios` or `/tiles`, which
belong to the friend server and other directories on the host. It also enforces the rules above, and
that each Slopes guide and `/compare/` has a comparison card, a dated sources footnote, the call to
action in the page and links to the others.

## Layout

```
site/
  build.mjs            the build
  check.mjs            the checks
  indexnow.mjs         submit the sitemap's URLs to IndexNow (run by hand)
  src/config.json      site URL, STORE STATES, dates, contact, IndexNow key
  src/layout.mjs       page shell, page head, store buttons, comparison cards, icons, JSON-LD helpers
  src/style.css        the one stylesheet (light and dark)
  src/pages/*.mjs      one module per page; index.mjs lists them (`guide: true` puts a page
                       under the Guides breadcrumb). home.mjs renders /, /de/ and /fr/.
  src/data/faq.mjs     the thirteen questions and answers (FAQ page, home teaser, FAQPage JSON-LD, llms-full.txt)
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

That changes the buttons and the small status line under them on every page, the "Where can I get
it?" answer in the FAQ, `llms.txt` and `llms-full.txt`, and the JSON-LD (`downloadUrl` and `InStock`
appear only for live stores). Also set `updated` to today's date (it is the default sitemap
`lastmod` and the pages' `dateModified`). The `note` strings are the few words shown in the status
line while a store is not live ("Android: <note>. iPhone: <note>."). Update the German and French
entries in `notes` together with the English `note`. iOS is listed first. While Android is
`testing`, its button is outlined ("Request Android beta") and uses `stores.android.betaRequestUrl`
(a mailto) rather than the Play listing; when it is `live` the button is "Get it on Google Play"
and uses `stores.android.url`.

## Keeping the comparison honest

`src/data/compare.mjs` holds what other apps' own websites and store listings said on 15 December
2026, with the source of each. Prices and tiers change: re-read the sources before each season,
update the cells and `SOURCES`, and set `comparisonChecked` in `config.json` and `CHECKED` in
`src/data/slopes.mjs`. Where a source says nothing, leave the cell empty (`''`): it is dropped from
the phone cards and blank in the table. Never guess, and never write a "no" that no source gives.
Slopes' prices are in `src/data/slopes.mjs` (`PRICES`, with the source list `SRC`); the Slopes
guides in `src/pages/` quote some of them in cells and sentences, so search those files for an old
figure when one changes.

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

The retired guide redirects through `site/nginx/retired-guides.conf`. Install the file on server1
as `/etc/nginx/snippets/fall-line-retired-guides.conf`, then add
`include /etc/nginx/snippets/fall-line-retired-guides.conf;` inside the canonical HTTPS server block
and the HTTPS server block for `ski-tracker.maxkendall.com`. Run `sudo nginx -t` before reloading
nginx. The redirect takes effect when the replacement HTML is deployed. The Deploy site workflow
checks the replacement and its redirect after publishing.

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
favicons; `--og-only` redraws just the share picture. The favicons, `public/favicon.svg` and
`assets/img/icon-96.png` are also written straight from the app icon's SVG by
`python3 tool/make_icon.py --copies`, which leaves `og.png` alone.
