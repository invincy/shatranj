// Run with node --test webapp/test-install.cjs. No network or browser required.
const assert = require('node:assert/strict');
const test = require('node:test');
const fs = require('node:fs');
const vm = require('node:vm');

const script = fs.readFileSync(__dirname + '/install.js', 'utf8');
const tick = () => new Promise(resolve => setImmediate(resolve));
const fire = (target, type) => target.dispatchEvent(new Event(type));
class Node extends EventTarget {
  setAttribute(key, value) { this[key] = value; }
  querySelector(selector) {
    assert.ok(this.innerHTML.includes('id="' + selector.slice(1) + '"'));
    return this[selector] ??= new Node();
  }
}

async function start({waiting, installing, controlled = true, standalone = false,
                      ios = false, loading = false, supported = true, offline = false} = {}) {
  const sw = new EventTarget(), reg = new EventTarget();
  const state = {sw, reg, checks: 0, reloads: 0, prompts: 0, accept: false};
  sw.controller = controlled ? new EventTarget() : null;
  reg.scope = 'https://test.example/shatranj/';
  sw.getRegistration = async () => reg;
  sw.register = async (url, opts) => {
    assert.equal(url, './sw.js');
    assert.equal(opts.updateViaCache, 'none');
    return reg;
  };
  reg.waiting = waiting;
  reg.installing = installing;
  reg.update = async () => { state.checks++; };
  const window = new EventTarget(), document = new Node();
  const navigator = {onLine: !offline, serviceWorker: supported ? sw : undefined, userAgent: ios ? 'iPhone' : ''};
  window.confirm = () => { state.prompts++; return state.accept; };
  document.createElement = () => new Node();
  document.getElementById = id => id === 'status' && loading;
  document.body = {classList: {contains: () => state.inGame}, append(card, status) {
    Object.assign(state, {card, status, checkButton: card['#check-updates'], label: card['#update-label'], update: card['#update-now'], install: card['#install-now']});
  }};
  const timers = new Map();
  const context = {
    navigator, document, window, matchMedia: () => ({matches: standalone}),
    localStorage: {getItem() {}, setItem() {}},
    URL, location: {href: reg.scope, reload: () => state.reloads++},
    MutationObserver: class {
      constructor(callback) { this.callback = callback; }
      observe(target, options) {
        if (options.attributes) state.menuChanged = this.callback;
        else state.loaded = () => { loading = false; this.callback(); };
      }
      disconnect() {}
    },
    setTimeout(fn, ms) { timers.set(ms, fn); return ms; },
    clearTimeout(ms) { timers.delete(ms); },
    setInterval(fn) { state.poll = fn; },
    Date: {now: () => state.clock}
  };
  Object.assign(state, {window, document, navigator, timers, clock: 50000});
  vm.runInNewContext(script, context);
  await tick();
  state.api = window.shatranjUpdates;
  return state;
}

test('installed app offers a waiting update only after loading, then restarts once after acceptance', async () => {
  const waiting = new EventTarget();
  let sent = 0;
  waiting.postMessage = msg => { assert.equal(msg.type, 'ACTIVATE_UPDATE'); sent++; };
  const s = await start({waiting, standalone: true, loading: true});
  assert.equal(s.card.hidden, true);
  s.loaded();
  assert.equal(s.card.hidden, false);
  assert.equal(s.update.hidden, false);
  assert.equal(s.install.hidden, true);
  fire(s.update, 'click');
  assert.equal(sent, 0);
  assert.equal(s.update.disabled, false);
  s.accept = true;
  fire(s.update, 'click');
  fire(s.update, 'click');
  assert.equal(sent, 1);
  assert.equal(s.reloads, 0);
  s.sw.controller = waiting;
  fire(s.sw, 'controllerchange');
  fire(s.sw, 'controllerchange');
  assert.equal(s.reloads, 1);
});

test('mid-install upgrade beats iOS help and becomes available even after startup failure', async () => {
  const worker = new EventTarget();
  const s = await start({installing: worker, ios: true, loading: true});
  fire(s.window, 'shatranj-startup-failed');
  assert.equal(s.card.hidden, false);
  assert.equal(s.update.hidden, false);
  assert.equal(s.label.textContent, 'Update…');
  s.reg.installing = null;
  s.reg.waiting = worker;
  fire(worker, 'statechange');
  assert.equal(s.api.available, true);
  assert.equal(s.card.hidden, false);
  assert.equal(s.install.hidden, true);
  fire(s.window, 'appinstalled');
  assert.equal(s.card.hidden, false);
});

test('iOS installation instructions do not suppress a later update', async () => {
  const s = await start({ios: true});
  assert.equal(s.install.hidden, false);
  fire(s.install, 'click');
  assert.match(s.status.textContent, /Safari/);
  s.reg.installing = new EventTarget();
  fire(s.reg, 'updatefound');
  s.reg.waiting = s.reg.installing;
  s.reg.installing = null;
  fire(s.reg.waiting, 'statechange');
  assert.equal(s.install.hidden, true);
  assert.equal(s.update.hidden, false);
});

test('first install and first claim stay quiet, a subsequent tab upgrade offers a voluntary restart', async () => {
  const s = await start({controlled: false, installing: new EventTarget()});
  s.reg.waiting = s.reg.installing;
  s.reg.installing = null;
  fire(s.reg.waiting, 'statechange');
  assert.equal(s.api.available, false);
  s.sw.controller = s.reg.waiting;
  s.reg.waiting = null;
  fire(s.sw, 'controllerchange');
  assert.equal(s.update.hidden, true);
  assert.equal(s.checkButton.hidden, false);
  s.sw.controller = new EventTarget();
  fire(s.sw, 'controllerchange');
  assert.equal(s.api.available, true);
  assert.equal(s.prompts, 0);
  assert.equal(s.reloads, 0);
  s.accept = true;
  s.api.check();
  assert.equal(s.reloads, 1);
});

