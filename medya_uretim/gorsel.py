"""Uygulama simgesi, logo, avatar ve kayıt ikonları. python3 gorsel.py <assets> <app>"""
import os, sys
from cizim import *
A, APP = sys.argv[1], sys.argv[2]


def yeni(w, h=None):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h or w); c = cairo.Context(s); return s, c, C(c)


def kalpyol(c, r):
    c.new_path(); c.move_to(0, .92*r)
    c.curve_to(-.55*r, .52*r, -1.08*r, .12*r, -1.02*r, -.35*r); c.curve_to(-.96*r, -.92*r, -.25*r, -.97*r, 0, -.45*r)
    c.curve_to(.25*r, -.97*r, .96*r, -.92*r, 1.02*r, -.35*r); c.curve_to(1.08*r, .12*r, .55*r, .52*r, 0, .92*r); c.close_path()


def amblem(g, x, y, r):
    """Özgün amblem: iki renkli (iki ebeveyn) kalp kundak içinde bebek yüzü"""
    c = g.c; c.save(); c.translate(x, y)
    for i, (sol, a, b) in enumerate(((True, '#FF9DB8', '#E8527A'), (False, '#9CC8F7', '#5B8DE0'))):
        c.save(); c.rectangle(-2*r if sol else 0, -2*r, 2*r, 4*r); c.clip(); kalpyol(c, r)
        l = cairo.LinearGradient(0, -r, 0, r); l.add_color_stop_rgba(0, *rgb(a)); l.add_color_stop_rgba(1, *rgb(b)); c.set_source(l); c.fill(); c.restore()
    # sarılan iki el/kol: ortada birleşen açık renk yay
    g.el(0, -.10*r, .60*r, .58*r, '#FFFFFF')
    insan(g, 0, -.13*r, .0062*r, tip='bebek', govde=False, sac='#8A5A3B', t=1)
    c.save(); g.egri([(-.70*r, .02*r), (-.55*r, .52*r), (-.2*r, .62*r), (.06*r, .55*r)], '#FFC4D3', .135*r); g.egri([(.70*r, .02*r), (.55*r, .52*r), (.2*r, .62*r), (-.06*r, .55*r)], '#C4DEFB', .135*r); g.kalp(0, .55*r, .12*r, '#FFFFFF'); c.restore()
    c.restore()


def simge(n, seffaf=False, oran=.36):
    s, c, g = yeni(n)
    if not seffaf:
        l = cairo.LinearGradient(0, 0, n, n); l.add_color_stop_rgba(0, *rgb('#FFF3F1')); l.add_color_stop_rgba(.55, *rgb('#FFE6EE')); l.add_color_stop_rgba(1, *rgb('#E6EEFF')); c.set_source(l); c.paint()
    amblem(g, n/2, n*.52, n*oran); return s


os.makedirs(A+'/avatar', exist_ok=True); os.makedirs(A+'/ikon', exist_ok=True)
simge(512, True, .46).write_to_png(A+'/amblem.png')
AV = [('bebek', '#FFE3EC'), ('bebek_uyku', '#E3E6FF'), ('anne', '#FFE3EC'), ('baba', '#DDEBFF'), ('Ayı', '#FFEBD6'), ('Tavşan', '#EDE3FF'), ('Kedi', '#FFF1D6'), ('Panda', '#DFF5EA'), ('Tilki', '#FFE9DB'), ('Fil', '#E1EEFF'), ('Aslan', '#FFF3CF'), ('Koala', '#EDEAF5'), ('Civciv', '#FFF8D6'), ('Baykuş', '#F0E4FA')]
TR = str.maketrans('çğıöşüİ', 'cgiosuI')
for ad, bg in AV:
    s, c, g = yeni(320); g.el(160, 160, 160, 160, bg); c.arc(160, 160, 160, 0, 2*PI); c.clip()
    if ad.startswith('bebek'): insan(g, 160, 150, 1.25, tip='bebek', ag='uyku' if 'uyku' in ad else 'gul', kiyafet='#8FD3C1' if ad == 'bebek' else '#B79BE8', sac='#8A5A3B', t=1)
    elif ad in ('anne', 'baba'): insan(g, 160, 148, 1.2, tip=ad, kiyafet='#FF8FA8' if ad == 'anne' else '#6FA8E8', sac='#6B4636' if ad == 'anne' else '#4A3530', t=1)
    else: hayvan(g, ad, 160, 196, 1.12, 1)
    s.write_to_png(f"{A}/avatar/{ad.lower().translate(TR).replace('i̇','i')}.png")
for ad in ('Ayı', 'Tavşan', 'Baykuş', 'Kedi', 'Koala', 'Panda'):
    s, c, g = yeni(420); g.el(210, 384, 150, 22, '#EADFF2'); hayvan(g, ad, 210, 222 if ad == 'Tavşan' else 190, .93 if ad == 'Tavşan' else 1.12, 1, 'uyku' if ad == 'Koala' else 'gul', el=1 if ad != 'Koala' else 0); s.write_to_png(f"{A}/bos_{ad.lower().translate(TR)}.png")


def ik(ad, f):
    s, c, g = yeni(160); c.translate(80, 80); f(g); s.write_to_png(f'{A}/ikon/{ad}.png')


def biberon(g, dol='#FFF3E3', r='#FF7F9E'):
    g.c.rotate(.32); g.el(0, -58, 9, 12, '#F2B48C'); g.el(0, -47, 19, 9, '#F2B48C'); g.kutu(-25, -45, 50, 15, 6, r); g.kutu(-30, -30, 60, 92, 24, '#FFFFFF'); g.kutu(-24, -4, 48, 60, 18, dol)
    [g.cizgi([(6, y), (18, y)], r, 4) for y in (4, 20, 36)]; g.kutu(-30, -30, 60, 92, 24, r, .0); g.c.new_path(); g.el(0, 0, .01, .01, r)


