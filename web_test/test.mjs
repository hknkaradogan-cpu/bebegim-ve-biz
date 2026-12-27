// iPhone görünümünde (WebKit) ve Chrome'da uçtan uca deneme. Hesap ve veri yalnızca yerel öykünücüdedir.
import { webkit, chromium, devices } from 'playwright';
import fs from 'node:fs';
import assert from 'node:assert/strict';
import { sun } from './sunucu.mjs';

const [, , kok, cikti] = process.argv, P = 'demo-bebegim', URL_ = 'http://127.0.0.1:5000/bebegim-ve-biz/';
fs.mkdirSync(cikti, { recursive: true });
const s = await sun(fs.realpathSync(kok), 5000);
const FS = `http://127.0.0.1:8080/v1/projects/bebegim-ve-biz/databases/(default)/documents`;
const sahip = { Authorization: 'Bearer owner', 'content-type': 'application/json' };
const deger = (v) => v === null ? { nullValue: null } : typeof v === 'string' ? { stringValue: v } : typeof v === 'boolean' ? { booleanValue: v } : Number.isInteger(v) ? { integerValue: String(v) } : typeof v === 'number' ? { doubleValue: v } : v instanceof Date ? { timestampValue: v.toISOString() } : Array.isArray(v) ? { arrayValue: { values: v.map(deger) } } : { mapValue: { fields: Object.fromEntries(Object.entries(v).map(([k, x]) => [k, deger(x)])) } };
const yaz = async (y, o) => { const r = await fetch(`${FS}/${y}`, { method: 'PATCH', headers: sahip, body: JSON.stringify(deger(o).mapValue) }); assert.equal(r.status, 200, await r.text()); };
const oku = async (y) => (await (await fetch(`${FS}/${y}?pageSize=300`, { headers: sahip })).json()).documents ?? [];
const an = Date.now(), gun = 864e5;
const kayit = (tur, veri, yapan = 'baba1', o = 60000) => ({ tur, veri, guncel: an - o, silindi: false, yapan, g: new Date(an - o) });

const NINNI = /^Minik Yıldız/, VIDEO = /Çiftlik Hayvanları/;
const hatalar = [];
function izle(p, ad) {
  p.on('console', (m) => { if (m.type() === 'error' || process.env.AYRINTI) console.log(`[${ad}] ${m.type()} ${m.text().slice(0, 300)}`); });
  p.on('pageerror', (e) => { hatalar.push(`${ad}: ${e.message}`); console.log(`[${ad}] SAYFA HATASI ${e.message}`); });
}
const bekle = async (f, ne, sn = 40) => { for (const b = Date.now(); Date.now() - b < sn * 1000;) { if (await f()) return; await new Promise((r) => setTimeout(r, 300)); } throw new Error('Beklenen olmadı: ' + ne); };

