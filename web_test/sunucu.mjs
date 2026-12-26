// Test için küçük dosya sunucusu; GitHub Pages gibi /bebegim-ve-biz/ altında verir, Range destekler.
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
const tur = { html: 'text/html; charset=utf-8', js: 'text/javascript', json: 'application/json', png: 'image/png', wasm: 'application/wasm', m4a: 'audio/mp4', ttf: 'font/ttf', otf: 'font/otf', css: 'text/css' };
export const sun = (kok, port) => new Promise((r) => {
  const s = http.createServer((i, c) => {
    const u = decodeURIComponent(new URL(i.url, 'http://x').pathname);
    if (!u.startsWith('/bebegim-ve-biz/')) { c.writeHead(404).end(); return; }
    let f = path.join(kok, u.slice('/bebegim-ve-biz/'.length) || 'index.html');
    if (!f.startsWith(kok) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) { c.writeHead(404).end(); return; }
    const b = fs.readFileSync(f), h = { 'content-type': tur[f.split('.').pop()] || 'application/octet-stream', 'accept-ranges': 'bytes', 'cache-control': 'max-age=600' };
    const m = /bytes=(\d+)-(\d*)/.exec(i.headers.range || '');
    if (m) { const a = +m[1], z = m[2] ? +m[2] : b.length - 1; c.writeHead(206, { ...h, 'content-range': `bytes ${a}-${z}/${b.length}` }).end(b.subarray(a, z + 1)); } else c.writeHead(200, h).end(b);
  });
  s.listen(port, '127.0.0.1', () => r(s));
});
