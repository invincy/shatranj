const CACHE='shatranj-2b0d492d79fea9';
const ASSETS=["app-icon-180.png", "app-icon-192.png", "app-icon-512.png", "audio-credits.txt", "computer.js", "friends-auth.js", "friends.js", "graphics-recovery.js", "icon.svg", "index.apple-touch-icon.png", "index.audio.position.worklet.js", "index.audio.worklet.js", "index.html", "index.icon.png", "index.png", "index.wasm.gz", "install.css", "install.js", "manifest.webmanifest", "online.css", "online.js", "startup-recovery.js", "stockfish/COPYING.txt", "stockfish/checksums.txt", "stockfish/credits.html", "stockfish/stockfish-19-lite-single.js", "stockfish/stockfish-19-lite-single.wasm", "court-fdde1192a46d.0.bin", "court-fdde1192a46d.1.bin", "court-fdde1192a46d.2.bin", "court-fdde1192a46d.3.bin", "court-fdde1192a46d.4.bin", "court-fdde1192a46d.5.bin", "court-fdde1192a46d.6.bin", "court-fdde1192a46d.7.bin", "court-fdde1192a46d.8.bin", "court-fdde1192a46d.9.bin", "court-fdde1192a46d.10.bin", "court-fdde1192a46d.11.bin", "court-fdde1192a46d.12.bin", "court-fdde1192a46d.13.bin", "court-fdde1192a46d.14.bin", "court-fdde1192a46d.15.bin", "court-fdde1192a46d.16.bin", "court-fdde1192a46d.17.bin", "court-fdde1192a46d.18.bin", "court-fdde1192a46d.19.bin", "court-fdde1192a46d.20.bin", "court-fdde1192a46d.21.bin", "court-fdde1192a46d.22.bin", "court-fdde1192a46d.23.bin", "court-fdde1192a46d.24.bin", "court-fdde1192a46d.25.bin", "court-fdde1192a46d.26.bin", "court-fdde1192a46d.27.bin", "court-fdde1192a46d.28.bin", "court-fdde1192a46d.29.bin", "court-fdde1192a46d-1572864.js"];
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
