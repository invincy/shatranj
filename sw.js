const CACHE='shatranj-8cb9d3d2ac47bc';
const ASSETS=["app-icon-180.png", "app-icon-192.png", "app-icon-512.png", "audio-credits.txt", "computer.js", "friends-auth.js", "friends.js", "graphics-recovery.js", "icon.svg", "index.apple-touch-icon.png", "index.audio.position.worklet.js", "index.audio.worklet.js", "index.html", "index.icon.png", "index.png", "index.wasm.gz", "install.css", "install.js", "manifest.webmanifest", "online.css", "online.js", "startup-recovery.js", "stockfish/COPYING.txt", "stockfish/checksums.txt", "stockfish/credits.html", "stockfish/stockfish-19-lite-single.js", "stockfish/stockfish-19-lite-single.wasm", "court-f48b061bd593.0.bin", "court-f48b061bd593.1.bin", "court-f48b061bd593.2.bin", "court-f48b061bd593.3.bin", "court-f48b061bd593.4.bin", "court-f48b061bd593.5.bin", "court-f48b061bd593.6.bin", "court-f48b061bd593.7.bin", "court-f48b061bd593.8.bin", "court-f48b061bd593.9.bin", "court-f48b061bd593.10.bin", "court-f48b061bd593.11.bin", "court-f48b061bd593.12.bin", "court-f48b061bd593.13.bin", "court-f48b061bd593.14.bin", "court-f48b061bd593.15.bin", "court-f48b061bd593.16.bin", "court-f48b061bd593.17.bin", "court-f48b061bd593.18.bin", "court-f48b061bd593.19.bin", "court-f48b061bd593.20.bin", "court-f48b061bd593.21.bin", "court-f48b061bd593.22.bin", "court-f48b061bd593.23.bin", "court-f48b061bd593.24.bin", "court-f48b061bd593.25.bin", "court-f48b061bd593.26.bin", "court-f48b061bd593.27.bin", "court-f48b061bd593.28.bin", "court-f48b061bd593.29.bin", "court-f48b061bd593-1572864.js"];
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
