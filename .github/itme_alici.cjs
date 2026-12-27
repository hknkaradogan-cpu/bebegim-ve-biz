// Test: Apple'ın bildirim hizmetini ve eşin telefonunu taklit eder. Kimlik belgesini doğrular, içeriği çözer.
const http = require('http'), c = require('crypto'), ece = require('http_ece');
const ua = c.createECDH('prime256v1'); ua.generateKeys();
const auth = c.randomBytes(16), gelen = [], b = (s) => Buffer.from(s, 'base64url');
http.createServer((i, o) => {
  o.setHeader('content-type', 'application/json; charset=utf-8');
  if (i.url === '/gelen') return o.end(JSON.stringify(gelen));
  if (i.url === '/abone') return o.end(JSON.stringify({ endpoint: 'http://10.0.2.2:8099/it', keys: { p256dh: ua.getPublicKey('base64url'), auth: auth.toString('base64url') } }));
  if (i.url === '/silinmis') { o.statusCode = 410; return o.end(); }
  const p = [];
  i.on('data', (x) => p.push(x)).on('end', () => {
    try {
      const [, t, k] = /^vapid t=(.+), k=(.+)$/.exec(i.headers.authorization), [h, g, s] = t.split('.'), pub = b(k), iddia = JSON.parse(b(g));
      const anahtar = c.createPublicKey({ format: 'jwk', key: { kty: 'EC', crv: 'P-256', x: pub.subarray(1, 33).toString('base64url'), y: pub.subarray(33).toString('base64url') } });
      if (!c.verify('sha256', Buffer.from(`${h}.${g}`), { key: anahtar, dsaEncoding: 'ieee-p1363' }, b(s))) throw new Error('imza geçersiz');
      if (iddia.aud !== 'http://10.0.2.2:8099' || !iddia.sub || iddia.exp < Date.now() / 1000 || iddia.exp > Date.now() / 1000 + 86400) throw new Error('iddia ' + JSON.stringify(iddia));
      if (!i.headers.ttl || i.headers['content-encoding'] !== 'aes128gcm') throw new Error('başlık');
      const v = JSON.parse(ece.decrypt(Buffer.concat(p), { version: 'aes128gcm', privateKey: ua, authSecret: auth }));
      console.log(new Date().toISOString(), v); gelen.push(v); o.statusCode = 201; o.end();
    } catch (e) { console.log('RED', e.message); o.statusCode = 403; o.end(e.message); }
  });
}).listen(8099, '0.0.0.0', () => console.log('hazır'));
