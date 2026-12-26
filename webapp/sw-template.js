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
