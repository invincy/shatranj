const CACHE='shatranj-343d085f4529aa';
const ASSETS=["app-icon-180.png", "app-icon-192.png", "app-icon-512.png", "audio-credits.txt", "computer.js", "graphics-recovery.js", "icon.svg", "index.apple-touch-icon.png", "index.audio.position.worklet.js", "index.audio.worklet.js", "index.html", "index.icon.png", "index.png", "index.wasm.gz", "install.css", "install.js", "manifest.webmanifest", "online.css", "online.js", "startup-recovery.js", "stockfish/COPYING.txt", "stockfish/checksums.txt", "stockfish/credits.html", "stockfish/stockfish-19-lite-single.js", "stockfish/stockfish-19-lite-single.wasm", "court-e628e3279dcf.0.bin", "court-e628e3279dcf.1.bin", "court-e628e3279dcf.2.bin", "court-e628e3279dcf.3.bin", "court-e628e3279dcf.4.bin", "court-e628e3279dcf.5.bin", "court-e628e3279dcf.6.bin", "court-e628e3279dcf.7.bin", "court-e628e3279dcf.8.bin", "court-e628e3279dcf.9.bin", "court-e628e3279dcf.10.bin", "court-e628e3279dcf.11.bin", "court-e628e3279dcf.12.bin", "court-e628e3279dcf.13.bin", "court-e628e3279dcf.14.bin", "court-e628e3279dcf.15.bin", "court-e628e3279dcf.16.bin", "court-e628e3279dcf.17.bin", "court-e628e3279dcf.18.bin", "court-e628e3279dcf.19.bin", "court-e628e3279dcf.20.bin", "court-e628e3279dcf.21.bin", "court-e628e3279dcf.22.bin", "court-e628e3279dcf.23.bin", "court-e628e3279dcf-1572864.js"];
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
