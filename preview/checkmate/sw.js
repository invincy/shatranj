const CACHE='academy-preview-checkmate-5ed7427c76c805';
const ASSETS=["app-icon-180.png", "app-icon-192.png", "app-icon-512.png", "audio-credits.txt", "computer.js", "court-c24372e09338-1572864.js", "court-c24372e09338.0.bin", "court-c24372e09338.1.bin", "court-c24372e09338.10.bin", "court-c24372e09338.11.bin", "court-c24372e09338.12.bin", "court-c24372e09338.13.bin", "court-c24372e09338.14.bin", "court-c24372e09338.15.bin", "court-c24372e09338.16.bin", "court-c24372e09338.17.bin", "court-c24372e09338.18.bin", "court-c24372e09338.19.bin", "court-c24372e09338.2.bin", "court-c24372e09338.20.bin", "court-c24372e09338.21.bin", "court-c24372e09338.22.bin", "court-c24372e09338.23.bin", "court-c24372e09338.3.bin", "court-c24372e09338.4.bin", "court-c24372e09338.5.bin", "court-c24372e09338.6.bin", "court-c24372e09338.7.bin", "court-c24372e09338.8.bin", "court-c24372e09338.9.bin", "graphics-recovery.js", "icon.svg", "index.apple-touch-icon.png", "index.audio.position.worklet.js", "index.audio.worklet.js", "index.html", "index.icon.png", "index.png", "index.wasm.gz", "install.css", "install.js", "manifest.webmanifest", "online.css", "online.js", "startup-recovery.js", "stockfish/COPYING.txt", "stockfish/checksums.txt", "stockfish/credits.html", "stockfish/stockfish-19-lite-single.js", "stockfish/stockfish-19-lite-single.wasm", "stockfish/stockfish-19.0.1-source.tar.gz"];
self.addEventListener('install', event => {
  event.waitUntil(caches.open(CACHE).then(cache => cache.addAll(ASSETS.map(name => new Request(new URL(name,self.registration.scope),{cache:'reload'})))));
});
self.addEventListener('activate', event => {
  event.waitUntil(caches.keys().then(keys => Promise.all(keys.filter(key => key.startsWith('academy-preview-checkmate-') && key !== CACHE).map(key => caches.delete(key)))).then(()=>self.clients.claim()));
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
