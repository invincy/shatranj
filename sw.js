const CACHE='shatranj-31fb462e0108a4';
const ASSETS=["app-icon-180.png", "app-icon-192.png", "app-icon-512.png", "audio-credits.txt", "computer.js", "friends-auth.js", "friends.js", "graphics-recovery.js", "icon.svg", "index.apple-touch-icon.png", "index.audio.position.worklet.js", "index.audio.worklet.js", "index.html", "index.icon.png", "index.png", "index.wasm.gz", "install.css", "install.js", "manifest.webmanifest", "online.css", "online.js", "startup-recovery.js", "stockfish/COPYING.txt", "stockfish/checksums.txt", "stockfish/credits.html", "stockfish/stockfish-19-lite-single.js", "stockfish/stockfish-19-lite-single.wasm", "court-c23f65914682.0.bin", "court-c23f65914682.1.bin", "court-c23f65914682.2.bin", "court-c23f65914682.3.bin", "court-c23f65914682.4.bin", "court-c23f65914682.5.bin", "court-c23f65914682.6.bin", "court-c23f65914682.7.bin", "court-c23f65914682.8.bin", "court-c23f65914682.9.bin", "court-c23f65914682.10.bin", "court-c23f65914682.11.bin", "court-c23f65914682.12.bin", "court-c23f65914682.13.bin", "court-c23f65914682.14.bin", "court-c23f65914682.15.bin", "court-c23f65914682.16.bin", "court-c23f65914682.17.bin", "court-c23f65914682.18.bin", "court-c23f65914682.19.bin", "court-c23f65914682.20.bin", "court-c23f65914682.21.bin", "court-c23f65914682.22.bin", "court-c23f65914682.23.bin", "court-c23f65914682.24.bin", "court-c23f65914682.25.bin", "court-c23f65914682.26.bin", "court-c23f65914682.27.bin", "court-c23f65914682.28.bin", "court-c23f65914682.29.bin", "court-c23f65914682-1572864.js"];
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
