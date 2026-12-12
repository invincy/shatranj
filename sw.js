const CACHE='shatranj-e90fad32463136';
const ASSETS=["app-icon-180.png", "app-icon-192.png", "app-icon-512.png", "audio-credits.txt", "computer.js", "graphics-recovery.js", "icon.svg", "index.apple-touch-icon.png", "index.audio.position.worklet.js", "index.audio.worklet.js", "index.html", "index.icon.png", "index.png", "index.wasm.gz", "install.css", "install.js", "manifest.webmanifest", "online.css", "online.js", "startup-recovery.js", "stockfish/COPYING.txt", "stockfish/checksums.txt", "stockfish/credits.html", "stockfish/stockfish-19-lite-single.js", "stockfish/stockfish-19-lite-single.wasm", "court-55298e26b953.0.bin", "court-55298e26b953.1.bin", "court-55298e26b953.2.bin", "court-55298e26b953.3.bin", "court-55298e26b953.4.bin", "court-55298e26b953.5.bin", "court-55298e26b953.6.bin", "court-55298e26b953.7.bin", "court-55298e26b953.8.bin", "court-55298e26b953.9.bin", "court-55298e26b953.10.bin", "court-55298e26b953.11.bin", "court-55298e26b953.12.bin", "court-55298e26b953.13.bin", "court-55298e26b953.14.bin", "court-55298e26b953.15.bin", "court-55298e26b953.16.bin", "court-55298e26b953.17.bin", "court-55298e26b953.18.bin", "court-55298e26b953.19.bin", "court-55298e26b953.20.bin", "court-55298e26b953.21.bin", "court-55298e26b953.22.bin", "court-55298e26b953.23.bin", "court-55298e26b953.24.bin", "court-55298e26b953.25.bin", "court-55298e26b953.26.bin", "court-55298e26b953.27.bin", "court-55298e26b953.28.bin", "court-55298e26b953-1572864.js"];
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
