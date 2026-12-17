const CACHE='shatranj-e49d65cd3d45bf-2';
const ASSETS=["app-icon-180.png", "app-icon-192.png", "app-icon-512.png", "audio-credits.txt", "computer.js", "graphics-recovery.js", "icon.svg", "index.apple-touch-icon.png", "index.audio.position.worklet.js", "index.audio.worklet.js", "index.html", "index.icon.png", "index.png", "index.wasm.gz", "install.css", "install.js", "manifest.webmanifest", "online.css", "online.js", "startup-recovery.js", "stockfish/COPYING.txt", "stockfish/checksums.txt", "stockfish/credits.html", "stockfish/stockfish-19-lite-single.js", "stockfish/stockfish-19-lite-single.wasm", "court-dbfa8d442c28.0.bin", "court-dbfa8d442c28.1.bin", "court-dbfa8d442c28.2.bin", "court-dbfa8d442c28.3.bin", "court-dbfa8d442c28.4.bin", "court-dbfa8d442c28.5.bin", "court-dbfa8d442c28.6.bin", "court-dbfa8d442c28.7.bin", "court-dbfa8d442c28.8.bin", "court-dbfa8d442c28.9.bin", "court-dbfa8d442c28.10.bin", "court-dbfa8d442c28.11.bin", "court-dbfa8d442c28.12.bin", "court-dbfa8d442c28.13.bin", "court-dbfa8d442c28.14.bin", "court-dbfa8d442c28.15.bin", "court-dbfa8d442c28.16.bin", "court-dbfa8d442c28.17.bin", "court-dbfa8d442c28.18.bin", "court-dbfa8d442c28.19.bin", "court-dbfa8d442c28.20.bin", "court-dbfa8d442c28.21.bin", "court-dbfa8d442c28.22.bin", "court-dbfa8d442c28.23.bin", "court-dbfa8d442c28.24.bin", "court-dbfa8d442c28.25.bin", "court-dbfa8d442c28.26.bin", "court-dbfa8d442c28.27.bin", "court-dbfa8d442c28.28.bin", "court-dbfa8d442c28.29.bin", "court-dbfa8d442c28-1572864.js"];
self.addEventListener('install', event => {
  event.waitUntil(caches.open(CACHE).then(cache => cache.addAll(ASSETS.map(name => new Request(new URL(name,self.registration.scope),{cache:'reload'})))));
});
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