test('resume and periodic checks skip hidden windows, debounce focus, and discover updates', async () => {
  const s = await start({standalone: true});
  assert.equal(s.checks, 1);
  s.clock += 60000;
  s.document.hidden = true;
  s.poll();
  assert.equal(s.checks, 1);
  s.document.hidden = false;
  fire(s.document, 'visibilitychange');
  fire(s.window, 'focus');
  await tick();
  assert.equal(s.checks, 2);
  s.reg.update = async () => { s.reg.waiting = new EventTarget(); };
  s.clock += 900000;
  s.poll();
  await tick();
  assert.equal(s.api.available, true);
  assert.equal(s.prompts, 0);
});

test('activation failures and timeouts re-enable the control without reloading', async () => {
  const waiting = new EventTarget();
  waiting.postMessage = () => { throw Error('worker gone'); };
  const s = await start({waiting});
  s.accept = true;
  s.api.check();
  assert.equal(s.update.disabled, false);
  assert.match(s.status.textContent, /try again/);
  waiting.postMessage = () => {};
  s.api.check();
  assert.equal(s.update.disabled, true);
  s.timers.get(20000)();
  assert.equal(s.update.disabled, false);
  assert.equal(s.reloads, 0);
});

test('a delayed Settings check does not open a restart dialog over the next screen', async () => {
  const s = await start();
  s.reg.update = async () => { s.reg.waiting = new EventTarget(); };
  s.api.check();
  await tick();
  assert.equal(s.prompts, 0);
  assert.equal(s.api.available, true);
  assert.match(s.status.textContent, /Update ready/);
  s.api.check();
  assert.equal(s.prompts, 1);
});

test('manual checks distinguish current, offline, failed, downloading and unsupported', async () => {
  const s = await start();
  s.api.check();
  assert.match(s.status.textContent, /Checking/);
  await tick();
  assert.match(s.status.textContent, /up to date/);
  s.navigator.onLine = false;
  s.api.check();
  assert.match(s.status.textContent, /internet/);
  s.navigator.onLine = true;
  s.reg.update = async () => { throw Error('server unavailable'); };
  s.api.check();
  await tick();
  assert.match(s.status.textContent, /try again/);
  s.reg.installing = new EventTarget();
  s.api.check();
  await tick();
  assert.match(s.status.textContent, /Downloading/);
  const unsupported = await start({supported: false});
  unsupported.api.check();
  assert.match(unsupported.status.textContent, /unavailable/);
});

test('install prompt stays optional, installation dismissal cannot dismiss an update', async () => {
  const s = await start();
  assert.equal(s.install.hidden, true);
  assert.equal(s.checkButton.hidden, false);
  const prompt = new Event('beforeinstallprompt', {cancelable: true});
  let count = 0;
  prompt.prompt = () => { count++; };
  prompt.userChoice = Promise.resolve({outcome: 'dismissed'});
  s.window.dispatchEvent(prompt);
  assert.equal(prompt.defaultPrevented, true);
  assert.equal(s.install.hidden, false);
  fire(s.install, 'click');
  await tick();
  assert.equal(count, 1);
  assert.equal(s.install.hidden, true);
  assert.equal(s.checkButton.hidden, false);
  s.reg.waiting = new EventTarget();
  fire(s.reg, 'updatefound');
  assert.equal(s.card.hidden, false);
  assert.equal(s.update.hidden, false);
});

test('a current installed app keeps a manual check visible and checks again on Home', async () => {
  const s = await start({standalone: true});
  assert.equal(s.card.hidden, false);
  assert.equal(s.checkButton.hidden, false);
  assert.equal(s.update.hidden, true);
  fire(s.checkButton, 'click');
  await tick();
  assert.match(s.status.textContent, /up to date/);
  assert.equal(s.checks, 2);
  s.clock += 31000;
  s.inGame = true;
  s.menuChanged();
  assert.equal(s.checks, 2);
  s.inGame = false;
  s.menuChanged();
  await tick();
  assert.equal(s.checks, 3);
});

test('slow updates stay visible from detection through failure, retry and readiness', async () => {
  const worker = new EventTarget();
  const s = await start({installing:worker, standalone:true});
  assert.equal(s.update.hidden, false);
  assert.equal(s.checkButton.hidden, true);
  assert.match(s.label.textContent, /Update/);
  fire(s.update, 'click');
  assert.match(s.status.textContent, /Downloading/);
  assert.equal(s.prompts, 0);
  worker.state = 'redundant';
  s.reg.installing = null;
  fire(worker, 'statechange');
  assert.equal(s.label.textContent, 'Retry update');
  s.reg.update = async () => { s.reg.installing = new EventTarget(); fire(s.reg, 'updatefound'); };
  fire(s.update, 'click');
  await tick();
  assert.equal(s.update.hidden, false);
  s.reg.waiting = s.reg.installing;
  s.reg.installing = null;
  fire(s.reg.waiting, 'statechange');
  assert.equal(s.label.textContent, 'Update');
  assert.equal(s.update.disabled, false);
  assert.equal(s.prompts, 0);
});

test('a ready offline update remains available after a cold restart', async () => {
  const s = await start({offline:true, waiting:new EventTarget(), standalone:true});
  assert.equal(s.update.hidden, false);
  assert.equal(s.checks, 0);
  assert.equal(s.api.available, true);
});
