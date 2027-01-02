#!/usr/bin/env node
// Checks site/dist after a build. Node 20+, built-ins only. Exits 1 on any problem.
//
//   node site/build.mjs && node site/check.mjs

import { existsSync, readFileSync, readdirSync, statSync } from 'node:fs';
import { dirname, join, relative } from 'node:path';
import { fileURLToPath } from 'node:url';
import { APPS } from './src/data/compare.mjs';
import { esc, plain } from './src/layout.mjs';

const ROOT = dirname(fileURLToPath(import.meta.url));
const DIST = join(ROOT, 'dist');
const config = JSON.parse(readFileSync(join(ROOT, 'src/config.json'), 'utf8'));
const SITE = config.siteUrl;

// Served by the friend server or other static directories on the same host.
const RESERVED = ['api', 'health', 'j', 'strava', 'privacy', 'ios', 'tiles'];
// Links to these are fine although the site does not produce them.
const EXTERNAL_PATHS = ['/privacy/'];

// Fall Line is presented on its own. The word "Slopes" (the name of another
// app, and in any other sense too, so that nobody has to judge) may appear only
// on the guides written for people searching for that app, on the comparison
// table and on the guides index. Not in the home page, the other guides, the
// FAQ, the 404, the shared header and footer (so not in links from them
// either), the llms files, robots.txt, the manifest or the stylesheet.
const SLOPES_PAGES = ['/slopes-free-version-and-prices/', '/slopes-vs-fall-line/',
  '/slopes-for-android/', '/apps-like-slopes/', '/slopes-friends-location-free/'];
const SLOPES_ALLOWED = [...SLOPES_PAGES, '/compare/', '/guides/'];
const HOME_PAGES = new Map([
  ['/', { lang: 'en-GB', quality: /^The best ski tracker\b/i }],
  ['/de/', { lang: 'de-DE', quality: /^Der beste Ski-Tracker\b/i }],
  ['/fr/', { lang: 'fr-FR', quality: /^Le meilleur tracker de ski\b/i }],
]);
const HOME_ALTERNATES = [...HOME_PAGES].map(([path, { lang }]) => [lang, SITE + path]);
HOME_ALTERNATES.push(['x-default', SITE + '/']);
const FAQ_ARTICLE_PAGES = ['/best-free-ski-tracker-app/', '/ski-tracker-app-for-android/'];
const OWN_PAGES = [...HOME_PAGES.keys(), '/how-to-track-skiing-with-your-phone/', '/ski-with-friends-location-sharing/', '/faq/', ...FAQ_ARTICLE_PAGES];
const OTHER_APP_NAMES = new RegExp(`\\b(?:${APPS.slice(2).map((name) => name.replaceAll(' ', '[\\s-]*')).join('|')})\\b`, 'i');
const ALTERNATIVE_CLAIM = /\b(?:slopes\s+alternatives?|alternatives?\s+to\s+slopes)\b/i;

// Word limits for <main>, and phrases that hedge instead of saying something.
const MAX_WORDS = 700;
const MAX_WORDS_COMPARE = 900;
const MAX_WORDS_HOME = 500;
const BANNED = [/not stated/i, /who is writing/i, /as far as we (could|can) (find|tell)/i, /we (did|could) not (find|read)/i];

// "Best" is a headline claim. Rankings, ratings and awards would be invented
// facts, so none may appear anywhere: pages (text, meta tags and JSON-LD), the
// llms files or the manifest.
const RATING_CLAIMS = [/#\s?1\b/, /\b(?:no\.|number)\s?(?:1|one)\b/i, /\bawards?\b|\baward-winning\b/i, /\b(?:top-|best-|highest-)?rated\b/i,
  /\bstars?\b/i, /\b\d(?:\.\d)?\s?\/\s?5\b/, /\btestimonials?\b/i];
const ratingClaim = (text) => {
  for (const re of RATING_CLAIMS) { const m = text.match(re); if (m) return m[0]; }
  return null;
};

const problems = [];
const bad = (where, what) => problems.push(`${where}: ${what}`);

