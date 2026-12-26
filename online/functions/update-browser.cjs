// Exercise the shipped install controls and worker with two tiny local releases.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const http = require('node:http');
const path = require('node:path');
const { chromium } = require('playwright');

const source = name => fs.readFileSync(path.join(__dirname, '../../webapp', name), 'utf8');
const output = path.join(__dirname, '../test-results');
const pack = 'court-abc123def456.0.bin';
let packDownloads = 0;
const assets = ['index.html', 'install.css', 'install.js', pack];
let release = 1;
let legacy = false, download;

const server = http.createServer((req, res) => {
  const { pathname } = new URL(req.url, 'http://localhost');
  const name = pathname.slice('/shatranj/'.length) || 'index.html';
  if (!pathname.startsWith('/shatranj/') || ![...assets, 'sw.js', 'update.html'].includes(name)) {
    res.writeHead(404).end();
    return;
  }
  res.setHeader('Cache-Control', 'no-store');
  if (name === pack) {
    packDownloads++;
    res.setHeader('Content-Type', 'application/octet-stream');
    return res.end('pack fixture');
  }
  if (name === 'update.html') {
    res.setHeader('Content-Type', 'text/html; charset=utf-8');
    return res.end(source(name));
  }
  if (name === 'index.html') {
    res.setHeader('Content-Type', 'text/html; charset=utf-8');
    if (legacy && release === 1) {
      return res.end('<!doctype html><body data-release="1">Royal Academy · 10 / 16</body>');
    }
    res.end(`<!doctype html><meta name="viewport" content="width=device-width,initial-scale=1">
      <link rel="stylesheet" href="install.css"><script defer src="install.js"></script>
      <style>body{margin:0;background:#102628;color:wheat;font:14px system-ui}
        aside#gear{position:fixed;right:12px;top:10px;width:48px;height:48px;outline:1px dashed wheat}
        p{margin:64px 0 0;padding:8px;border-top:1px dashed wheat}</style>
      <body data-release="${release}"><aside id="gear">Gear</aside><p>Update test · release ${release}</p>`);
    return;
  }
  res.setHeader('Content-Type', name.endsWith('.css') ? 'text/css' : 'text/javascript');
  if (name === 'install.css' && download) {
    download.promise.then(code => res.writeHead(code).end(code === 200 ? source(name) : 'unavailable'));
    return;
  }
  res.end(name === 'sw.js'
    ? `const CACHE='shatranj-test-${release}';const ASSETS=${JSON.stringify(assets)};\n${source('sw-template.js')}`
    : source(name));
});

async function recoverLegacyGame(browser, home) {
  legacy = true;
  release = 1;
  const context = await browser.newContext({ viewport: { width: 320, height: 640 }, hasTouch: true });
  try {
    const old = await context.newPage();
    await old.goto(home);
    await old.evaluate(async () => {
      localStorage.setItem('progress-sentinel', '10 lessons');
      await navigator.serviceWorker.register('./sw.js', { scope: './' });
    });
    await old.waitForFunction(() => !!navigator.serviceWorker.controller);
    download = Promise.withResolvers();
    release = 2;
    await old.goto(home + '?v=2');
    assert.match(await old.locator('body').innerText(), /10 \/ 16/, 'query still hits the old cache');

    // Keep a controlled tab open. The waiting worker needs explicit activation.
    const page = await context.newPage();
    await page.goto(home + 'update.html');
    await page.screenshot({ path:path.join(output, 'update-recovery.png') });
    const apply = page.locator('#apply');
    const downloading = page.getByRole('status').filter({ hasText: /while the game downloads/i });
    await apply.tap();
    await downloading.waitFor();
    assert(await apply.isDisabled(), 'prevent duplicate updates during download');
    download.resolve(503);
    await page.getByRole('button', { name: 'Try again' }).waitFor();
    assert.equal(page.url(), home + 'update.html', 'failed download must not open the old game');

    download = Promise.withResolvers();
    await apply.tap();
    await downloading.waitFor();
    assert.equal(page.url(), home + 'update.html', 'wait for the new cache before opening the game');
    download.resolve(200);
    await page.locator('body[data-release="2"]').waitFor();
    assert.equal(new URL(page.url()).pathname, '/shatranj/');
    assert.equal(await page.evaluate(() => localStorage.getItem('progress-sentinel')), '10 lessons');
    assert.match(await old.locator('body').innerText(), /10 \/ 16/, 'other tab remains uninterrupted');
    console.log('PASS recovery: cached 16-lesson game, failed download, retry, activation and saved data');
  } finally {
    download?.resolve(503);
    await context.close();
  }
}

