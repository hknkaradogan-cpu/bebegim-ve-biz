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
  const t = await motor.launch(ad === 'chrome' ? { args: ['--autoplay-policy=user-gesture-required'] } : {});
  const b = await t.newContext({ ...aygit, locale: 'tr-TR', timezoneId: 'Europe/Istanbul' });
  const p = await b.newPage();
  izle(p, ad);
  let n = 0;
  const cek = (x) => p.screenshot({ path: `${cikti}/${ad}_${String(++n).padStart(2, '0')}_${x}.png` });
  const dugme = (x) => p.getByRole('button', { name: x }).first();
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
    { const i = p.locator('input').first(); await i.waitFor(); await i.click({ force: true }); await p.keyboard.type(kod, { delay: 15 }); }
    await bas(/katıl/i);
    await p.waitForTimeout(3000);
    await cek('kim');
    await bas(/Anne olarak katıl/);
    await p.waitForTimeout(2500);
    await cek('ana');
    await metin('Deniz').waitFor({ timeout: 20000 });
    // kayıt ekle, buluta gitsin
    await bekle(async () => (await oku(`families/${aile}/items`)).some((d) => d.fields.tur.stringValue === 'uye' && d.fields.veri.mapValue.fields.rol.stringValue === 'anne'), 'anne üye oldu');
    await bekle(async () => (await oku(`families/${aile}/items`)).some((d) => d.fields.tur.stringValue === 'push_anahtar'), 'bildirim anahtarı üretildi');
    await p.goto(URL_ + '#/takip');
    await p.waitForTimeout(1500);
    await cek('takip');
    // sayfa yenilenince kayıtlar ve oturum kalmalı
    await p.reload();
    if (ad === 'webkit') await p.locator('#devam').tap();
    await metin('Ana Sayfa').waitFor({ timeout: 90000 });
    await p.goto(URL_ + '#/aile');
    await metin('Merhaba canım').waitFor({ timeout: 30000 });
    await cek('aile');
    // ninni
    await p.goto(URL_ + '#/videolar');
    await p.waitForTimeout(2500);
    await cek('ninniler');
    console.log(`[${ad}] ağaç:`, (await p.locator('flt-semantics').evaluateAll((l) => l.map((e) => e.getAttribute('aria-label') || (e.children.length ? '' : e.textContent)).filter(Boolean))).join(' | ').slice(0, 1500));
    // internetsiz açılış
    await p.waitForTimeout(3000);
    console.log(`[${ad}] sw:`, await p.evaluate(async () => [!!navigator.serviceWorker?.controller, await caches.keys()]));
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
