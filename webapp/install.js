(() => {
  let sw;
  try { sw = navigator.serviceWorker; } catch { /* Restricted browser context. */ }
  let registration, checking, applying, toastTimer, lastCheck = 0;
  let controller = sw?.controller, newerController = false, reloaded = false;
  let ready = false, failed = !!window.shatranjStartupFailed;
  let pending = null, dismissed = false;

  const card = document.createElement('aside');
  card.id = 'install-card';
  card.hidden = true;
  card.setAttribute('aria-label', 'Shatranj app');
  card.innerHTML = `
    <button id="install-now" type="button" aria-label="Install Shatranj" title="Install Shatranj" hidden>
      <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 3v12m-5-5 5 5 5-5M4 15v5h16v-5"/></svg>
    </button>
    <button id="update-now" type="button" aria-label="Update Shatranj" hidden>
      <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M20 4v6h-6M4 20v-6h6M20 10A8.2 8.2 0 0 0 5 8m-1 6a8.2 8.2 0 0 0 15 2"/></svg>
      Update
    </button>`;
  const install = card.querySelector('#install-now'), update = card.querySelector('#update-now');
  const status = document.createElement('div');
  status.id = 'install-status';
  status.setAttribute('role', 'status');
  document.body.append(card, status);

  function notify(text) {
    clearTimeout(toastTimer);
    status.textContent = text;
    toastTimer = setTimeout(() => { status.textContent = ''; }, 5000);
  }

  const ios = /iPad|iPhone|iPod/.test(navigator.userAgent) ||
    (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);
  function installed() {
    if (matchMedia('(display-mode: standalone)').matches || navigator.standalone) return true;
    try { return localStorage.getItem('shatranj-installed') === 'yes'; }
    catch { return false; }
  }

  // A first install can briefly have a waiting worker too. Only offer upgrades.
  const available = () => newerController || !!(controller && registration?.waiting);
  function render() {
    const upgrade = available() || !!applying;
    update.hidden = !upgrade;
    update.disabled = !!applying;
    install.hidden = upgrade || dismissed || installed() || (!pending && !ios);
    card.hidden = upgrade ? !(ready || failed) : !ready || install.hidden;
  }

  window.addEventListener('shatranj-startup-failed', () => { failed = true; render(); });
  window.addEventListener('beforeinstallprompt', event => {
    event.preventDefault();
    pending = event;
    render();
  });
  window.addEventListener('appinstalled', () => {
    pending = null;
    dismissed = true;
    try { localStorage.setItem('shatranj-installed', 'yes'); } catch {}
    render();
  });
  install.addEventListener('click', async () => {
    if (!pending) {
      if (ios) notify('In Safari, tap Share, then Add to Home Screen.');
      return;
    }
    const prompt = pending;
    pending = null;
    dismissed = true;
    render();
    try { await prompt.prompt(); await prompt.userChoice; }
    catch { notify('Installation unavailable. Keep playing here.'); }
  });

  // Do not show controls over Godot's loading screen.
  const observer = new MutationObserver(checkReady);
  function checkReady() {
    if (document.getElementById('status')) return;
    ready = true;
    observer.disconnect();
    render();
  }
  observer.observe(document.body, {childList: true});
  checkReady();

  function reloadOnce() {
    if (reloaded) return;
    reloaded = true;
    clearTimeout(applying);
    location.reload();
  }
  function controllerChanged() {
    const next = sw.controller;
    if (!next || next === controller) return;
    // First-time clients.claim() is not an upgrade. Other tabs can activate a
    // new worker, but only the tab that explicitly accepted should restart.
    if (controller) newerController = true;
    controller = next;
    if (applying && newerController) reloadOnce();
    else render();
  }
  function activationFailed() {
    clearTimeout(applying);
    applying = null;
    notify('Update did not finish. Please try again.');
    render();
  }
  function applyUpdate() {
    if (applying || reloaded || !available()) return;
    if (!window.confirm('Update Shatranj now? Restarting ends your current match.')) return;
    if (newerController) return reloadOnce();
    applying = setTimeout(activationFailed, 20000);
    render();
    notify('Updating Shatranj…');
    try { registration.waiting.postMessage({type: 'ACTIVATE_UPDATE'}); }
    catch { activationFailed(); }
  }
  update.addEventListener('click', applyUpdate);

  // Registration may have started installing before this page attached its
  // listeners. Observe that worker as well as future updatefound events.
  const watched = new WeakSet();
  function watchWorker() {
    const worker = registration.installing || registration.waiting;
    if (worker && !watched.has(worker)) {
      watched.add(worker);
      worker.addEventListener('statechange', render);
    }
    render();
  }
  async function refresh() {
    if (!registration) {
      registration = await sw.register('./sw.js', {scope: './', updateViaCache: 'none'});
      registration.addEventListener('updatefound', watchWorker);
      watchWorker();
    }
    if (!available() && !registration.installing) await registration.update();
    watchWorker();
  }
  async function check(manual = false) {
    if (applying || reloaded) return;
    if (available()) return manual ? applyUpdate() : render();
    if (!sw || navigator.onLine === false) {
      if (manual) notify(sw ? 'Connect to the internet to check for updates.' : 'Updates are unavailable in this browser.');
      return;
    }
    if (!manual && (document.hidden || Date.now() - lastCheck < 30000)) return;
    if (manual) notify('Checking for updates…');
    lastCheck = Date.now();
    try {
      checking ??= refresh().finally(() => { checking = null; });
      await checking;
      if (manual) {
        // A delayed response should not open a modal after leaving Settings.
        if (available()) notify('Update ready. Tap Check for updates again to restart.');
        else if (registration.installing) notify('Downloading game files. Check again shortly.');
        else notify('Shatranj is up to date.');
      }
    } catch {
      if (manual) notify('Could not check for updates. Please try again.');
    }
  }
  window.shatranjUpdates = {
    check() { void check(true); },
    get available() { return available(); }
  };
  if (!sw) return;
  sw.addEventListener('controllerchange', controllerChanged);
  const resume = () => check();
  document.addEventListener('visibilitychange', resume);
  window.addEventListener('focus', resume);
  window.addEventListener('online', resume);
  window.addEventListener('pageshow', resume);
  setInterval(resume, 15 * 60 * 1000);
  resume();
})();
