"""Uzun videolar: kesintisiz sahneler (60 sn tam döngü × n + ninniler) ve bölüm derlemeleri.
Kullanım: python3 uzun.py <video_klasörü> <ses_klasörleri: a,b> <çıktı> <kapak_çıktı> [id ...]"""
import json, os, subprocess, sys, tempfile
from multiprocessing import Pool
import cairocffi as cairo
import numpy as np
import ses, video, ses_ek, video_ek
from video import *
from video_ek import DONGU, DERLEME, RK

VK, SK, OUT, KAP = sys.argv[1], sys.argv[2].split(','), sys.argv[3], sys.argv[4]
SR = ses.SR


def ff(*a, **k): subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', *a], check=True, **k)
def yol_ses(i): return next(f'{k}/{i}.m4a' for k in SK if os.path.exists(f'{k}/{i}.m4a'))
def coz(i): return np.frombuffer(subprocess.run(['ffmpeg', '-loglevel', 'error', '-i', yol_ses(i), '-f', 's16le', '-ac', '2', '-ar', str(SR), '-'], capture_output=True, check=True).stdout, '<i2').reshape(-1, 2).astype(np.float32)/32768
def sure(y): return float(subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', y], capture_output=True, text=True).stdout)


def kodla(yol, D, kare, crf):
    s = cairo.ImageSurface(cairo.FORMAT_RGB24, W, H); c = cairo.Context(s); g = C(c)
    p = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'bgr0', '-s', f'{W}x{H}', '-r', str(FPS), '-i', '-', '-c:v', 'libx264', '-preset', 'medium', '-tune', 'animation', '-crf', str(crf), '-pix_fmt', 'yuv420p', '-profile:v', 'main', '-g', '96', '-flags', '+cgop', yol], stdin=subprocess.PIPE)
    for i in range(int(D*FPS)): c.save(); kare(g, i/FPS); c.restore(); s.flush(); p.stdin.write(s.get_data())
    p.stdin.close(); assert p.wait() == 0


def resim(kare, t, yol):
    s = cairo.ImageSurface(cairo.FORMAT_RGB24, W, H); kare(C(cairo.Context(s)), t); f = tempfile.mktemp(suffix='.png'); s.write_to_png(f); ff('-i', f, '-vf', 'scale=640:-1', '-q:v', '4', yol); os.remove(f)


def dongu(x):
    id, ad, ac, fn, nin, (doga, guc) = x; tmp = tempfile.mkdtemp(); kodla(f'{tmp}/a.mp4', 60, fn, 29); n = 6 if len(nin) > 2 else 5
    P_ = n*60*SR; y = np.zeros((P_, 2), np.float32); i = 2*SR
    for k in nin*4:
        z = coz(k)
        if i+len(z) > P_-SR: break
        y[i:i+len(z)] += z*.8; i += len(z)+3*SR
    d = coz(doga); d = d[:48*SR]; y += np.tile(d, (P_//len(d)+1, 1))[:P_]/max(.05, np.abs(d).max())*guc
    y = np.tanh(y*1.05); k = SR//2; r = np.linspace(0, 1, k)[:, None]; y[:k] *= r; y[-k:] *= r[::-1]
    open(f'{tmp}/l.txt', 'w').write(f"file '{tmp}/a.mp4'\n"*n); subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 's16le', '-ar', str(SR), '-ac', '2', '-i', '-', '-c:a', 'aac', '-b:a', '80k', f'{tmp}/a.m4a'], input=(y*32767).astype('<i2').tobytes(), check=True)
    ff('-f', 'concat', '-safe', '0', '-i', f'{tmp}/l.txt', '-i', f'{tmp}/a.m4a', '-map', '0:v', '-map', '1:a', '-c', 'copy', '-movflags', '+faststart', '-shortest', f'{OUT}/{id}.mp4'); resim(fn, 33, f'{KAP}/{id}.jpg')
    return dict(id=id, ad=ad, kat='uzun', ay=24, acik=ac+' Kendiliğinden başa döner, siz kapatana kadar sürer.', dongu=True)


def derleme(x):
    id, ad, ac, L, renk = x; tmp = tempfile.mkdtemp(); ka = ('Tavşan', 'Ayı', 'Kedi')

    def baslik(g, t):
        dogrusal(g.c, W, H, karis(renk, '#ffffff', .55), karis(renk, '#ffffff', .85)); r = R_(5); [g.el(r.uniform(0, W), r.uniform(0, H), 26, 26, '#fff', .4) for _ in range(26)]
        [hayvan(g, a, 330+i*310, 500-16*abs(math.sin(t*4+i)), 1.05, t+i, 'acik', el=1) for i, a in enumerate(ka)]; etiket(g, ad, W/2, 190, 86, renk, zip_((t+.25)/.7) if t < 3 else 1); etiket(g, f'{len(L)} bölüm', W/2, 312, 50, MUR, zip_((t-.3)/.7))
    kodla(f'{tmp}/b.mp4', 4, baslik, 25)
    m, son, isl = ses.ozgun(500+int(id[1:]), 60, 'major', ('C F G C', 'F C F G'), 108, 4, ['kalimba', 'celesta'], hedef=8); LL, RR = ses.yanki(m.L[:4*SR], m.R[:4*SR], islak=.2); ses.yaz(LL, RR, f'{tmp}/b.m4a', .8, '96k', 1.2)
    ff('-i', f'{tmp}/b.mp4', '-i', f'{tmp}/b.m4a', '-c', 'copy', '-shortest', f'{tmp}/0.mp4')
    # parçaları tek akışa çevir: görüntü kopyalanır, ses baştan kodlanır ki aralarda tıkırtı olmasın
    open(f'{tmp}/l.txt', 'w').write(''.join(f"file '{p}'\n" for p in [f'{tmp}/0.mp4']+[os.path.abspath(f'{VK}/{i}.mp4') for i in L]))
    ff('-f', 'concat', '-safe', '0', '-i', f'{tmp}/l.txt', '-c:v', 'copy', '-c:a', 'aac', '-b:a', '96k', '-af', 'aresample=async=1', '-movflags', '+faststart', f'{OUT}/{id}.mp4'); resim(baslik, 3.5, f'{KAP}/{id}.jpg')
    return dict(id=id, ad=ad, kat='uzun', ay=30 if id in ('u14', 'u17') else 24, acik=ac)


def is_(a):
    k, x = a; r = (dongu if k == 'd' else derleme)(x); y = f"{OUT}/{r['id']}.mp4"; r.update(sure=round(sure(y)), boyut=os.path.getsize(y), kaynak='Özgün yapım: Bebeğim ve Biz'); print(r['id'], r['ad'], r['sure'], r['boyut']//1024, 'KB', flush=True); return r


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True); sec = sys.argv[5:]; I = [('d', x) for x in DONGU]+[('b', x) for x in DERLEME]; I = [x for x in I if not sec or x[1][0] in sec]
    with Pool(2) as p: L = p.map(is_, I, chunksize=1)
    f = f'{KAP}/uzun.json'; eski = {x['id']: x for x in json.load(open(f))} if os.path.exists(f) else {}; eski.update({x['id']: x for x in L}); json.dump([eski[k] for k in sorted(eski)], open(f, 'w'), ensure_ascii=False, indent=1)
