#!/usr/bin/env node
// Tells IndexNow (Bing, Yandex, Seznam, Naver and others) which pages changed.
// Run by hand after a deploy that changed content:
//
//   node site/build.mjs && node site/indexnow.mjs            # submit every URL in dist/sitemap.xml
//   node site/indexnow.mjs --dry-run                         # print the request, send nothing
//
// The key file (public/<key>.txt) must already be live on the site.

import { existsSync, readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = dirname(fileURLToPath(import.meta.url));
const config = JSON.parse(readFileSync(join(ROOT, 'src/config.json'), 'utf8'));
const host = new URL(config.siteUrl).host;
const key = config.indexNowKey;
const dryRun = process.argv.includes('--dry-run');

if (!/^[0-9a-f]{32}$/.test(key)) throw new Error('config.json: indexNowKey must be 32 hex characters');
const keyFile = join(ROOT, 'public', `${key}.txt`);
if (!existsSync(keyFile) || readFileSync(keyFile, 'utf8').trim() !== key) {
  throw new Error(`site/public/${key}.txt is missing or does not contain the key`);
}
const sitemapFile = join(ROOT, 'dist/sitemap.xml');
if (!existsSync(sitemapFile)) throw new Error('site/dist/sitemap.xml not found: run node site/build.mjs first');

const urlList = [...readFileSync(sitemapFile, 'utf8').matchAll(/<loc>([^<]+)<\/loc>/g)].map((m) => m[1]);
if (!urlList.length) throw new Error('no URLs in the sitemap');

const body = { host, key, keyLocation: `${config.siteUrl}/${key}.txt`, urlList };
console.log(JSON.stringify(body, null, 2));
if (dryRun) {
  console.log('Dry run: nothing sent.');
  process.exit(0);
}

const live = await fetch(body.keyLocation);
if (!live.ok || (await live.text()).trim() !== key) {
  throw new Error(`${body.keyLocation} is not live yet (HTTP ${live.status}); deploy the site first`);
}
const res = await fetch('https://api.indexnow.org/indexnow', {
  method: 'POST',
  headers: { 'content-type': 'application/json; charset=utf-8' },
  body: JSON.stringify(body),
});
console.log(`IndexNow answered HTTP ${res.status} ${res.statusText}`);
if (res.status !== 200 && res.status !== 202) {
  console.error(await res.text());
  process.exit(1);
}
