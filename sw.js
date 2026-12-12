const CACHE='shatranj-a2c64928f76f04';
const ASSETS=["app-icon-180.png", "app-icon-192.png", "app-icon-512.png", "audio-credits.txt", "computer.js", "graphics-recovery.js", "icon.svg", "index.apple-touch-icon.png", "index.audio.position.worklet.js", "index.audio.worklet.js", "index.html", "index.icon.png", "index.png", "index.wasm.gz", "install.css", "install.js", "manifest.webmanifest", "online.css", "online.js", "startup-recovery.js", "stockfish/COPYING.txt", "stockfish/checksums.txt", "stockfish/credits.html", "stockfish/stockfish-19-lite-single.js", "stockfish/stockfish-19-lite-single.wasm", "court-eb984a7a725f.0.bin", "court-eb984a7a725f.1.bin", "court-eb984a7a725f.2.bin", "court-eb984a7a725f.3.bin", "court-eb984a7a725f.4.bin", "court-eb984a7a725f.5.bin", "court-eb984a7a725f.6.bin", "court-eb984a7a725f.7.bin", "court-eb984a7a725f.8.bin", "court-eb984a7a725f.9.bin", "court-eb984a7a725f.10.bin", "court-eb984a7a725f.11.bin", "court-eb984a7a725f.12.bin", "court-eb984a7a725f.13.bin", "court-eb984a7a725f.14.bin", "court-eb984a7a725f.15.bin", "court-eb984a7a725f.16.bin", "court-eb984a7a725f.17.bin", "court-eb984a7a725f.18.bin", "court-eb984a7a725f.19.bin", "court-eb984a7a725f.20.bin", "court-eb984a7a725f.21.bin", "court-eb984a7a725f.22.bin", "court-eb984a7a725f.23.bin", "court-eb984a7a725f.24.bin", "court-eb984a7a725f.25.bin", "court-eb984a7a725f.26.bin", "court-eb984a7a725f.27.bin", "court-eb984a7a725f.28.bin", "court-eb984a7a725f-1572864.js"];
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
