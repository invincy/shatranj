const CACHE='shatranj-788b04899909af';
const ASSETS=["app-icon-180.png", "app-icon-192.png", "app-icon-512.png", "audio-credits.txt", "computer.js", "graphics-recovery.js", "icon.svg", "index.apple-touch-icon.png", "index.audio.position.worklet.js", "index.audio.worklet.js", "index.html", "index.icon.png", "index.png", "index.wasm.gz", "install.css", "install.js", "manifest.webmanifest", "online.css", "online.js", "startup-recovery.js", "stockfish/COPYING.txt", "stockfish/checksums.txt", "stockfish/credits.html", "stockfish/stockfish-19-lite-single.js", "stockfish/stockfish-19-lite-single.wasm", "court-7aaeb8bd67c1.0.bin", "court-7aaeb8bd67c1.1.bin", "court-7aaeb8bd67c1.2.bin", "court-7aaeb8bd67c1.3.bin", "court-7aaeb8bd67c1.4.bin", "court-7aaeb8bd67c1.5.bin", "court-7aaeb8bd67c1.6.bin", "court-7aaeb8bd67c1.7.bin", "court-7aaeb8bd67c1.8.bin", "court-7aaeb8bd67c1.9.bin", "court-7aaeb8bd67c1.10.bin", "court-7aaeb8bd67c1.11.bin", "court-7aaeb8bd67c1.12.bin", "court-7aaeb8bd67c1.13.bin", "court-7aaeb8bd67c1.14.bin", "court-7aaeb8bd67c1.15.bin", "court-7aaeb8bd67c1.16.bin", "court-7aaeb8bd67c1.17.bin", "court-7aaeb8bd67c1.18.bin", "court-7aaeb8bd67c1.19.bin", "court-7aaeb8bd67c1.20.bin", "court-7aaeb8bd67c1.21.bin", "court-7aaeb8bd67c1.22.bin", "court-7aaeb8bd67c1-1572864.js"];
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
