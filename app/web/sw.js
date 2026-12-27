// Sürüm ve dosya listesi yayın sırasında yazılır (.github/web.sh).
const SURUM = '__SURUM__', CEKIRDEK = 'bb-' + SURUM, VARLIK = 'bb-varlik', MOTOR = 'bb-motor-__FLUTTER__';
const LISTE = ['./', 'flutter_bootstrap.js', 'main.dart.js', 'manifest.json', 'version.json', 'assets/AssetManifest.bin.json', 'assets/FontManifest.json', 'assets/assets/icerik/katalog.json'];
const kok = new URL('./', self.location).href;
const cekirdekMi = (u) => LISTE.some((l) => new URL(l, kok).href === u);

// Bütün çekirdek dosyalar birlikte iner; eski ve yeni sürüm hiçbir zaman karışmaz.
self.addEventListener('install', (e) => e.waitUntil((async () => {
  const c = await caches.open(CEKIRDEK);
  await Promise.all(LISTE.map(async (l) => {
    const r = await fetch(new Request(new URL(l, kok), { cache: 'no-cache' }));
    if (!r.ok) throw new Error(l + ' ' + r.status);
    await c.put(new URL(l, kok).href, r);
  }));
  await self.skipWaiting();
})()));

self.addEventListener('activate', (e) => e.waitUntil((async () => {
  for (const a of await caches.keys()) if (a.startsWith('bb-') && a !== CEKIRDEK && a !== VARLIK && a !== MOTOR) await caches.delete(a);
  await self.clients.claim();
})()));

self.addEventListener('fetch', (e) => {
  const i = e.request;
  if (i.method !== 'GET' || i.headers.has('range')) return;
  const u = new URL(i.url);
  u.search = ''; u.hash = '';
  const bizim = u.href.startsWith(kok);
  if (!bizim && !['www.gstatic.com', 'fonts.gstatic.com'].includes(u.hostname)) return;
  if (bizim && (i.mode === 'navigate' || cekirdekMi(u.href))) {
    e.respondWith((async () => {
      const c = await caches.open(CEKIRDEK);
      return (await c.match(i.mode === 'navigate' ? kok : u.href)) || fetch(i);
    })());
    return;
  }
  // Resim, yazı ve kitaplıklar: varsa hemen saklanandan, arkada tazelenir.
  e.respondWith((async () => {
    const c = await caches.open(u.href.startsWith(kok + 'canvaskit/') ? MOTOR : VARLIK), v = await c.match(u.href);
    const tazele = async () => {
      const r = await fetch(bizim ? new Request(i, { cache: 'no-cache' }) : i);
      if (r.ok) await c.put(u.href, r.clone());
      return r;
    };
    if (!v) return tazele();
    if (bizim) e.waitUntil(tazele().catch(() => {}));
    return v;
  })());
});

// ---------------------------------------------------------------- bildirim
self.addEventListener('push', (e) => {
  let d = {};
  try { d = e.data.json(); } catch (_) {}
  e.waitUntil(self.registration.showNotification(d.b || 'Bebeğim ve Biz', { body: d.g || 'Yeni bir haber var.', icon: 'icons/192.png', tag: d.i, lang: 'tr', data: { h: d.h || '' } }));
});

self.addEventListener('notificationclick', (e) => {
  e.notification.close();
  const h = e.notification.data && e.notification.data.h;
  const git = h === 'mesaj' || h === 'aile' ? '#/aile' : '#/';
  e.waitUntil((async () => {
    for (const c of await self.clients.matchAll({ type: 'window', includeUncontrolled: true })) {
      if (!c.url.startsWith(kok)) continue;
      c.postMessage({ h: h || '' });
      return c.focus();
    }
    return self.clients.openWindow(kok + git);
  })());
});