if (!existsSync(DIST)) {
  console.error('site/dist does not exist: run node site/build.mjs first');
  process.exit(1);
}

const walk = (dir) => readdirSync(dir).flatMap((n) => {
  const p = join(dir, n);
  return statSync(p).isDirectory() ? walk(p) : [p];
});
const files = walk(DIST).map((f) => '/' + relative(DIST, f).split('\\').join('/'));
const fileSet = new Set(files);

// 1. Nothing where the server or other directories live.
for (const f of files) {
  const top = f.split('/')[1].replace(/\.[^.]+$/, '');
  if (RESERVED.includes(top)) bad(f, `the site must not produce anything under /${top}`);
}

/** Does a site-relative URL resolve to a built file? */
function resolves(path) {
  const clean = path.split('#')[0].split('?')[0];
  if (EXTERNAL_PATHS.some((p) => clean === p || clean.startsWith(p))) return true;
  if (clean.endsWith('/')) return fileSet.has(`${clean}index.html`);
  return fileSet.has(clean);
}

const htmlFiles = files.filter((f) => f.endsWith('.html'));
const pagePaths = [];
const titles = new Map();
const descriptions = new Map();
const attr = (html, re) => (html.match(re) || [])[1];

for (const f of htmlFiles) {
  const html = readFileSync(join(DIST, f), 'utf8');
  const is404 = f === '/404.html';
  const path = f.endsWith('/index.html') ? f.slice(0, -'index.html'.length) : f;
  const home = HOME_PAGES.get(path);
  const lang = home?.lang || 'en-GB';
  const main = attr(html, /<main id="main">([\s\S]*?)<\/main>/) || '';
  if (!is404) pagePaths.push(path);

  if (attr(html, /^<!doctype html>\s*<html lang="([^"]+)">/i) !== lang) bad(f, `missing doctype or lang="${lang}"`);
  const title = attr(html, /<title>([^<]+)<\/title>/);
  const description = attr(html, /<meta name="description" content="([^"]+)"/);
  if (!title) bad(f, 'no <title>');
  else {
    if (title.length > 70) bad(f, `title is ${title.length} characters (over 70)`);
    if (titles.has(title)) bad(f, `same title as ${titles.get(title)}`);
    titles.set(title, f);
  }
  if (!description) bad(f, 'no meta description');
  else {
    if (description.length < 70 || description.length > 160) bad(f, `description is ${description.length} characters (want 70 to 160)`);
    if (descriptions.has(description)) bad(f, `same description as ${descriptions.get(description)}`);
    descriptions.set(description, f);
  }
  if (!/<meta name="viewport"/.test(html)) bad(f, 'no viewport');
  if ((html.match(/<h1[\s>]/g) || []).length !== 1) bad(f, 'needs exactly one <h1>');
  if (!/<main id="main">/.test(html)) bad(f, 'no <main>');

  const canonical = attr(html, /<link rel="canonical" href="([^"]+)"/);
  if (is404) {
    if (canonical) bad(f, '404 page must not have a canonical');
    if (!/<meta name="robots" content="noindex">/.test(html)) bad(f, '404 page must be noindex');
  } else {
    if (canonical !== SITE + path) bad(f, `canonical is ${canonical}, expected ${SITE + path}`);
    if (attr(html, /<meta property="og:url" content="([^"]+)"/) !== SITE + path) bad(f, 'og:url does not match the canonical');
  }
  for (const p of ['og:title', 'og:description', 'og:image', 'og:type']) {
    if (!new RegExp(`<meta property="${p}" content="[^"]+"`).test(html)) bad(f, `no ${p}`);
  }
  for (const p of ['twitter:card', 'twitter:title', 'twitter:image']) {
    if (!new RegExp(`<meta name="${p}" content="[^"]+"`).test(html)) bad(f, `no ${p}`);
  }
  if (home) {
    const head = attr(html, /<head>([\s\S]*?)<\/head>/) || '';
    const alternates = [...head.matchAll(/<link\b[^>]*\bhreflang="[^"]+"[^>]*>/g)].map(([tag]) =>
      [attr(tag, /\shreflang="([^"]+)"/), attr(tag, /\shref="([^"]+)"/), attr(tag, /\srel="([^"]+)"/)]);
    if (alternates.length !== HOME_ALTERNATES.length || HOME_ALTERNATES.some(([language, url]) =>
      !alternates.some(([tagLanguage, href, rel]) => tagLanguage === language && href === url && rel === 'alternate'))) {
      bad(f, 'needs reciprocal en-GB, de-DE, fr-FR and x-default hreflang links');
    }
    if (attr(head, /<meta property="og:locale" content="([^"]+)"/) !== lang.replace('-', '_')) bad(f, 'og:locale does not match the page language');
    if (!description || attr(head, /<meta property="og:description" content="([^"]+)"/) !== description ||
      attr(head, /<meta name="twitter:description" content="([^"]+)"/) !== description) {
      bad(f, 'social descriptions must match the meta description');
    }
  }
  const og = attr(html, /<meta property="og:image" content="([^"]+)"/);
  if (og) {
    if (!og.startsWith(SITE + '/')) bad(f, 'og:image must be an absolute URL on the site');
    else if (!resolves(og.slice(SITE.length))) bad(f, `og:image ${og} is not in dist`);
  }

  // JSON-LD
  const blocks = [...html.matchAll(/<script type="application\/ld\+json">([\s\S]*?)<\/script>/g)].map((m) => m[1]);
  if (!is404 && !blocks.length) bad(f, 'no JSON-LD');
  const nodes = [];
  for (const b of blocks) {
    try {
      const data = JSON.parse(b);
      if (data['@context'] !== 'https://schema.org') bad(f, 'JSON-LD @context is not https://schema.org');
      nodes.push(...(data['@graph'] || [data]));
    } catch (e) {
      bad(f, `JSON-LD does not parse: ${e.message}`);
    }
  }
  const text = JSON.stringify(nodes);
  if (/aggregateRating|"review"/i.test(text)) bad(f, 'JSON-LD must not contain ratings or reviews');
  const types = nodes.map((n) => n['@type']);
  if (!is404) {
    if (!types.includes('WebSite')) bad(f, 'JSON-LD has no WebSite');
    if (!home && !types.includes('BreadcrumbList')) bad(f, 'JSON-LD has no BreadcrumbList');
    if (home && nodes.find((n) => n['@type'] === 'WebSite')?.inLanguage !== lang) bad(f, 'WebSite JSON-LD language does not match the page');
  }
  const faq = nodes.find((n) => n['@type'] === 'FAQPage');
  if ((home || path === '/faq/' || FAQ_ARTICLE_PAGES.includes(path)) && !faq) bad(f, 'no FAQPage with questions');
  if (FAQ_ARTICLE_PAGES.includes(path)) {
    if (!types.includes('Article')) bad(f, 'no Article JSON-LD');
    if (!html.includes(`<link rel="alternate" hreflang="en-GB" href="${SITE + path}">`)) {
      bad(f, 'no en-GB hreflang for the guide');
    }
  }
  if (faq) {
    if (home && faq.inLanguage !== lang) bad(f, 'FAQPage JSON-LD language does not match the page');
    const markup = home
      ? /<details><summary>([^<]+)<\/summary>([\s\S]*?)<\/details>/g
      : /<div><h3>([^<]+)<\/h3>([\s\S]*?)<\/div>/g;
    const visible = new Map([...main.matchAll(markup)].map(([, question, answer]) => [plain(question), plain(answer)]));
    const entries = Array.isArray(faq.mainEntity) ? faq.mainEntity : [];
    if (!entries.length) bad(f, 'FAQPage without questions');
    if (home && new Set(entries.map((q) => q?.name)).size !== visible.size) bad(f, 'FAQPage must cover all Quick answers');
    for (const q of entries) {
      if (!q?.name || !q.acceptedAnswer?.text) bad(f, 'FAQ question without a name or answer');
      else if (visible.get(q.name) !== q.acceptedAnswer.text) bad(f, `FAQ question and answer must match the page: ${q.name}`);
    }
  }

  // Stand-alone branding: the whole file is searched, so this covers the
  // title, description, Open Graph, JSON-LD, body text and link addresses.
  if (!SLOPES_ALLOWED.includes(path)) {
    const m = html.match(/.{0,50}slopes.{0,30}/i);
    if (m) bad(f, `mentions "Slopes", which only the Slopes guides, /compare/ and /guides/ may do: …${m[0].replace(/\s+/g, ' ')}…`);
  }
  const mainText = main.replace(/<[^>]+>/g, ' ');
  if (ALTERNATIVE_CLAIM.test(html) || ALTERNATIVE_CLAIM.test(plain(mainText))) {
    bad(f, 'describes Fall Line as an alternative to Slopes');
  }
  if (html.includes('/free-slopes-alternative')) bad(f, 'references the retired guide');
  // Short pages: the site sells an app, it does not lecture. /compare/ is the
  // one page allowed to be longer, because it is a table of six apps.
  const words = mainText.split(/\s+/).filter(Boolean).length;
  if (words > (path === '/compare/' ? MAX_WORDS_COMPARE : MAX_WORDS)) bad(f, `main content has ${words} words (limit ${path === '/compare/' ? MAX_WORDS_COMPARE : MAX_WORDS})`);
  if (home && words > MAX_WORDS_HOME) bad(f, `home page has ${words} words (limit ${MAX_WORDS_HOME})`);
  for (const re of BANNED) {
    const m = mainText.match(re);
    if (m) bad(f, `says "${m[0]}": state it plainly or leave it out`);
  }
  const claim = ratingClaim(html.replace(/\s(?:href|src|srcset|imagesrcset)="[^"]*"/g, ' '));
  if (claim) bad(f, `says "${claim}": no rankings, ratings, stars or awards`);
  // The home page sells quality first: the features come before the price.
  if (home) {
    const at = (id) => html.indexOf(`id="${id}"`);
    if (at('features') < 0 || at('free') < 0 || at('features') > at('free')) bad(f, 'the features section must come before the free section');
    const h1 = plain(attr(main, /<h1>([\s\S]*?)<\/h1>/) || '');
    if (!home.quality.test(h1) || /\b(?:free|gratis|kostenlos|gratuit)\b/i.test(h1)) bad(f, 'the H1 must lead with quality, not with free');
    const competitor = html.match(OTHER_APP_NAMES);
    if (competitor) bad(f, `mentions another app: ${competitor[0]}`);
  }
  // Exactly one call to action, the target of the header's "Get the app".
  if ((html.match(/\sid="get"/g) || []).length !== 1) bad(f, 'needs exactly one call to action with id="get"');
  if (!is404 && !/class="btn /.test(html)) bad(f, 'no store buttons');
  // The pages about other apps: sourced, dated, linked to each other, and with
  // the one trademark line in the footer.
  if (SLOPES_PAGES.includes(path) || path === '/compare/') {
    if (!/<p class="sources" id="sources">/.test(main)) bad(f, 'no sources footnote');
    if (!/Sources, read \d+ \w+ \d{4}/.test(main)) bad(f, 'the sources footnote does not say when they were read');
    if (!main.includes('id="get"')) bad(f, 'the call to action must be in the page, after the comparison');
    if (!/<table class="cmp /.test(main)) bad(f, 'no comparison card');
    for (const p of SLOPES_ALLOWED) {
      if (p !== path && !html.includes(`href="${p}`)) bad(f, `does not link ${p}`);
    }
  }
  if (SLOPES_PAGES.includes(path) && !html.includes('<li><a href="/guides/">Guides</a></li>')) bad(f, 'no Guides breadcrumb');
  const trademark = (html.match(/not affiliated/g) || []).length;
  if (trademark !== (SLOPES_ALLOWED.includes(path) ? 1 : 0)) bad(f, `"not affiliated" appears ${trademark} times (one footer line on pages that name other apps, none elsewhere)`);
  if (home) {
    const app = nodes.find((n) => n['@type'] === 'MobileApplication');
    if (!app) bad(f, 'no MobileApplication JSON-LD');
    else {
      if (app.inLanguage !== lang) bad(f, 'MobileApplication JSON-LD language does not match the page');
      const offers = [].concat(app.offers || []);
      if (!offers.length || offers.some((offer) => offer?.price !== '0' || offer.priceCurrency !== 'GBP')) bad(f, 'app offers must be price 0 GBP');
      const live = [];
      if (config.stores.android.state === 'live') live.push(config.stores.android.url);
      if (config.stores.ios.state === 'live') live.push(config.stores.ios.url);
      const claimed = [].concat(app.downloadUrl || [], app.installUrl || []);
      for (const u of claimed) if (!live.includes(u)) bad(f, `JSON-LD claims a download at ${u} but that store is not live in config.json`);
      for (const u of live) if (!claimed.includes(u)) bad(f, `store ${u} is live in config.json but missing from JSON-LD downloadUrl or installUrl`);
      for (const u of live) if (!offers.some((offer) => offer?.url === u)) bad(f, `store ${u} is live in config.json but missing from JSON-LD offers`);
      if (!live.length && offers.some((offer) => offer?.availability === 'https://schema.org/InStock')) bad(f, 'JSON-LD says InStock but no store is live');
      for (const s of app.screenshot || []) {
        if (!s.url.startsWith(SITE) || !resolves(s.url.slice(SITE.length))) bad(f, `JSON-LD screenshot ${s.url} is not in dist`);
      }
    }
    // A store that is not live must not be presented as a download.
    if (config.stores.ios.state !== 'live' && html.includes(config.stores.ios.url)) bad(f, 'links to the App Store although iOS is not live');
    const { ios, android } = config.stores;
    if (android.state !== 'live' && html.includes(`href="${esc(android.url)}"`)) bad(f, 'links to the Play listing although Android is not live');
    const storeGroups = [...html.matchAll(/<ul class="stores"[^>]*>([\s\S]*?)<\/ul>/g)].map((m) => m[1]);
    const expectedLinks = [ios, android].filter((store) => store.state === 'live').map((store) => store.url);
    if (storeGroups.length !== 2 || storeGroups.some((group) => expectedLinks.some((url) => !group.includes(`href="${esc(url)}"`)))) {
      bad(f, 'the hero and closing CTA must both link to the live stores in config.json');
    }
  }

  // Links, images and other references.
  const refs = [
    ...[...html.matchAll(/\s(?:href|src)="([^"]+)"/g)].map((m) => m[1]),
    ...[...html.matchAll(/\s(?:srcset|imagesrcset)="([^"]+)"/g)].flatMap((m) => m[1].split(',').map((s) => s.trim().split(/\s+/)[0])),
  ];
  const ids = new Set([...html.matchAll(/\sid="([^"]+)"/g)].map((m) => m[1]));
  for (const ref of refs) {
    if (ref.startsWith('#')) {
      if (!ids.has(ref.slice(1))) bad(f, `anchor ${ref} has no target on the page`);
    } else if (ref.startsWith('/')) {
      if (ref.startsWith('//')) bad(f, `protocol-relative URL ${ref}`);
      else if (!resolves(ref)) bad(f, `broken internal link ${ref}`);
      else {
        const [target, hash] = ref.split('#');
        if (hash && target.endsWith('/') && fileSet.has(`${target}index.html`)) {
          const other = readFileSync(join(DIST, `${target}index.html`), 'utf8');
          if (!other.includes(`id="${hash}"`)) bad(f, `link ${ref}: no id="${hash}" on that page`);
        }
        const top = ref.split('/')[1];
        if (['api', 'j', 'health', 'strava', 'ios'].includes(top)) bad(f, `links into the server's path ${ref}`);
      }
    } else if (ref.startsWith(SITE)) {
      if (!resolves(ref.slice(SITE.length) || '/')) bad(f, `broken absolute link ${ref}`);
    } else if (ref.startsWith('http://')) {
      bad(f, `insecure link ${ref}`);
    } else if (!/^(https:\/\/|mailto:)/.test(ref)) {
      bad(f, `relative or unknown URL ${ref} (use a path from /)`);
    }
  }
  for (const img of html.matchAll(/<img\s[^>]*>/g)) {
    if (!/\salt="/.test(img[0])) bad(f, `image without alt: ${img[0].slice(0, 80)}`);
    if (!/\swidth="\d+"/.test(img[0]) || !/\sheight="\d+"/.test(img[0])) bad(f, `image without width/height: ${img[0].slice(0, 80)}`);
  }
  if (/<script(?![^>]*application\/ld\+json)/.test(html)) bad(f, 'unexpected <script>');
  if (/\$\{|undefined|\[object Object\]|NaN/.test(html)) bad(f, 'template leak (${...}, undefined, [object Object] or NaN in the output)');
  // Cloudflare Email Obfuscation rewrites unprotected mailto hrefs to
  // /cdn-cgi/l/email-protection#... and injects a decoder script. The site
  // is meant to work with no JavaScript, so every mailto must sit inside
  // <!--email_off--> ... <!--/email_off-->.
  const outsideEmailOff = html.replace(/<!--email_off-->[\s\S]*?<!--\/email_off-->/g, '');
  if (/href="mailto:/i.test(outsideEmailOff)) {
    bad(f, 'mailto link is outside <!--email_off--> ... <!--/email_off--> (Cloudflare would obfuscate it)');
  }
}

// 2. Required files.
for (const f of ['/index.html', '/404.html', '/robots.txt', '/sitemap.xml', '/llms.txt', '/llms-full.txt', '/site.webmanifest',
  '/favicon.ico', '/favicon.svg', '/apple-touch-icon.png', '/icon-192.png', '/icon-512.png', '/og.png', `/${config.indexNowKey}.txt`]) {
  if (!fileSet.has(f)) bad(f, 'missing');
}
for (const p of [...OWN_PAGES, ...SLOPES_ALLOWED]) {
  if (!pagePaths.includes(p)) bad(p, 'page missing');
}

// 3. Sitemap lists every page and nothing else.
if (fileSet.has('/sitemap.xml')) {
  const xml = readFileSync(join(DIST, 'sitemap.xml'), 'utf8');
  const entries = [...xml.matchAll(/<url><loc>([^<]+)<\/loc><lastmod>([^<]*)<\/lastmod><\/url>/g)];
  const locs = entries.map((m) => m[1]);
  for (const p of new Set([...pagePaths, ...HOME_PAGES.keys()])) {
    if (!locs.includes(SITE + p)) bad('/sitemap.xml', `does not list ${p}`);
  }
  for (const l of locs) {
    if (!l.startsWith(SITE + '/') || !pagePaths.includes(l.slice(SITE.length))) bad('/sitemap.xml', `lists ${l}, which is not a built page`);
  }
  for (const m of entries) if (!/^\d{4}-\d{2}-\d{2}$/.test(m[2])) bad('/sitemap.xml', `bad lastmod for ${m[1]}`);
  if ((xml.match(/<url>/g) || []).length !== entries.length) bad('/sitemap.xml', 'an entry has no lastmod');
}

// 4. robots.txt
if (fileSet.has('/robots.txt')) {
  const robots = readFileSync(join(DIST, 'robots.txt'), 'utf8');
  for (const bot of ['*', 'GPTBot', 'OAI-SearchBot', 'ChatGPT-User', 'ClaudeBot', 'Claude-User', 'Claude-SearchBot', 'anthropic-ai',
    'PerplexityBot', 'Perplexity-User', 'Google-Extended', 'Applebot', 'Applebot-Extended', 'Bingbot', 'CCBot', 'meta-externalagent',
    'Amazonbot', 'DuckAssistBot']) {
    if (!robots.includes(`User-agent: ${bot}\n`)) bad('/robots.txt', `no group for ${bot}`);
  }
  if (!robots.includes(`Sitemap: ${SITE}/sitemap.xml`)) bad('/robots.txt', 'no Sitemap line');
  const disallows = [...robots.matchAll(/^Disallow: (.*)$/gm)].map((m) => m[1]);
  for (const d of disallows) if (!['/api/', '/j/'].includes(d)) bad('/robots.txt', `unexpected Disallow: ${d}`);
  if (!robots.includes('Allow: /\n')) bad('/robots.txt', 'no Allow: /');
}

// 5. llms.txt shape and links; IndexNow key; manifest; hashed assets.
if (fileSet.has('/llms.txt')) {
  const llms = readFileSync(join(DIST, 'llms.txt'), 'utf8');
  if (!/^# .+\n\n> .+/.test(llms)) bad('/llms.txt', 'must start with an H1 and a blockquote summary');
  for (const m of llms.matchAll(/\]\((https?:\/\/[^)]+)\)/g)) {
    if (m[1].startsWith(SITE) && !resolves(m[1].slice(SITE.length))) bad('/llms.txt', `broken link ${m[1]}`);
  }
  for (const p of pagePaths) {
    if (!SLOPES_PAGES.includes(p) && !llms.includes(`(${SITE}${p})`)) bad('/llms.txt', `does not link ${p}`);
  }
}
// Every text file that is not a page, except the sitemap (which must list the
// Slopes guides by their addresses).
for (const f of files.filter((x) => /\.(txt|css|webmanifest|svg|json)$/.test(x))) {
  const m = readFileSync(join(DIST, f), 'utf8').match(/.{0,50}slopes.{0,30}/i);
  if (m) bad(f, `mentions "Slopes": …${m[0]}…`);
}
for (const f of ['/llms.txt', '/llms-full.txt', '/site.webmanifest'].filter((x) => fileSet.has(x))) {
  const claim = ratingClaim(readFileSync(join(DIST, f.slice(1)), 'utf8'));
  if (claim) bad(f, `says "${claim}": no rankings, ratings, stars or awards`);
}
if (fileSet.has('/guides/index.html')) {
  const guides = readFileSync(join(DIST, 'guides/index.html'), 'utf8');
  for (const p of pagePaths) if (!HOME_PAGES.has(p) && p !== '/guides/' && !guides.includes(`href="${p}"`)) bad('/guides/', `does not list ${p}`);
}
for (const f of ['/llms.txt', '/llms-full.txt']) {
  if (!fileSet.has(f)) continue;
  const llms = readFileSync(join(DIST, f), 'utf8');
  if (/undefined|\[object Object\]|<[a-z]+[ >]/.test(llms)) bad(f, 'template leak or HTML in the text');
  for (const store of Object.values(config.stores)) {
    if (llms.includes(`](${store.url})`) !== (store.state === 'live')) bad(f, `store link does not match availability for ${store.url}`);
  }
}
const keyPath = join(DIST, `${config.indexNowKey}.txt`);
if (existsSync(keyPath) && readFileSync(keyPath, 'utf8') !== config.indexNowKey) bad('IndexNow key file', 'content is not exactly the key');
if (fileSet.has('/site.webmanifest')) {
  try {
    const m = JSON.parse(readFileSync(join(DIST, 'site.webmanifest'), 'utf8'));
    for (const i of m.icons || []) if (!resolves(i.src)) bad('/site.webmanifest', `icon ${i.src} missing`);
  } catch (e) { bad('/site.webmanifest', `does not parse: ${e.message}`); }
}
for (const f of files.filter((x) => x.startsWith('/assets/'))) {
  if (!/\.[0-9a-f]{10}\.[a-z0-9]+$/.test(f)) bad(f, 'asset file name has no content hash');
}
const total = files.reduce((n, f) => n + statSync(join(DIST, f)).size, 0);
if (total > 4 * 1024 * 1024) bad('dist', `is ${(total / 1048576).toFixed(1)} MB (over 4 MB)`);

if (problems.length) {
  console.error(`site check: ${problems.length} problem(s)`);
  for (const p of problems) console.error('  ' + p);
  process.exit(1);
}
console.log(`site check: OK. ${pagePaths.length} pages + 404, ${files.length} files, ${(total / 1024).toFixed(0)} KB.`);
