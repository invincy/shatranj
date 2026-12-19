const CACHE='shatranj-9ec7acb8a8d71d';
const ASSETS=["app-icon-180.png", "app-icon-192.png", "app-icon-512.png", "audio-credits.txt", "computer.js", "friends-auth.js", "friends.js", "graphics-recovery.js", "icon.svg", "index.apple-touch-icon.png", "index.audio.position.worklet.js", "index.audio.worklet.js", "index.html", "index.icon.png", "index.png", "index.wasm.gz", "install.css", "install.js", "manifest.webmanifest", "online.css", "online.js", "startup-recovery.js", "stockfish/COPYING.txt", "stockfish/checksums.txt", "stockfish/credits.html", "stockfish/stockfish-19-lite-single.js", "stockfish/stockfish-19-lite-single.wasm", "court-7c7cf379a70c.0.bin", "court-7c7cf379a70c.1.bin", "court-7c7cf379a70c.2.bin", "court-7c7cf379a70c.3.bin", "court-7c7cf379a70c.4.bin", "court-7c7cf379a70c.5.bin", "court-7c7cf379a70c.6.bin", "court-7c7cf379a70c.7.bin", "court-7c7cf379a70c.8.bin", "court-7c7cf379a70c.9.bin", "court-7c7cf379a70c.10.bin", "court-7c7cf379a70c.11.bin", "court-7c7cf379a70c.12.bin", "court-7c7cf379a70c.13.bin", "court-7c7cf379a70c.14.bin", "court-7c7cf379a70c.15.bin", "court-7c7cf379a70c.16.bin", "court-7c7cf379a70c.17.bin", "court-7c7cf379a70c.18.bin", "court-7c7cf379a70c.19.bin", "court-7c7cf379a70c.20.bin", "court-7c7cf379a70c.21.bin", "court-7c7cf379a70c.22.bin", "court-7c7cf379a70c.23.bin", "court-7c7cf379a70c.24.bin", "court-7c7cf379a70c.25.bin", "court-7c7cf379a70c.26.bin", "court-7c7cf379a70c.27.bin", "court-7c7cf379a70c.28.bin", "court-7c7cf379a70c.29.bin", "court-7c7cf379a70c-1572864.js"];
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
