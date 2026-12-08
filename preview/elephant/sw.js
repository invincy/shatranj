const CACHE='academy-preview-elephant-cf4fa3b1188520';
const ASSETS=["app-icon-180.png", "app-icon-192.png", "app-icon-512.png", "audio-credits.txt", "computer.js", "graphics-recovery.js", "icon.svg", "index.apple-touch-icon.png", "index.audio.position.worklet.js", "index.audio.worklet.js", "index.html", "index.icon.png", "index.png", "index.wasm.gz", "install.css", "install.js", "manifest.webmanifest", "online.css", "online.js", "startup-recovery.js", "stockfish/COPYING.txt", "stockfish/checksums.txt", "stockfish/credits.html", "stockfish/stockfish-19-lite-single.js", "stockfish/stockfish-19-lite-single.wasm", "court-8ac0faf3f182.0.bin", "court-8ac0faf3f182.1.bin", "court-8ac0faf3f182.2.bin", "court-8ac0faf3f182.3.bin", "court-8ac0faf3f182.4.bin", "court-8ac0faf3f182.5.bin", "court-8ac0faf3f182.6.bin", "court-8ac0faf3f182.7.bin", "court-8ac0faf3f182.8.bin", "court-8ac0faf3f182.9.bin", "court-8ac0faf3f182.10.bin", "court-8ac0faf3f182.11.bin", "court-8ac0faf3f182.12.bin", "court-8ac0faf3f182.13.bin", "court-8ac0faf3f182.14.bin", "court-8ac0faf3f182.15.bin", "court-8ac0faf3f182.16.bin", "court-8ac0faf3f182.17.bin", "court-8ac0faf3f182.18.bin", "court-8ac0faf3f182.19.bin", "court-8ac0faf3f182.20.bin", "court-8ac0faf3f182.21.bin", "court-8ac0faf3f182.22.bin", "court-8ac0faf3f182.23.bin", "court-8ac0faf3f182.24.bin", "court-8ac0faf3f182.25.bin", "court-8ac0faf3f182-1572864.js", "academy.html"];
self.addEventListener('install', event => {
  event.waitUntil(caches.open(CACHE).then(cache => cache.addAll(ASSETS.map(name => new Request(new URL(name,self.registration.scope),{cache:'reload'})))));
});
self.addEventListener('activate', event => {
  event.waitUntil(caches.keys().then(keys => Promise.all(keys.filter(key => key.startsWith('academy-preview-elephant-') && key !== CACHE).map(key => caches.delete(key)))).then(()=>self.clients.claim()));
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
