// Annapurna service worker: installable app, offline shell, push notifications.
const CACHE="annapurna-v104";
const SHELL=["./","index.html","app.js?v=107","manifest.json","icon.svg","logo-mark.svg","icon-192.png","icon-maskable-192.png","vendor/supabase.js","vendor/qrcode.js","staff/index.html","staff/manifest.json","staff/icon-192.png"];
self.addEventListener("install",e=>{e.waitUntil(caches.open(CACHE).then(c=>c.addAll(SHELL)).then(()=>self.skipWaiting()))});
self.addEventListener("activate",e=>{e.waitUntil(caches.keys().then(ks=>Promise.all(ks.filter(k=>k!==CACHE).map(k=>caches.delete(k)))).then(()=>self.clients.claim()))});
// Our own files: answer from the phone's copy at once (fast start on iPhone, Android and laptop), and fetch the
// newest copy in the background for next time. A new version of this file replaces the copy and the open app reloads
// itself when idle. Supabase calls (other origin) are never cached.
self.addEventListener("fetch",e=>{const u=new URL(e.request.url);
  if(e.request.method!=="GET"||u.origin!==location.origin||u.pathname.endsWith("/sw.js"))return;
  const nav=e.request.mode==="navigate",key=nav?new Request(u.origin+(u.pathname.endsWith("/")?u.pathname+"index.html":u.pathname)):e.request;
  e.respondWith(caches.open(CACHE).then(async c=>{const hit=await c.match(key);
    const net=fetch(e.request).then(r=>{if(r&&r.ok&&r.type==="basic")c.put(key,r.clone());return r}).catch(()=>null);
    if(hit){e.waitUntil(net);return hit}
    return (await net)||(await c.match(nav?(u.pathname.includes("/staff/")?"staff/index.html":"index.html"):key))||Response.error()}))});
// Push: {title, body, url}
self.addEventListener("push",e=>{let d={};try{d=e.data?e.data.json():{}}catch(err){d={title:"Annapurna",body:e.data?e.data.text():""}}
  const o={body:d.body||"",icon:"icon-192.png",badge:"icon-192.png",data:{url:d.url||"./"},tag:d.tag||undefined};
  // Staff alerts: phone sound + long vibration, stays on screen until tapped.
  if(d.staff){o.icon="staff/icon-192.png";o.vibrate=[400,150,400,150,400,150,800];o.requireInteraction=true;o.renotify=!!o.tag;o.silent=false}
  e.waitUntil(self.registration.showNotification(d.title||"Annapurna",o))});
self.addEventListener("notificationclick",e=>{e.notification.close();const url=new URL((e.notification.data&&e.notification.data.url)||"./",self.registration.scope).href;
  e.waitUntil(clients.matchAll({type:"window",includeUncontrolled:true}).then(ws=>{for(const w of ws){if(w.url.startsWith(self.registration.scope)&&"focus" in w){w.navigate(url);return w.focus()}}return clients.openWindow(url)}))});
