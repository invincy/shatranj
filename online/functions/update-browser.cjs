// Exercise the shipped install controls and worker with two tiny local releases.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const http = require('node:http');
const path = require('node:path');
const { chromium } = require('playwright');

const source = name => fs.readFileSync(path.join(__dirname, '../../webapp', name), 'utf8');
const output = path.join(__dirname, '../test-results');
const assets = ['index.html', 'install.css', 'install.js'];
let release = 1;

const server = http.createServer((req, res) => {
  const name = req.url.slice('/shatranj/'.length) || 'index.html';
  if (!req.url.startsWith('/shatranj/') || !(assets.includes(name) || name === 'sw.js')) {
    res.writeHead(404).end();
    return;
  }
  res.setHeader('Cache-Control', 'no-store');
  if (name === 'index.html') {
    res.setHeader('Content-Type', 'text/html; charset=utf-8');
    res.end(`<!doctype html><meta name="viewport" content="width=device-width,initial-scale=1">
      <link rel="stylesheet" href="install.css"><script defer src="install.js"></script>
      <style>body{margin:0;background:#102628;color:wheat;font:14px system-ui}
        aside#gear{position:fixed;right:12px;top:10px;width:48px;height:48px;outline:1px dashed wheat}
        p{margin:64px 0 0;padding:8px;border-top:1px dashed wheat}</style>
      <body data-release="${release}"><aside id="gear">Gear</aside><p>Update test · release ${release}</p>`);
    return;
  }
  res.setHeader('Content-Type', name.endsWith('.css') ? 'text/css' : 'text/javascript');
  res.end(name === 'sw.js'
    ? `const CACHE='shatranj-test-${release}';const ASSETS=${JSON.stringify(assets)};\n${source('sw-template.js')}`
    : source(name));
});

async function run() {
  fs.mkdirSync(output, { recursive: true });
  const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_EXECUTABLE || undefined });
  try {
    await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
    const page = await browser.newPage({ viewport: { width: 320, height: 640 }, hasTouch: true });
    const update = page.getByRole('button', { name: 'Update Shatranj' });
    let loads = 0;
    page.on('load', () => loads++);
    await page.goto(`http://127.0.0.1:${server.address().port}/shatranj/`);
    await page.waitForFunction(() => !!navigator.serviceWorker.controller);
    assert(await update.isHidden(), 'first install must not look like an update');

    // Resume a match after the foreground-check throttle has elapsed.
    await page.evaluate(() => document.body.classList.add('on-battlefield'));
    release = 2;
    await page.clock.setFixedTime(new Date(Date.now() + 60_000));
    await page.evaluate(() => window.dispatchEvent(new Event('focus')));
    await page.waitForFunction(async () =>
      (await navigator.serviceWorker.getRegistration()).waiting?.state === 'installed');
    assert(await update.isHidden(), 'an update must not cover the match');
    await page.evaluate(() => document.body.classList.remove('on-battlefield'));
    await update.waitFor();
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
    assert(await update.isHidden(), 'no repeat offer after activation');
    console.log('PASS browser update: resume, match protection, 320/568 layouts, cancel and reload once');
  } finally {
    await browser.close();
    server.close();
  }
}

run().catch(error => { console.error(error); process.exitCode = 1; });
