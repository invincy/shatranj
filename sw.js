const CACHE='shatranj-76b0a2e40c8189';
const ASSETS=["app-icon-180.png", "app-icon-192.png", "app-icon-512.png", "audio-credits.txt", "computer.js", "friends-auth.js", "friends.js", "graphics-recovery.js", "icon.svg", "index.apple-touch-icon.png", "index.audio.position.worklet.js", "index.audio.worklet.js", "index.html", "index.icon.png", "index.png", "index.wasm.gz", "install.css", "install.js", "manifest.webmanifest", "online.css", "online.js", "startup-recovery.js", "stockfish/COPYING.txt", "stockfish/checksums.txt", "stockfish/credits.html", "stockfish/stockfish-19-lite-single.js", "stockfish/stockfish-19-lite-single.wasm", "court-75a4a49cb109.0.bin", "court-75a4a49cb109.1.bin", "court-75a4a49cb109.2.bin", "court-75a4a49cb109.3.bin", "court-75a4a49cb109.4.bin", "court-75a4a49cb109.5.bin", "court-75a4a49cb109.6.bin", "court-75a4a49cb109.7.bin", "court-75a4a49cb109.8.bin", "court-75a4a49cb109.9.bin", "court-75a4a49cb109.10.bin", "court-75a4a49cb109.11.bin", "court-75a4a49cb109.12.bin", "court-75a4a49cb109.13.bin", "court-75a4a49cb109.14.bin", "court-75a4a49cb109.15.bin", "court-75a4a49cb109.16.bin", "court-75a4a49cb109.17.bin", "court-75a4a49cb109.18.bin", "court-75a4a49cb109.19.bin", "court-75a4a49cb109.20.bin", "court-75a4a49cb109.21.bin", "court-75a4a49cb109.22.bin", "court-75a4a49cb109.23.bin", "court-75a4a49cb109.24.bin", "court-75a4a49cb109.25.bin", "court-75a4a49cb109.26.bin", "court-75a4a49cb109.27.bin", "court-75a4a49cb109.28.bin", "court-75a4a49cb109.29.bin", "court-75a4a49cb109-1572864.js"];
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
