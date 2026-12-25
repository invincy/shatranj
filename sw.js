const CACHE='shatranj-8980be44d12bec';
const ASSETS=["app-icon-180.png", "app-icon-192.png", "app-icon-512.png", "audio-credits.txt", "computer.js", "friends-auth.js", "friends.js", "graphics-recovery.js", "icon.svg", "index.apple-touch-icon.png", "index.audio.position.worklet.js", "index.audio.worklet.js", "index.html", "index.icon.png", "index.png", "index.wasm.gz", "install.css", "install.js", "manifest.webmanifest", "online.css", "online.js", "startup-recovery.js", "stockfish/COPYING.txt", "stockfish/checksums.txt", "stockfish/credits.html", "stockfish/stockfish-19-lite-single.js", "stockfish/stockfish-19-lite-single.wasm", "court-cee9f245951a.0.bin", "court-cee9f245951a.1.bin", "court-cee9f245951a.2.bin", "court-cee9f245951a.3.bin", "court-cee9f245951a.4.bin", "court-cee9f245951a.5.bin", "court-cee9f245951a.6.bin", "court-cee9f245951a.7.bin", "court-cee9f245951a.8.bin", "court-cee9f245951a.9.bin", "court-cee9f245951a.10.bin", "court-cee9f245951a.11.bin", "court-cee9f245951a.12.bin", "court-cee9f245951a.13.bin", "court-cee9f245951a.14.bin", "court-cee9f245951a.15.bin", "court-cee9f245951a.16.bin", "court-cee9f245951a.17.bin", "court-cee9f245951a.18.bin", "court-cee9f245951a.19.bin", "court-cee9f245951a.20.bin", "court-cee9f245951a.21.bin", "court-cee9f245951a.22.bin", "court-cee9f245951a.23.bin", "court-cee9f245951a.24.bin", "court-cee9f245951a.25.bin", "court-cee9f245951a.26.bin", "court-cee9f245951a.27.bin", "court-cee9f245951a.28.bin", "court-cee9f245951a.29.bin", "court-cee9f245951a-1572864.js"];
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