async function dene(ad, motor, aygit) {
  const aile = 'aile_' + ad, kod = ad === 'webkit' ? 'WEBK2345' : 'CHRM2345';
  await yaz(`families/${aile}`, { members: ['baba-uid-' + ad] });
  await yaz(`invites/${kod}`, { familyId: aile, createdBy: 'baba-uid-' + ad, expiresAt: new Date(an + gun) });
  await yaz(`families/${aile}/items/bebek`, kayit('profil', { ad: 'Deniz', dogdu: true, dogum: an - 70 * gun }));
  await yaz(`families/${aile}/items/baba1`, kayit('uye', { rol: 'baba', ad: 'Hakan' }));
  await yaz(`families/${aile}/items/m1`, kayit('mesaj', { metin: 'Merhaba canım', t: an - 60000 }));
  const t = await motor.launch(ad === 'chrome' ? { channel: process.env.CI ? 'chrome' : undefined, args: ['--autoplay-policy=user-gesture-required'] } : {});
  const b = await t.newContext({ ...aygit, locale: 'tr-TR', timezoneId: 'Europe/Istanbul' });
  const p = await b.newPage();
  izle(p, ad);
  p.on('response', (r) => { if (r.status() >= 400) console.log(`[${ad}] ${r.status()} ${r.request().method()} ${r.url().slice(0, 160)}`); });
  await p.addInitScript(() => {
    const c = Document.prototype.createElement; window.ogeler = [];
    Document.prototype.createElement = function (...a) { const e = c.apply(this, a); if (/^(audio|video)$/i.test(a[0])) window.ogeler.push(e); return e; };
    addEventListener('DOMContentLoaded', () => { const s = c.call(document, 'style'); s.textContent = '.firebase-emulator-warning{display:none!important}'; document.head.append(s); });
  });
  if (ad === 'chrome') await p.addInitScript(() => {
    // Gerçek bildirim hizmeti test ortamında yok; izin ve abonelik taklit edilir.
    let izin = 'default', son = null;
    Object.defineProperty(Notification, 'permission', { get: () => izin });
    Notification.requestPermission = async () => (izin = 'granted');
    PushManager.prototype.getSubscription = async () => son;
    PushManager.prototype.subscribe = async (o) => (son = { options: o, unsubscribe: async () => true, toJSON: () => ({ endpoint: 'https://ornek.invalid/x', keys: { p256dh: 'AA', auth: 'BB' } }) });
  });
  const calan = () => p.evaluate(() => window.ogeler.filter((e) => e.src || e.currentSrc).map((e) => ({ t: e.tagName, sn: +e.currentTime.toFixed(1), dur: e.paused, sure: +(e.duration || 0).toFixed(1), hata: e.error?.message, src: e.src.slice(0, 5) })));
  let n = 0;
  const cek = (x) => p.screenshot({ path: `${cikti}/${ad}_${String(++n).padStart(2, '0')}_${x}.png` });
  const dugme = (x) => p.getByRole('button', { name: x }).or(p.getByRole('group', { name: x })).or(p.getByRole('checkbox', { name: x })).first();
  const bas = async (x) => { console.log(`[${ad}] ${x}`); const d = dugme(x); await d.waitFor({ timeout: 40000 }); await (aygit.hasTouch ? d.tap({ force: true }) : d.click({ force: true })); await p.waitForTimeout(900); };
  const alan = async (x, v) => { const i = p.getByLabel(x).first(); await i.waitFor({ timeout: 20000 }); await i.click({ force: true }); await p.waitForTimeout(300); await p.keyboard.type(v, { delay: 15 }); };
  const metin = (x) => p.getByText(x).or(p.locator(`[aria-label*="${x}"]`)).first();
  try {
    await p.goto(URL_);
    if (ad === 'webkit') {
      await p.locator('#kur').waitFor();
      await cek('ekleme_adimlari');
      await p.locator('#devam').tap();
    }
    await dugme('Hesabım ya da davet kodum var').waitFor({ timeout: 90000 });
    await p.waitForTimeout(1200);
    await cek('acilis');
    await bas('Hesabım ya da davet kodum var');
    await cek('giris');
    await bas(/hesap aç/i);
    await alan(/E-posta/, `${ad}${an}@example.com`);
    await alan(/Şifre \(en az/, 'deneme123');
    await cek('hesap');
    await bas(/^Hesap aç/);
    await p.waitForTimeout(3000);
    await cek('davet');
    { const i = p.locator('input').first(); await i.waitFor(); await i.click({ force: true }); await p.waitForTimeout(500); await p.keyboard.type(kod, { delay: 15 }); }
    await bas(/katıl/i);
    await p.waitForTimeout(3000);
    await cek('kim');
    const kimler = (await p.locator('flt-semantics').evaluateAll((l) => l.map((e) => (e.getAttribute('aria-label') || '') + e.textContent))).join(' ');
    await bas(/Anne olarak katıl/);
    await p.waitForTimeout(2500);
    await cek('ana');
    await metin('Deniz').waitFor({ timeout: 20000 });
    assert(kimler.includes('Hakan'), 'eşin profili listede olmalı');
    // kayıt ekle, buluta gitsin
    await bekle(async () => (await oku(`families/${aile}/items`)).some((d) => d.fields.tur.stringValue === 'uye' && d.fields.veri.mapValue.fields.rol.stringValue === 'anne'), 'anne üye oldu');
    await bekle(async () => (await oku(`families/${aile}/items`)).some((d) => d.fields.tur.stringValue === 'push_anahtar'), 'bildirim anahtarı üretildi');
    if (ad === 'chrome') {
      await bas(/^Bildirimleri aç$/);
      await bekle(async () => (await oku(`families/${aile}/items`)).some((d) => d.fields.tur.stringValue === 'push_sub' && d.fields.veri.mapValue.fields.sub.stringValue.includes('ornek.invalid')), 'bildirim aboneliği aileye yazıldı');
      await cek('bildirim_acik');
      await p.waitForTimeout(5000);
    }
    await bas(/^Hızlı kayıt/);
    { const i = p.locator('input').first(); await i.waitFor(); await p.waitForTimeout(500); await i.click({ force: true }); await p.waitForTimeout(400); await p.keyboard.type('90 ml mama icti', { delay: 20 }); }
    await cek('hizli_kayit');
    await bas(/^Devam/);
    await cek('kayit_paneli');
    await bas(/^Kaydet/);
    await bekle(async () => (await oku(`families/${aile}/items`)).some((d) => d.fields.tur.stringValue === 'takip' && +d.fields.veri.mapValue.fields.miktar?.integerValue === 90), 'mama kaydı buluta gitti');
    await p.goto(URL_ + '#/takip');
    await p.waitForTimeout(1500);
    await cek('takip');
    // fotoğraf: seç, küçült, sakla, buluta gönder
    await p.goto(URL_ + '#/');
    await p.waitForTimeout(1200);
    await bas(/^Fotoğraf/);
    const [sec] = await Promise.all([p.waitForEvent('filechooser', { timeout: 20000 }), bas(/^Galeriden seç/)]);
    await sec.setFiles('../app/ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png');
    await p.waitForTimeout(2500);
    await cek('foto_formu');
    await bas(/^Kaydet/);
    await bekle(async () => (await oku(`families/${aile}/photos`)).length === 1, 'fotoğraf buluta gitti');
    // sayfa yenilenince kayıtlar ve oturum kalmalı
    await p.reload();
    if (ad === 'webkit') await p.locator('#devam').tap();
    await metin('Ana Sayfa').waitFor({ timeout: 90000 });
    await p.goto(URL_ + '#/aile');
    await metin('Merhaba canım').waitFor({ timeout: 30000 });
    await p.waitForTimeout(4000);
    await cek('aile');
    await p.goto(URL_ + '#/');
    await p.waitForTimeout(3000);
    if (ad === 'chrome') { await p.mouse.move(180, 500); await p.mouse.wheel(0, 1500); }
    await p.waitForTimeout(1500);
    await cek('ana_alt');
    // ninni
    await p.goto(URL_ + '#/videolar');
    await p.waitForTimeout(2500);
    await cek('ninniler');
    console.log(`[${ad}] ağaç:`, (await p.locator('flt-semantics').evaluateAll((l) => l.map((e) => e.getAttribute('aria-label') || (e.children.length ? '' : e.textContent)).filter(Boolean))).join(' | ').slice(0, 1500));
    await bas(NINNI);
    await p.waitForTimeout(5000);
    console.log(`[${ad}] ses:`, JSON.stringify(await calan()));
    await cek('ninni_calar');
    assert((await calan()).some((e) => e.t === 'AUDIO' && e.sn > 1 && !e.dur), 'ninni çalmalı');
    await bas(/^Kapat/);
    await bas(/Çocuk videoları/);
    await cek('videolar');
    await bas(/^Öğrenme/);
    await cek('ogrenme');
    await bas(VIDEO);
    await bekle(async () => (await calan()).some((e) => e.t === 'VIDEO' && e.sn > 1), 'video oynar').catch(async (e) => { console.log(`[${ad}] video:`, JSON.stringify(await calan())); await cek('video'); throw e; });
    await cek('video');
    // internetsiz açılış
    await p.waitForTimeout(3000);
    console.log(`[${ad}] sw:`, await p.evaluate(async () => [!!navigator.serviceWorker?.controller, await caches.keys()]));
    if (ad === 'chrome') {
      const cdp = await b.newCDPSession(p);
      const [kayitNo, koken] = await new Promise(async (r) => { cdp.on('ServiceWorker.workerRegistrationUpdated', (e) => e.registrations.length && r([e.registrations[0].registrationId, 'http://127.0.0.1:5000'])); await cdp.send('ServiceWorker.enable'); });
      await b.grantPermissions(['notifications'], { origin: koken });
      await cdp.send('ServiceWorker.deliverPushMessage', { origin: koken, registrationId: kayitNo, data: JSON.stringify({ b: 'Hakan', g: 'Yoldayım', h: 'mesaj', i: 'x' }) });
      await p.waitForTimeout(1500);
      const bil = await p.evaluate(async () => (await (await navigator.serviceWorker.ready).getNotifications()).map((n) => [n.title, n.body, n.data.h]));
      console.log('[chrome] bildirim:', JSON.stringify(bil));
      assert.deepEqual(bil, [['Hakan', 'Yoldayım', 'mesaj']]);
      // bildirime dokununca açık uygulama ilgili sayfaya gider
      await cek('bildirim_once');
      await p.evaluate(() => navigator.serviceWorker.dispatchEvent(new MessageEvent('message', { data: { h: 'mesaj' } })));
      await metin('Mesajlaşma').waitFor({ timeout: 10000 });
      await cek('bildirim_sonra');
      await b.setOffline(true);
      await p.goto(URL_);
      await p.reload();
      await metin('Ana Sayfa').waitFor({ timeout: 60000 });
      await metin('Deniz').waitFor({ timeout: 20000 });
      await cek('internetsiz');
      await p.goto(URL_ + '#/videolar');
      await bas(NINNI);
      await p.waitForTimeout(3000);
      assert((await calan()).some((e) => e.t === 'AUDIO' && e.sn > 1), 'ninni internetsiz çalmalı');
      await b.setOffline(false);
    }
  } catch (e) {
    await cek('HATA');
    console.log(`[${ad}] ağaç:`, (await p.locator('flt-semantics').evaluateAll((l) => l.map((e) => `${e.getAttribute('role') || ''}:${e.getAttribute('aria-label') || (e.children.length ? '' : e.textContent)}`).filter((x) => x.length > 1))).join(' | ').slice(0, 3000));
    throw e;
  } finally {
    await t.close();
  }
}

let kod = 0;
for (const [ad, m, a] of [['webkit', webkit, devices['iPhone 14']], ['chrome', chromium, devices['Pixel 7']]]) {
  try { await dene(ad, m, a); console.log(`TAMAM ${ad}`); } catch (e) { console.log(`BAŞARISIZ ${ad}: ${e.message}`); kod = 1; }
}
if (hatalar.length) { console.log('Sayfa hataları:\n' + hatalar.join('\n')); kod = 1; }
s.close();
process.exit(kod);
