'use strict';
const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { startApp } = require('./helpers.js');

const HTML = 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8';

test('unknown website pages show the branded 404 page to browsers', async () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'ski-404-'));
  const file = path.join(dir, '404.html');
  fs.writeFileSync(file, '<!doctype html><title>Page not found | Fall Line: Ski Tracker</title>');
  process.env.SITE_404_FILE = file;
  const app = await startApp();
  try {
    const r = await fetch(app.base + '/no-such-page', { headers: { accept: HTML } });
    assert.equal(r.status, 404);
    assert.match(r.headers.get('content-type'), /text\/html/);
    assert.match(await r.text(), /Page not found \| Fall Line/);
  } finally {
    await app.app.stop();
    delete process.env.SITE_404_FILE;
  }
});

test('unknown website pages fall back to a small HTML page if the site file is missing', async () => {
  process.env.SITE_404_FILE = '/nonexistent/404.html';
  const app = await startApp();
  try {
    const r = await fetch(app.base + '/no-such-page', { headers: { accept: HTML } });
    assert.equal(r.status, 404);
    assert.match(r.headers.get('content-type'), /text\/html/);
    assert.match(await r.text(), /Page not found/);
  } finally {
    await app.app.stop();
    delete process.env.SITE_404_FILE;
  }
});

test('API clients and non-browser requests still get the JSON 404', async () => {
  const app = await startApp();
  try {
    for (const [p, accept] of [['/no-such-page', 'application/json'], ['/no-such-page', '*/*'], ['/api/no-such', HTML]] ) {
      const r = await fetch(app.base + p, { headers: { accept } });
      assert.equal(r.status, 404);
      assert.match(r.headers.get('content-type'), /application\/json/);
      assert.deepEqual(await r.json(), { error: 'not_found', message: 'no such endpoint' });
    }
    const h = await fetch(app.base + '/health');
    assert.equal(h.status, 200);
  } finally {
    await app.app.stop();
  }
});
