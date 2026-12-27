const CACHE='shatranj-e2c39b9000fcc8';
const ASSETS=["app-icon-180.png", "app-icon-192.png", "app-icon-512.png", "audio-credits.txt", "computer.js", "font-licenses.txt", "friends-auth.js", "friends.js", "graphics-recovery.js", "icon.svg", "index.apple-touch-icon.png", "index.audio.position.worklet.js", "index.audio.worklet.js", "index.html", "index.icon.png", "index.png", "index.wasm.gz", "install.css", "install.js", "manifest.webmanifest", "online.css", "online.js", "startup-recovery.js", "stockfish/COPYING.txt", "stockfish/checksums.txt", "stockfish/credits.html", "stockfish/stockfish-19-lite-single.js", "stockfish/stockfish-19-lite-single.wasm", "court-0da8aa3720ad.0.bin", "court-0da8aa3720ad.1.bin", "court-0da8aa3720ad.2.bin", "court-0da8aa3720ad.3.bin", "court-0da8aa3720ad.4.bin", "court-0da8aa3720ad.5.bin", "court-0da8aa3720ad.6.bin", "court-0da8aa3720ad.7.bin", "court-0da8aa3720ad.8.bin", "court-0da8aa3720ad.9.bin", "court-0da8aa3720ad.10.bin", "court-0da8aa3720ad.11.bin", "court-0da8aa3720ad.12.bin", "court-0da8aa3720ad.13.bin", "court-0da8aa3720ad.14.bin", "court-0da8aa3720ad.15.bin", "court-0da8aa3720ad.16.bin", "court-0da8aa3720ad.17.bin", "court-0da8aa3720ad.18.bin", "court-0da8aa3720ad.19.bin", "court-0da8aa3720ad.20.bin", "court-0da8aa3720ad.21.bin", "court-0da8aa3720ad.22.bin", "court-0da8aa3720ad.23.bin", "court-0da8aa3720ad.24.bin", "court-0da8aa3720ad.25.bin", "court-0da8aa3720ad.26.bin", "court-0da8aa3720ad.27.bin", "court-0da8aa3720ad.28.bin", "court-0da8aa3720ad.29.bin", "court-0da8aa3720ad.30.bin", "court-0da8aa3720ad.31.bin", "court-0da8aa3720ad.32.bin", "court-0da8aa3720ad.33.bin", "court-0da8aa3720ad-1572864.js"];
// Publish only after every file is present. The pack hash in each .bin URL
// lets menu-only releases reuse the previous game's chunks without downloading them again.
async function stageRelease() {
  const cache = await caches.open(CACHE);
  const pack = [], shell = [];
  for (const name of ASSETS) {
    const request = new Request(new URL(name, self.registration.scope), {cache: 'reload'});
    if (/^court-[a-f0-9]{12}\.\d+\.bin$/.test(name)) pack.push(request);
    else shell.push(request);
  }
  await cache.addAll(shell);
  // Copy or download a few at a time to limit peak memory on phones.
  for (let i = 0; i < pack.length; i += 4) {
    await Promise.all(pack.slice(i, i + 4).map(async request => {
      if (await cache.match(request)) return;
      const existing = await caches.match(request);
      if (existing) await cache.put(request, existing);
      else await cache.add(request);
    }));
  }
}
self.addEventListener('install', event => event.waitUntil(stageRelease()));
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
