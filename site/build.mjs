#!/usr/bin/env node
// Builds the Fall Line website into site/dist/. Node 20+, built-ins only.
//
//   node site/build.mjs
//
// Sources: src/config.json (store states, URLs), src/pages/*.mjs (content),
// src/style.css, assets/ (hashed into dist/assets/), public/ (copied as is).

import { createHash } from 'node:crypto';
import { cpSync, mkdirSync, readFileSync, readdirSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { dirname, extname, join, relative } from 'node:path';
import { fileURLToPath } from 'node:url';

import { makeCtx, renderPage } from './src/layout.mjs';
import { pages } from './src/pages/index.mjs';
import { llmsTxt, llmsFullTxt } from './src/llms.mjs';

const ROOT = dirname(fileURLToPath(import.meta.url));
const DIST = join(ROOT, 'dist');
const config = JSON.parse(readFileSync(join(ROOT, 'src/config.json'), 'utf8'));

// Paths on the same host that belong to the friend server or to other static
// directories. The site must never write anything there.
const RESERVED = ['api', 'health', 'j', 'strava', 'privacy', 'ios', 'tiles'];

for (const [store, states] of [['ios', ['coming-soon', 'live']], ['android', ['testing', 'live']]]) {
  const state = config.stores[store].state;
  if (!states.includes(state)) throw new Error(`config.json: stores.${store}.state must be one of ${states.join(' | ')}, not "${state}"`);
}

rmSync(DIST, { recursive: true, force: true });
mkdirSync(join(DIST, 'assets'), { recursive: true });

const hashOf = (buf) => createHash('sha256').update(buf).digest('hex').slice(0, 10);

function walk(dir) {
  return readdirSync(dir).sort().flatMap((name) => {
    const p = join(dir, name);
    return statSync(p).isDirectory() ? walk(p) : [p];
  });
}

function write(path, content) {
  const top = path.split('/')[1];
  if (RESERVED.includes(top) || RESERVED.includes(top.replace(/\.[^.]+$/, ''))) {
    throw new Error(`refusing to write ${path}: /${top} is served by something else on this host`);
  }
  const file = join(DIST, path);
  mkdirSync(dirname(file), { recursive: true });
  writeFileSync(file, content);
}

// Assets: assets/img/x.webp -> /assets/x.<hash>.webp
const assetMap = new Map();
for (const file of walk(join(ROOT, 'assets'))) {
  const buf = readFileSync(file);
  const ext = extname(file);
  const base = file.slice(0, -ext.length).split('/').pop();
  const url = `/assets/${base}.${hashOf(buf)}${ext}`;
  assetMap.set(relative(join(ROOT, 'assets'), file).split('\\').join('/'), url);
  write(url, buf);
}
const asset = (name) => {
  const url = assetMap.get(name);
  if (!url) throw new Error(`unknown asset: ${name}`);
  return url;
};

// Stylesheet: comments and spare whitespace removed, then hashed.
const css = readFileSync(join(ROOT, 'src/style.css'), 'utf8')
  .replace(/\/\*[\s\S]*?\*\//g, '')
  .replace(/\s*\n\s*/g, '')
  .replace(/\s*([{};,>])\s*/g, '$1')
  .replace(/:\s+/g, ': ')
  .replace(/;}/g, '}');
const cssHref = `/assets/style.${hashOf(css)}.css`;
write(cssHref, css);

// Files with fixed names (favicons, share picture, IndexNow key).
for (const file of walk(join(ROOT, 'public'))) {
  const rel = '/' + relative(join(ROOT, 'public'), file).split('\\').join('/');
  write(rel, readFileSync(file));
}

// Pages.
const ctx = makeCtx(config, asset);
const seen = new Set();
for (const page of pages) {
  if (seen.has(page.path)) throw new Error(`two pages at ${page.path}`);
  seen.add(page.path);
  const out = page.path.endsWith('/') ? `${page.path}index.html` : page.path;
  const pageCtx = page.locale ? makeCtx(config, asset, page.locale) : ctx;
  write(out, renderPage(page, pageCtx, cssHref));
}
const indexed = pages.filter((p) => p.path !== '/404.html');

// sitemap.xml
const lastmod = (page) => page.updated > config.updated ? page.updated : config.updated;
write('/sitemap.xml', `<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
${indexed.map((p) => `  <url><loc>${config.siteUrl}${p.path}</loc><lastmod>${lastmod(p)}</lastmod></url>`).join('\n')}
</urlset>
`);

// robots.txt
const BOTS = ['GPTBot', 'OAI-SearchBot', 'ChatGPT-User', 'ClaudeBot', 'Claude-User', 'Claude-SearchBot', 'anthropic-ai',
  'PerplexityBot', 'Perplexity-User', 'Google-Extended', 'Applebot', 'Applebot-Extended', 'Bingbot', 'CCBot',
  'meta-externalagent', 'Amazonbot', 'DuckAssistBot'];
const rules = 'Allow: /\nDisallow: /api/\nDisallow: /j/\n';
write('/robots.txt', `# Fall Line: Ski Tracker. Everyone is welcome, including AI crawlers and assistants.
# A summary for language models is at ${config.siteUrl}/llms.txt

User-agent: *
${rules}
${BOTS.map((b) => `User-agent: ${b}`).join('\n')}
${rules}
Sitemap: ${config.siteUrl}/sitemap.xml
`);

// site.webmanifest
write('/site.webmanifest', JSON.stringify({
  name: config.name,
  short_name: config.shortName,
  description: 'The best ski tracker for Android and iPhone. And it\'s free.',
  start_url: '/',
  display: 'browser',
  background_color: '#082c4c',
  theme_color: '#082c4c',
  icons: [
    { src: '/icon-192.png', sizes: '192x192', type: 'image/png' },
    { src: '/icon-512.png', sizes: '512x512', type: 'image/png' },
  ],
}, null, 2) + '\n');

// llms.txt and llms-full.txt
write('/llms.txt', llmsTxt(ctx, indexed));
write('/llms-full.txt', llmsFullTxt(ctx, indexed));

const files = walk(DIST);
const bytes = files.reduce((n, f) => n + statSync(f).size, 0);
console.log(`Built ${pages.length} pages, ${files.length} files, ${(bytes / 1024).toFixed(0)} KB in ${relative(process.cwd(), DIST) || 'dist'}`);
console.log(`Stores: android=${config.stores.android.state}, ios=${config.stores.ios.state}`);
