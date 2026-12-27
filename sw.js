const CACHE='shatranj-ddb9cbd88aa5dc';
const ASSETS=["app-icon-180.png", "app-icon-192.png", "app-icon-512.png", "audio-credits.txt", "computer.js", "friends-auth.js", "friends.js", "graphics-recovery.js", "icon.svg", "index.apple-touch-icon.png", "index.audio.position.worklet.js", "index.audio.worklet.js", "index.html", "index.icon.png", "index.png", "index.wasm.gz", "install.css", "install.js", "manifest.webmanifest", "online.css", "online.js", "startup-recovery.js", "stockfish/COPYING.txt", "stockfish/checksums.txt", "stockfish/credits.html", "stockfish/stockfish-19-lite-single.js", "stockfish/stockfish-19-lite-single.wasm", "court-daab7ff9d04e.0.bin", "court-daab7ff9d04e.1.bin", "court-daab7ff9d04e.2.bin", "court-daab7ff9d04e.3.bin", "court-daab7ff9d04e.4.bin", "court-daab7ff9d04e.5.bin", "court-daab7ff9d04e.6.bin", "court-daab7ff9d04e.7.bin", "court-daab7ff9d04e.8.bin", "court-daab7ff9d04e.9.bin", "court-daab7ff9d04e.10.bin", "court-daab7ff9d04e.11.bin", "court-daab7ff9d04e.12.bin", "court-daab7ff9d04e.13.bin", "court-daab7ff9d04e.14.bin", "court-daab7ff9d04e.15.bin", "court-daab7ff9d04e.16.bin", "court-daab7ff9d04e.17.bin", "court-daab7ff9d04e.18.bin", "court-daab7ff9d04e.19.bin", "court-daab7ff9d04e.20.bin", "court-daab7ff9d04e.21.bin", "court-daab7ff9d04e.22.bin", "court-daab7ff9d04e.23.bin", "court-daab7ff9d04e.24.bin", "court-daab7ff9d04e.25.bin", "court-daab7ff9d04e.26.bin", "court-daab7ff9d04e.27.bin", "court-daab7ff9d04e.28.bin", "court-daab7ff9d04e.29.bin", "court-daab7ff9d04e-1572864.js", "font-licenses.txt"];
// Publish only after every file is present. The pack hash in each .bin URL
// lets menu-only releases reuse the previous game's chunks without downloading them again.
async function stageRelease() {
  const cache = await caches.open(CACHE);
  const pack = [], shell = [];
  for (const name of ASSETS) {
    const request = new Request(new URL(name, self.registration.scope), {cache: 'reload'});
    if (/^court-[a-f0-9]{12}\.\d+\.bin$/.test(name)) pack.push(request);
    else shell.push(request);
  }
  await cache.addAll(shell);
  // Copy or download a few at a time to limit peak memory on phones.
  for (let i = 0; i < pack.length; i += 4) {
    await Promise.all(pack.slice(i, i + 4).map(async request => {
      if (await cache.match(request)) return;
      const existing = await caches.match(request);
      if (existing) await cache.put(request, existing);
      else await cache.add(request);
    }));
  }
}
self.addEventListener('install', event => event.waitUntil(stageRelease()));
self.addEventListener('activate', event => {
  event.waitUntil(caches.keys().then(keys => Promise.all(keys.filter(key => key.startsWith('shatranj-') && key !== CACHE).map(key => caches.delete(key)))).then(()=>self.clients.claim()));
});
self.addEventListener('fetch', event => {
  const url=new URL(event.request.url),scope=new URL(self.registration.scope);
  if(event.request.method!=='GET' || url.origin!==scope.origin || !url.pathname.startsWith(scope.pathname))return;
  let name=url.pathname.slice(scope.pathname.length);
  if(name==='' || name==='index.html')name='index.html';
  if(!ASSETS.includes(name))return;
  event.respondWith(caches.open(CACHE).then(async cache => (await cache.match(new URL(name,scope).href)) || fetch(event.request)));
});

// Activate only after an explicit Update click; never interrupt a live match automatically.
self.addEventListener('message', event => {
  if(event.data && event.data.type==='ACTIVATE_UPDATE')event.waitUntil(self.skipWaiting());
});