def damla(g):
    g.egri([(0, -58), (30, -20), (46, 2), (46, 20), (46, 46), (24, 60), (0, 60), (-24, 60), (-46, 46), (-46, 20), (-46, 2), (-30, -20), (0, -58)], None, dol='#FFB3C7'); g.kalp(0, 18, 24, '#FFFFFF')


def bez(g):
    g.egri([(-60, -34), (-30, -30), (30, -30), (60, -34), (62, -8), (50, 8), (30, 20), (16, 48), (-16, 48), (-30, 20), (-50, 8), (-62, -8), (-60, -34)], None, dol='#7CCBA2'); g.kutu(-62, -42, 124, 20, 9, '#B7E8CE'); g.kutu(-50, -42, 20, 20, 5, '#FFFFFF'); g.kutu(30, -42, 20, 20, 5, '#FFFFFF'); g.kalp(0, 8, 13, '#FFFFFF')


def banyo(g):
    g.kutu(-60, -2, 120, 54, 26, '#8FC7F2'); g.kutu(-68, -10, 136, 17, 8, '#C9E6FB'); [g.el(x, y, r_, r_, '#FFFFFF') for x, y, r_ in ((-34, -20, 17), (-8, -28, 21), (22, -22, 18), (44, -16, 12))]; g.kutu(-44, 50, 14, 12, 5, '#6FA8E8'); g.kutu(30, 50, 14, 12, 5, '#6FA8E8'); g.el(-36, -48, 6, 6, '#C9E6FB'); g.el(30, -50, 8, 8, '#C9E6FB')


def krem(g):
    g.kutu(-34, -20, 68, 78, 18, '#FFB877'); g.kutu(-20, -46, 40, 28, 8, '#FFFFFF'); g.kutu(-26, -28, 52, 12, 5, '#F2A05C'); g.kalp(0, 20, 20, '#FFFFFF')


def doktor(g):
    g.kutu(-44, -46, 88, 104, 16, '#FFFFFF'); g.kutu(-44, -46, 88, 104, 16, '#8FB8F2', .35); g.kutu(-22, -58, 44, 22, 9, '#6FA8E8'); g.kutu(-7, -18, 14, 44, 4, '#F0606E'); g.kutu(-22, -3, 44, 14, 4, '#F0606E')


def kasik(g):
    g.kutu(-52, 0, 104, 46, 40, '#FF9F6B'); g.kutu(-58, -6, 116, 15, 7, '#FFC7A3'); [g.el(x, -12, 14, 11, r_) for x, r_ in ((-28, '#FFD66B'), (0, '#8FD07C'), (26, '#FF8FA8'))]; g.c.save(); g.c.rotate(.6); g.kutu(-6, -74, 10, 58, 5, '#B9B4C5'); g.el(-1, -76, 13, 17, '#D9D3E2'); g.c.restore()


ik('biberon', biberon); ik('anne_sutu', damla); ik('bez', bez); ik('banyo', banyo); ik('bakim', krem); ik('ilac', doktor); ik('ek_gida', kasik)
ik('uyku', lambda g: (ay(g, 6, 2, 56), g.yildiz(34, -34, 12, '#FFD66B'), g.yildiz(50, -4, 7, '#FFD66B')))
ik('ses', lambda g: (g.kutu(-20, -58, 40, 72, 20, '#A98BE0'), g.yay(0, -6, 38, .02*PI, .98*PI, '#C9B3F2', 9), g.cizgi([(0, 34), (0, 54)], '#C9B3F2', 9), g.cizgi([(-22, 56), (22, 56)], '#C9B3F2', 9)))
ik('foto', lambda g: (g.kutu(-24, -46, 48, 26, 10, '#5FBFA8'), g.kutu(-60, -34, 120, 86, 24, '#7CD3BD'), g.el(0, 9, 30, 30, '#FFFFFF'), g.el(0, 9, 20, 20, '#4FA892'), g.el(-7, 2, 6, 6, '#FFFFFF'), g.el(42, -16, 6, 6, '#FFFFFF')))
# Android ve iOS simgeleri
for d, n in (('mdpi', 48), ('hdpi', 72), ('xhdpi', 96), ('xxhdpi', 144), ('xxxhdpi', 192)):
    k = f'{APP}/android/app/src/main/res/mipmap-{d}'; os.makedirs(k, exist_ok=True); simge(n).write_to_png(k+'/ic_launcher.png'); simge(int(n*2.25), True, .235).write_to_png(k+'/ic_launcher_foreground.png')
    m = f'{APP}/android/app/src/main/res/drawable-{d}'; os.makedirs(m, exist_ok=True); s, c, g = yeni(n//2); kk = n/4
    c.translate(kk, kk*1.02); kalpyol(c, kk*.92); g.renk('#ffffff'); c.fill(); s.write_to_png(m+'/ic_bildirim.png')
    simge(n*3, True, .46).write_to_png(m+'/acilis.png')
import json, subprocess
ico = f'{APP}/ios/Runner/Assets.xcassets/AppIcon.appiconset'
for im in json.load(open(ico+'/Contents.json'))['images']:
    if 'filename' in im:
        n = round(float(im['size'].split('x')[0])*int(im['scale'][0])); s = simge(n); s.write_to_png('/tmp/i.png'); subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', '/tmp/i.png', '-pix_fmt', 'rgb24', '-update', '1', f"{ico}/{im['filename']}"], check=True)
for k, n in (('', 160), ('@2x', 320), ('@3x', 480)): simge(n, True, .46).write_to_png(f'{APP}/ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage{k}.png')
