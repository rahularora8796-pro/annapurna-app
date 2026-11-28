// Annapurna service worker: makes the app installable and keeps the shell available on weak networks.
const CACHE="annapurna-v9";
const SHELL=["./","index.html","app.js?v=13","manifest.json","icon.svg","icon-192.png","vendor/supabase.js","vendor/qrcode.js"];
self.addEventListener("install",e=>{e.waitUntil(caches.open(CACHE).then(c=>c.addAll(SHELL)).then(()=>self.skipWaiting()))});
self.addEventListener("activate",e=>{e.waitUntil(caches.keys().then(ks=>Promise.all(ks.filter(k=>k!==CACHE).map(k=>caches.delete(k)))).then(()=>self.clients.claim()))});
// Network first for our own files (always fresh menu/app), cache as fallback. Never cache Supabase API calls.
self.addEventListener("fetch",e=>{const u=new URL(e.request.url);
  if(e.request.method!=="GET"||u.origin!==location.origin)return;
  e.respondWith(fetch(e.request).then(r=>{const cp=r.clone();caches.open(CACHE).then(c=>c.put(e.request,cp));return r}).catch(()=>caches.match(e.request).then(r=>r||caches.match("index.html"))))});