async function run() {
  fs.mkdirSync(output, { recursive: true });
  const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_EXECUTABLE || undefined });
  try {
    await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
    const page = await browser.newPage({ viewport: { width: 320, height: 640 }, hasTouch: true });
    const update = page.getByRole('button', { name: 'Update Shatranj' });
    let loads = 0;
    page.on('load', () => loads++);
    const home = `http://127.0.0.1:${server.address().port}/shatranj/`;
    await page.goto(home);
    await page.waitForFunction(() => !!navigator.serviceWorker.controller);
    assert(await update.isHidden(), 'first install must not look like an update');
    await page.locator('#check-updates').waitFor();

    // Resume a match after the foreground-check throttle has elapsed.
    await page.evaluate(() => document.body.classList.add('on-battlefield'));
    download = Promise.withResolvers();
    release = 2;
    await page.clock.setFixedTime(new Date(Date.now() + 60_000));
    await page.evaluate(() => window.dispatchEvent(new Event('focus')));
    await page.locator('#update-now[aria-busy="true"]').waitFor({ state: 'attached' });
    assert(await update.isHidden(), 'an update must not cover the match');
    await page.evaluate(() => document.body.classList.remove('on-battlefield'));
    await update.waitFor();
    assert.equal(await update.getAttribute('aria-busy'), 'true', 'announce the update during download');
    download.resolve(200);
    await page.waitForFunction(async () =>
      (await navigator.serviceWorker.getRegistration()).waiting?.state === 'installed');
    await page.locator('#update-now[aria-busy="false"]').waitFor();
    download = null;
    for (const [width, height] of [[320, 640], [568, 320]]) {
      await page.setViewportSize({ width, height });
      const rect = await update.boundingBox();
      assert(rect.x >= 0 && rect.x + rect.width <= width - 70, 'keep the gear clear');
      assert(rect.y === 10 && rect.height >= 44 && rect.y + rect.height <= 64, 'keep the title clear');
      await page.screenshot({ path: path.join(output, `update-${width}.png`) });
    }

    await Promise.all([page.waitForEvent('dialog').then(d => d.dismiss()), update.tap()]);
    assert(await update.isVisible(), 'cancel must preserve the offer');
    assert.equal(loads, 1, 'no restart without consent');
    await Promise.all([page.waitForEvent('dialog').then(d => d.accept()), update.tap()]);
    await page.locator('body[data-release="2"]').waitFor();
    await page.waitForLoadState('load');
    await page.waitForFunction(async () => !(await navigator.serviceWorker.getRegistration()).waiting);
    assert.equal(loads, 2, 'only one reload');
    assert.equal(packDownloads, 1, 'do not download the unchanged court a second time');
    assert.equal(await page.evaluate(async name => (await fetch(name)).text(), pack), 'pack fixture');
    assert.equal(packDownloads, 1, 'the new cache still contains the transferred pack');
    assert(await update.isHidden(), 'no repeat offer after activation');
    console.log('PASS browser update: resume, match protection, 320/568 layouts, cancel and reload once');
    await page.close();
    await recoverLegacyGame(browser, home);
  } finally {
    download?.resolve(503);
    await browser.close();
    server.close();
  }
}

run().catch(error => { console.error(error); process.exitCode = 1; });
