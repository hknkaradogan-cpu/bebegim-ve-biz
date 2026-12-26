"""Bebeğim ve Biz – özgün çocuk videoları. Görüntü ve müzik tamamen bu kodla üretilir.
Kullanım: python3 video.py <çıktı> [id ...]   |   python3 video.py --kapak <çıktı>"""
import json, math, os, random, subprocess, sys, tempfile
from multiprocessing import Pool
import cairocffi as cairo
import numpy as np
import ses
from cizim import *

W, H, FPS = 1280, 720, 24
R_ = random.Random


def yum(x):
    x = max(0, min(1, x)); return x*x*(3-2*x)


def zip_(x):  # yaylı giriş
    if x <= 0: return 0
    if x >= 1: return 1
    return 1-math.exp(-6*x)*math.cos(9*x)


_on = {}


def sabit(g, ad, fn):
    """Değişmeyen arka planı bir kez çizer."""
    if ad not in _on:
        s = cairo.ImageSurface(cairo.FORMAT_RGB24, W, H); fn(C(cairo.Context(s))); _on[ad] = s
    g.c.set_source_surface(_on[ad], 0, 0); g.c.paint()


def zemin(g, ust, alt):
    sabit(g, ust+alt, lambda q: dogrusal(q.c, W, H, ust, alt))


def cayir(g, t, ust='#BDE8FF', alt='#F3FCFF', c1='#A9DE8E', c2='#8FD07C', gunes=True):
    def f(q):
        dogrusal(q.c, W, H, ust, alt); tepe(q, W, H, 520, c1, .4); tepe(q, W, H, 585, c2, 2.2, .006, 24)
    sabit(g, 'cayir'+ust+c1, f)
    if gunes:
        for i in range(12):
            a = i*PI/6+t*.15
            g.cizgi([(1130+78*math.cos(a), 110+78*math.sin(a)), (1130+100*math.cos(a), 110+100*math.sin(a))], '#FFD66B', 9)
        g.el(1130, 110, 62, 62, '#FFE08A'); yuz(g, 1130, 104, .62, 0, ara=26); agiz(g, 1130, 122, .6)
    for i, (y, k, v) in enumerate(((90, .8, 9), (170, .55, 14), (60, .5, 6))):
        g.bulut((i*470+t*v) % (W+260)-130, y, k)


def etiket(g, s, x, y, boy=64, renk=MUR, z=1., arka='#ffffff'):
    if z <= 0: return
    c = g.c; c.save(); c.translate(x, y); c.scale(z, z)
    c.select_font_face('Baloo 2', cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD); c.set_font_size(boy)
    w = c.text_extents(s)[4]+boy*1.1; h = boy*1.5
    g.kutu(-w/2, -h/2+6, w, h, h/2, '#6A4A6A', .12); g.kutu(-w/2, -h/2, w, h, h/2, arka); g.yazi(s, 0, 0, boy, renk); c.restore()


def konfeti(g, t, seed, x=W/2, y=H/2, sure=1.4, n=26):
    if not 0 < t < sure: return
    r = R_(seed)
    for _ in range(n):
        a = r.uniform(0, 2*PI); v = r.uniform(180, 560)
        X = x+v*t*math.cos(a); Y = y+v*t*math.sin(a)+260*t*t
        rk = r.choice(('#FF8FA8', '#FFD66B', '#8FD3F2', '#B79BE8', '#8FD9B6')); al = max(0, 1-t/sure)
        r.choice((lambda: g.el(X, Y, 10, 10, rk, al), lambda: g.yildiz(X, Y, 14, rk, t*4, al), lambda: g.kalp(X, Y, 12, rk, al)))()


BASLIK = 2.6


def giris(g, t, ad):
    """Her videonun açılış yazısı"""
    if t < BASLIK:
        a = yum(t/.35)*yum((BASLIK-t)/.4)
        g.c.push_group(); g.kutu(0, 0, W, H, 1, '#FFF4F7', .0); etiket(g, ad, W/2, H/2-14, 84, '#D9527A', zip_(t/.8)); g.kalp(W/2, H/2+98, 24*(1+.12*math.sin(t*6)), '#FF8FA8')
        g.c.pop_group_to_source(); g.c.paint_with_alpha(a)


# -------- kart şablonu
def kartlar(ad, ogeler, ciz, arka, per=5.2, alt=None):
    """ogeler: (yazı, renk) listesi. ciz(g, i, x, y, k, t)"""
    D = BASLIK+per*len(ogeler)+1.2

    def kare(g, t, D=D):
        arka(g, t)
        u = t-BASLIK
        if 0 <= u < per*len(ogeler):
            i = int(u//per); v = u-i*per
            z = zip_(v/.9)*(1-yum((v-per+.35)/.35))
            hop = 14*abs(math.sin(v*3.1)) if v > 1 else 0
            konfeti(g, v-.15, i*7+3, W/2, 300, 1.3, 18)
            g.c.save(); g.c.translate(W/2, 300-hop); g.c.scale(max(z, .001), max(z, .001)); ciz(g, i, 0, 0, 1.55, t); g.c.restore()
            etiket(g, ogeler[i][0], W/2, 622, 78, ogeler[i][1], zip_((v-.7)/.8)*(1-yum((v-per+.3)/.3)))
            for j in range(len(ogeler)):
                g.el(W/2+(j-(len(ogeler)-1)/2)*30, 696, 7 if j != i else 10, 7 if j != i else 10, '#ffffff' if j != i else '#FF7F9E', .9)
        giris(g, t, ad)
    return D, kare, [BASLIK+i*per+.05 for i in range(len(ogeler))]


V = []


def vid(id, ad, kat, ay, acik, kur, muz, kapak=5.4, efekt='pop'):
    V.append(dict(id=id, ad=ad, kat=kat, ay=max(ay, 24), acik=acik, kur=kur, muz=muz, kapak=kapak, efekt=efekt))


M = lambda *a, **k: (lambda D: ses.klasik(*a, hedef=D+8, **k))
O = lambda *a, **k: (lambda D: ses.ozgun(*a, hedef=D+8, **k))
nese1 = O(201, 60, 'major', ('C F G C', 'F C F G'), 104, 4, ['kalimba', 'celesta'])
nese2 = O(211, 62, 'major', ('D G A D', 'G D G A'), 112, 4, ['kalimba', 'kutu'])
nese3 = O(223, 65, 'major', ('F C Bb C', 'Bb F Gm C'), 100, 4, ['celesta', 'kalimba'])
sakin1 = O(233, 60, 'major', ('C Am F G', 'F C F G'), 64, 4, ['kutu', 'celesta'])
sakin2 = O(241, 57, 'lidya', ('A B A E', 'F#m B A A'), 58, 3, ['celesta', 'arp'], islak=.4)
oy, og = 'oyun', 'ogren'

# ---------------- ÖĞRENME
hl = lambda L: [(a, MUR) for a in L]
CIF = ['İnek', 'Koyun', 'Keçi', 'Eşek', 'Kedi', 'Köpek', 'Civciv', 'Ördek']
ORM = ['Ayı', 'Tilki', 'Tavşan', 'Baykuş', 'Kirpi', 'Sincap']
VAH = ['Aslan', 'Fil', 'Maymun', 'Panda', 'Kaplan', 'Koala', 'Zebra', 'Zürafa', 'Penguen']
hc = lambda L: (lambda g, i, x, y, k, t: hayvan(g, L[i], x, y-10, k*.98, t, 'acik' if (t % 1.2) < .5 else 'gul', el=1))
vid('v01', 'Çiftlik Hayvanları', og, 12, 'Sekiz çiftlik hayvanını ve adlarını tanıyalım. Birlikte seslerini taklit edin.', lambda: kartlar('Çiftlik Hayvanları', hl(CIF), hc(CIF), cayir), M('ciftlik', 'kalimba', oct_=0, eslik='kalimba'))
orman = lambda g, t: cayir(g, t, '#CDEFD9', '#F5FFF3', '#86C78A', '#6DB57A', False)
vid('v02', 'Ormandaki Dostlar', og, 12, 'Ayı, tilki, tavşan, baykuş, kirpi ve sincap.', lambda: kartlar('Ormandaki Dostlar', hl(ORM), hc(ORM), orman, 5.8), nese3)
sav = lambda g, t: cayir(g, t, '#FFE3B8', '#FFF8E8', '#F2CE7E', '#E8BB62')
vid('v03', 'Uzak Diyarların Hayvanları', og, 12, 'Aslandan penguene dokuz sevimli hayvan.', lambda: kartlar('Uzak Diyarların Hayvanları', hl(VAH), hc(VAH), sav), nese1)


def su(g, t, yuk=True):
    def f(q):
        dogrusal(q.c, W, H, '#8EDCF5', '#3E8FCB'); tepe(q, W, H, 640, '#F6E2B0', .6, .006, 18)
        for x, h_, r in ((90, 150, '#5DBB9A'), (150, 100, '#74CFAA'), (1130, 130, '#5DBB9A'), (1200, 180, '#74CFAA')):
            q.egri([(x, 690), (x-24, 690-h_*.4), (x+26, 690-h_*.7), (x, 690-h_)], r, 20)
    sabit(g, 'su', f)
    for i in range(4):
        g.c.save(); a = .10+.05*math.sin(t*.8+i); g.cok([(170+i*270, -10), (300+i*270, -10), (180+i*270+60*math.sin(t*.3+i), 640), (0+i*270+60*math.sin(t*.3+i), 640)], '#ffffff', a); g.c.restore()
    if yuk:
        r = R_(5)
        for i in range(22):
            x = r.uniform(0, W); s = r.uniform(4, 13); y = H-((t*r.uniform(40, 90)+r.uniform(0, 800)) % 800)
            g.el(x+9*math.sin(t*2+i), y, s, s, None, .75, hat='#ffffff', kal=2.4)


DEN = ['Balık', 'Ahtapot', 'Balina', 'Yengeç', 'Denizyıldızı', 'Kaplumbağa', 'Denizanası', 'Yunus']
vid('v04', 'Denizin Altında', og, 12, 'Deniz canlılarını tanıyalım.', lambda: kartlar('Denizin Altında', hl(DEN), lambda g, i, x, y, k, t: deniz(g, DEN[i], x, y, k*1.08, t), su), O(251, 62, 'major', ('D Bm G A', 'G D G A'), 84, 3, ['celesta', 'arp']))
MEY = ['Elma', 'Muz', 'Portakal', 'Çilek', 'Üzüm', 'Karpuz', 'Armut', 'Kiraz', 'Limon']
SEB = ['Havuç', 'Domates', 'Patlıcan', 'Mısır', 'Brokoli', 'Biber', 'Bezelye']


def desen(u, a, d):
    def f(g, t):
        def q(z):
            dogrusal(z.c, W, H, u, a)
        sabit(g, 'desen'+u+a, q)
        for i in range(9):
            for j in range(5):
                x = i*170+(85 if j % 2 else 0)-30+(t*12 % 170); g.el(x, j*170+30, 24, 24, d, .55)
    return f


vid('v05', 'Meyveler', og, 12, 'Dokuz meyvenin adı ve rengi. Mutfaktaki meyveyle eşleştirin.', lambda: kartlar('Meyveler', hl(MEY), lambda g, i, x, y, k, t: yiyecek(g, MEY[i], x, y, k*1.25, t), desen('#FFF0D9', '#FFE3E8', '#ffffff')), nese2)
vid('v06', 'Sebzeler', og, 12, 'Yedi renkli sebze. Ek gıda döneminde sofrada tekrar edin.', lambda: kartlar('Sebzeler', hl(SEB), lambda g, i, x, y, k, t: yiyecek(g, SEB[i], x, y, k*1.25, t), desen('#E6F8E3', '#FFF9DB', '#ffffff')), nese3)
TAS = ['Araba', 'Otobüs', 'Tren', 'Uçak', 'Gemi', 'Roket', 'Traktör', 'Bisiklet', 'İtfaiye']


def tasitlar():
    per = 5.6; ad = 'Taşıtlar'; D = BASLIK+per*len(TAS)+1

    def kare(g, t):
        u = t-BASLIK; i = max(0, min(len(TAS)-1, int(u//per))); v = u-i*per; n = TAS[i]
        if n == 'Gemi':
            zemin(g, '#BDE8FF', '#F3FCFF'); g.bulut((t*10) % 1500-100, 110, .8)
            for j in range(3):
                tepe(g, W, H, 470+j*44, ('#7CC4EE', '#5FAEE0', '#4A9AD2')[j], t*(1.1+j*.3)+j*2, .009, 14) if j == 0 else None
        elif n in ('Uçak',):
            zemin(g, '#9EDBFF', '#EAF8FF'); [g.bulut((j*330-t*70) % (W+300)-150, 120+j*140 % 520, .7+.2*(j % 3)) for j in range(6)]
        elif n == 'Roket':
            zemin(g, '#3B3A7A', '#7A62B8'); r = R_(4)
            for _ in range(60):
                g.yildiz(r.uniform(0, W), (r.uniform(0, H)+t*50) % H, r.uniform(3, 9), '#FFF3C4', a=.5+.5*math.sin(t*3+r.uniform(0, 6)))
        else:
            cayir(g, t)
            if n == 'Tren':
                g.kutu(-10, 540, W+20, 14, 2, '#8A7A9A'); [g.kutu((j*70-t*160) % (W+70)-70, 548, 40, 16, 4, '#B08A6A') for j in range(20)]
            else:
                g.kutu(-10, 500, W+20, 120, 2, '#8C879B'); [g.kutu((j*160-t*230) % (W+160)-160, 555, 84, 10, 5, '#ffffff', .9) for j in range(10)]
        if u >= 0 and u < per*len(TAS):
            x = W/2-(1-yum(v/1.3))*950+yum((v-per+1)/1)*1000
            y = {'Gemi': 380+10*math.sin(t*2), 'Uçak': 310+16*math.sin(t*1.7), 'Roket': 320, 'Tren': 432}.get(n, 436)
            tasit(g, n, x, y, 1.6 if n != 'Roket' else 1.75, t)
        if n == 'Gemi':
            for j in (1, 2): tepe(g, W, H, 470+j*30, ('', '#5FAEE0', '#4A9AD2')[j], t*(1.1+j*.3)+j*2, .009, 14)
        if u >= 0: etiket(g, n, W/2, 650, 72, MUR, zip_((v-1)/.7)*(1-yum((v-per+.5)/.4)))
        giris(g, t, ad)
    return D, kare, [BASLIK+i*per+.9 for i in range(len(TAS))]


vid('v07', 'Taşıtlar', og, 12, 'Arabadan rokete dokuz taşıt yola çıkıyor.', tasitlar, nese1, 15.8)

REN = [('Kırmızı', '#F0505A'), ('Sarı', '#F7C52E'), ('Mavi', '#4A90E2'), ('Yeşil', '#4FB866'), ('Turuncu', '#FF8E3C'), ('Mor', '#9B6BD1'), ('Pembe', '#FF7FA8'), ('Kahverengi', '#9A6A48'), ('Beyaz', '#A59DB5'), ('Siyah', '#3D3748')]


def renkler():
    per = 5; D = BASLIK+per*len(REN)+1

    def kare(g, t):
        u = t-BASLIK; i = max(0, min(len(REN)-1, int(u//per))); v = u-i*per; ad, r = REN[i]
        bk = karis(r if ad != 'Beyaz' else '#C9C2D8', '#ffffff', .72 if ad != 'Siyah' else .62); zemin(g, bk, karis(bk, '#ffffff', .5)); rr = '#FFFFFF' if ad == 'Beyaz' else r
        if u >= 0:
            for j in range(5):
                z = zip_((v-.15*j)/.8)*(1-yum((v-per+.4)/.35)); x = 170+j*235; y = 300+22*math.sin(t*2+j); q = (i+j) % 5
                g.c.save(); g.c.translate(x, y); g.c.scale(max(z, .001), max(z, .001))
                [lambda: balon(g, 0, 0, 1.35, rr, t+j), lambda: g.yildiz(0, 0, 92, rr, .15*math.sin(t*2)), lambda: g.kalp(0, 0, 84, rr), lambda: g.el(0, 0, 84, 84, rr), lambda: cicek(g, 0, -10, 2.4, rr, t, 60)][q]()
                g.c.restore()
            etiket(g, ad, W/2, 602, 92, r, zip_((v-.6)/.8)*(1-yum((v-per+.35)/.3)))
        giris(g, t, 'Renkler')
    return D, kare, [BASLIK+i*per+.05 for i in range(len(REN))]


vid('v08', 'Renkler', og, 12, 'On temel renk; her renkte balon, yıldız, kalp, top ve çiçek.', renkler, nese2)


def sekiller():
    L = [('Daire', '#FF8FA8'), ('Kare', '#6FA8E8'), ('Üçgen', '#6CC18A'), ('Dikdörtgen', '#FFA64D'), ('Yıldız', '#F7C52E'), ('Kalp', '#F0606E'), ('Oval', '#B79BE8')]

    def ciz(g, i, x, y, k, t):
        c = g.c; c.save(); c.rotate(.09*math.sin(t*1.8)); r = L[i][1]
        [lambda: g.el(0, 0, 160, 160, r), lambda: g.kutu(-145, -145, 290, 290, 34, r), lambda: g.cok([(0, -140), (160, 130), (-160, 130)], r, 1, 36),
         lambda: g.kutu(-205, -115, 410, 230, 34, r), lambda: g.yildiz(0, 10, 172, r), lambda: g.kalp(0, 0, 170, r), lambda: g.el(0, 0, 205, 135, r)][i]()
        yy = 26 if i == 2 else 0; yuz(g, 0, yy-6, 1.35, 1. if t % 3 < .13 else 0); agiz(g, 0, yy+32, 1.35, 'acik' if t % 1.6 < .7 else 'gul'); c.restore()
    return kartlar('Şekiller', L, ciz, desen('#EAF3FF', '#F6EEFF', '#ffffff'), 5.8)


vid('v09', 'Şekiller', og, 18, 'Yedi temel şekil gülümsüyor. Evde benzerlerini arayın.', sekiller, nese3)


def say(ad, b, s, cizer, arka):
    per = 6.4; n = s-b+1; D = BASLIK+per*n+1; AD = 'Sıfır Bir İki Üç Dört Beş Altı Yedi Sekiz Dokuz On'.split(); ef = []
    for i in range(n):
        for j in range(b+i): ef.append((BASLIK+i*per+.6+j*.34, j))

    def kare(g, t):
        arka(g, t); u = t-BASLIK
        if 0 <= u < per*n:
            i = int(u//per); v = u-i*per; k = b+i; cik = 1-yum((v-per+.4)/.35)
            r = ('#E8527A', '#4A90E2', '#4FB866', '#FF8E3C', '#9B6BD1')[k % 5]
            z = zip_(v/.7)*cik
            if z > 0:
                g.c.save(); g.c.translate(215, 320); g.c.scale(max(z, .001), max(z, .001)); g.yazi(str(k), 0, 0, 380 if k < 10 else 300, r, dis='#ffffff'); g.c.restore()
            sut = min(k, 3 if k <= 6 else 4 if k <= 8 else 5); sat = math.ceil(k/sut)
            for j in range(k):
                zz = zip_((v-.6-j*.34)/.6)*cik
                if zz <= 0: continue
                a, bb = j % sut, j//sut; son = k-bb*sut if bb == sat-1 else sut
                x = 830+(a-(son-1)/2)*(200 if sut <= 4 else 162); y = 310+(bb-(sat-1)/2)*215
                g.c.save(); g.c.translate(x, y-12*abs(math.sin(t*3+j))); g.c.scale(zz, zz); cizer(g, k, j, t); g.c.restore()
            etiket(g, AD[k], W/2-425+0, 610, 74, r, zip_((v-.4)/.7)*cik)
        giris(g, t, ad)
    return D, kare, ef


vid('v10', '1’den 5’e Sayalım', og, 18, 'Her sayıda bir hayvan ekleniyor. Parmaklarınızla birlikte sayın.', lambda: say('1’den 5’e Sayalım', 1, 5, lambda g, k, j, t: hayvan(g, ('', 'Tavşan', 'Kedi', 'Civciv', 'Ayı', 'Panda')[k], 0, -10, .68, t+j, 'gul'), cayir), nese1, 27, 'say')
vid('v11', '6’dan 10’a Sayalım', og, 24, 'Meyvelerle altıdan ona kadar sayıyoruz.', lambda: say('6’dan 10’a Sayalım', 6, 10, lambda g, k, j, t: yiyecek(g, ('Elma', 'Çilek', 'Portakal', 'Armut', 'Domates')[k-6], 0, 0, .68, t+j), desen('#FFF6D9', '#FFE9EE', '#ffffff')), nese2, 26, 'say')
HRF = [('A', 'Aslan'), ('B', 'Balık'), ('C', 'Civciv'), ('Ç', 'Çilek'), ('D', 'Domates'), ('E', 'Elma'), ('F', 'Fil'), ('G', 'Gemi'), ('H', 'Havuç'), ('İ', 'İnek'), ('K', 'Kedi'), ('L', 'Limon'), ('M', 'Muz'), ('O', 'Otobüs'), ('Ö', 'Ördek'), ('P', 'Panda'), ('R', 'Roket'), ('S', 'Sincap'), ('T', 'Tavşan'), ('U', 'Uçak'), ('Ü', 'Üzüm'), ('Y', 'Yunus'), ('Z', 'Zebra')]


def nesne(g, ad, k, t, ag='gul'):
    if ad in HAY: hayvan(g, ad, 0, -12*k, k*.95, t, ag, el=1)
    elif ad in DEN: deniz(g, ad, 0, 0, k, t)
    elif ad in TAS: tasit(g, ad, 0, 0, k*.92, t)
    else: yiyecek(g, ad, 0, 0, k*1.12, t)


def harfler():
    per = 3.7; D = BASLIK+per*len(HRF)+1

    def kare(g, t):
        desen('#EEF1FF', '#FFF0F6', '#ffffff')(g, t); u = t-BASLIK
        if 0 <= u < per*len(HRF):
            i = int(u//per); v = u-i*per; cik = 1-yum((v-per+.3)/.28); h, ad = HRF[i]; r = ('#E8527A', '#4A90E2', '#4FB866', '#FF8E3C', '#9B6BD1')[i % 5]
            for x, y, d, f in ((340, 320, 0, lambda: g.yazi(h, 0, 0, 400, r, dis='#ffffff')), (880, 300, .35, lambda: nesne(g, ad, 1.45, t))):
                z = zip_((v-d)/.7)*cik
                if z > 0: g.c.save(); g.c.translate(x, y); g.c.scale(z, z); f(); g.c.restore()
            etiket(g, ad, W/2, 630, 76, r, zip_((v-.7)/.6)*cik)
        giris(g, t, 'Harfler ve Kelimeler')
    return D, kare, [BASLIK+i*per+.05 for i in range(len(HRF))]


vid('v12', 'Harfler ve Kelimeler', og, 30, '23 harf ve her harfle başlayan bir kelime.', harfler, nese3, 38)
DUY = [('Mutlu', 'gul', '#FFD66B'), ('Üzgün', 'uzgun', '#8FB8E8'), ('Şaşkın', 'saskin', '#FFB26B'), ('Uykulu', 'uyku', '#B7A6E8'), ('Neşeli', 'acik', '#8FD9B6')]


def duygular():
    def ciz(g, i, x, y, k, t):
        _, a, r = DUY[i]; g.el(0, 10, 226, 226, '#ffffff', .75); insan(g, 0, 0, 1.75, tip='cocuk' if i % 2 else 'bebek', kiyafet=r, t=t, ag=a, sac='#6B4636')
        if i == 1: f = (t*.6) % 1; g.el(-62, 40+f*70, 10, 14, '#6FC3FF', 1-f)
        if i == 3: [g.yazi('z', 150+q*34, -110-q*40+6*math.sin(t*2+q), 40+q*16, '#7A6AB8') for q in range(3)]
        if i == 4: [g.yildiz(230*math.cos(q*PI/3+t), 10+230*math.sin(q*PI/3+t), 20, '#FFD66B') for q in range(6)]
    return kartlar('Duygularım', [(d[0], MUR) for d in DUY], ciz, lambda g, t: desen('#FFF1E6', '#F1ECFF', '#ffffff')(g, t), 8)


vid('v13', 'Duygularım', og, 18, 'Mutlu, üzgün, şaşkın, uykulu ve neşeli yüzler. Aynada birlikte deneyin.', duygular, O(263, 60, 'major', ('C G Am F', 'F G C G'), 80, 4, ['celesta', 'kalimba']))


def zitlar():
    L = [('Büyük – Küçük',), ('Yukarı – Aşağı',), ('Hızlı – Yavaş',), ('Gece – Gündüz',), ('Açık – Kapalı',), ('Çok – Az',)]; per = 8.4; D = BASLIK+per*len(L)+1

    def kare(g, t):
        u = t-BASLIK; i = max(0, min(5, int(u//per))); v = u-i*per
        if i == 3:
            zemin(g, '#BDE8FF', '#F3FCFF'); g.kutu(0, 0, W/2, H, 0, '#34386E'); r = R_(2)
            for _ in range(26): g.yildiz(r.uniform(20, 620), r.uniform(20, 480), r.uniform(4, 10), '#FFF3C4', a=.6+.4*math.sin(t*2+r.uniform(0, 6)))
            ay(g, 330, 270, 110); g.el(950, 270, 105, 105, '#FFD66B')
            for q in range(12): a = q*PI/6+t*.3; g.cizgi([(950+128*math.cos(a), 270+128*math.sin(a)), (950+160*math.cos(a), 270+160*math.sin(a))], '#FFD66B', 14)
            yuz(g, 950, 262, 1.1); agiz(g, 950, 294, 1.1)
        else:
            cayir(g, t, gunes=False) if i in (0, 2) else desen('#EAF7FF', '#FFF3E9', '#ffffff')(g, t)
        if u >= 0:
            if i == 0: hayvan(g, 'Fil', 400, 300, 1.7*zip_(v/.8), t); hayvan(g, 'Civciv', 900, 470, .55*zip_((v-1.2)/.8), t, 'acik')
            if i == 1: balon(g, 380, 420-260*(.5-.5*math.cos(t*1.2)), 1.3, '#FF8FA8', t); balon(g, 900, 160+260*(.5-.5*math.cos(t*1.2)), 1.3, '#6FA8E8', t); g.cok([(560, 330), (640, 210), (720, 330)], '#8FD9B6', 1, 14); g.cok([(560, 370), (640, 490), (720, 370)], '#FFB26B', 1, 14)
            if i == 2: tasit(g, 'Araba', (t*520) % 1700-200, 330, .95, t*2); deniz(g, 'Kaplumbağa', 240+v*52, 500, .85, t*.8)
            if i == 4:
                ac = yum((math.sin(t*1.1)+.4)/.8)
                for x, a in ((380, 1-ac), (900, ac)): g.kutu(x-110, 270, 220, 170, 22, '#FFB26B'); hayvan(g, 'Tavşan', x, 300-120*a, .62, t) if a > .1 else None; g.kutu(x-110, 300, 220, 170, 22, '#F79A4B'); g.c.save(); g.c.translate(x-116, 296); g.c.rotate(-1.9*a); g.kutu(0, -26, 232, 36, 14, '#E8803A'); g.c.restore()
            if i == 5:
                [yiyecek(g, 'Elma', 210+(j % 4)*115, 190+(j//4)*130, .5*zip_((v-j*.1)/.6), t+j) for j in range(12)]; yiyecek(g, 'Elma', 960, 320, .6*zip_((v-1.6)/.6), t)
            etiket(g, L[i][0], W/2, 636, 74, '#D9527A', zip_((v-.8)/.8)*(1-yum((v-per+.35)/.3)))
        giris(g, t, 'Zıt Kavramlar')
    return D, kare, [BASLIK+i*per+.05 for i in range(6)]


vid('v14', 'Zıt Kavramlar', og, 24, 'Büyük–küçük, yukarı–aşağı, hızlı–yavaş ve daha fazlası.', zitlar, nese1)


def mevsim():
    L = [('İlkbahar', '#4FB866'), ('Yaz', '#F2A92E'), ('Sonbahar', '#E8803A'), ('Kış', '#4A90E2')]; per = 13; D = BASLIK+per*4+1
    P = [('#BDE8FF', '#F6FFF3', '#A9DE8E', '#8FD07C'), ('#9EDBFF', '#FFF9DB', '#F6E2B0', '#F0D594'), ('#FFDDB8', '#FFF6E8', '#E8B868', '#DBA04E'), ('#C9DDF2', '#F4F9FF', '#FFFFFF', '#EAF2FB')]

    def kare(g, t):
        u = t-BASLIK; i = max(0, min(3, int(u//per))); v = u-i*per; cayir(g, t, *P[i], gunes=i in (0, 1)); r = R_(9)
        g.kutu(236, 330, 46, 230, 18, '#9A6A48')
        for q, (dx, dy, rr) in enumerate(((-90, 0, 74), (90, 0, 74), (-46, -80, 82), (56, -84, 82), (0, -10, 88))): g.el(259+dx+3*math.sin(t+q), 300+dy, rr, rr, ('#9ADB8E', '#5DB865', '#F2A04A', '#F7FBFF')[i])
        if i == 0: [g.el(259+r.uniform(-140, 140), 270+r.uniform(-120, 70), 12, 12, '#FFB3CC') for _ in range(24)]; [cicek(g, 480+j*130, 560, 1.1, ('#FF8FA8', '#B79BE8', '#FFB26B')[j % 3], t+j) for j in range(6)]; [kelebek(g, 640+260*math.sin(t*.5+j*2), 280+70*math.sin(t*.9+j), .8, ('#FF8FA8', '#8FB8F2')[j], t, .2) for j in range(2)]; hayvan(g, 'Tavşan', 850, 380, 1.05, t, 'acik')
        if i == 1: g.el(820, 640, 330, 60, '#7CC4EE', .9); hayvan(g, 'Penguen', 850, 390, 1.05, t, 'acik', el=1); g.kutu(1040, 300, 12, 270, 5, '#E9E4EE'); g.c.save(); g.c.new_path(); g.c.arc(1046, 310, 140, PI, 2*PI); g.c.close_path(); g.renk('#FF7A8A'); g.c.fill(); g.c.restore()
        if i == 2:
            for j in range(26): x = r.uniform(0, W); f = (t*r.uniform(.12, .22)+r.random()) % 1; g.el(x+50*math.sin(t+j), f*760-20, 15, 8, r.choice(('#E8803A', '#F2B84B', '#D9603A')), aci=t*2+j)
            hayvan(g, 'Kirpi', 850, 390, 1.1, t)
        if i == 3:
            for j in range(70): x = r.uniform(0, W); f = (t*r.uniform(.08, .16)+r.random()) % 1; s = r.uniform(4, 9); g.el(x+30*math.sin(t*.8+j), f*760-20, s, s, '#ffffff')
            g.el(850, 510, 105, 100, '#ffffff'); g.el(850, 375, 78, 74, '#ffffff'); g.el(850, 300, 56, 54, '#ffffff'); yuz(g, 850, 290, .7, 0, ara=28); g.cok([(846, 300), (846, 312), (890, 308)], '#FF9040', 1, 5); g.kutu(800, 336, 100, 22, 11, '#F0606E'); g.kutu(802, 216, 96, 42, 10, '#5B4A7A'); g.kutu(784, 250, 132, 13, 6, '#5B4A7A'); [g.el(850, y, 6, 6, '#5B4A5E') for y in (380, 408, 480)]
        if u >= 0: etiket(g, L[i][0], W/2, 652, 74, L[i][1], zip_((v-.8)/.8)*(1-yum((v-per+.35)/.3)))
        giris(g, t, 'Dört Mevsim')
    return D, kare, [BASLIK+i*per+.05 for i in range(4)]


vid('v15', 'Dört Mevsim', og, 24, 'Bir ağaç dört mevsimde nasıl değişir?', mevsim, sakin1, 8)


def vucut():
    L = [('Gözlerim', 26, 0), ('Burnum', 0, 25), ('Ağzım', 0, 42), ('Kulaklarım', 78, 8), ('Saçım', 0, -62), ('Yanaklarım', 46, 26)]; per = 7.6; D = BASLIK+per*len(L)+1

    def kare(g, t):
        desen('#E9FBF4', '#FFF2F5', '#ffffff')(g, t); u = t-BASLIK; i = max(0, min(5, int(u//per))); v = u-i*per; k = 2.9
        insan(g, W/2, 290, k, tip='cocuk', sac='#6B4636', t=t, kiyafet='#8FD3C1', ag='acik' if i == 2 and t % 1 < .5 else 'gul'); g.el(W/2, 290+22*k, 7*k, 5*k, '#F2B79A')
        if u >= 0:
            n, dx, dy = L[i]; pul = 1+.12*math.sin(t*6); a = yum((v-.5)/.4)*(1-yum((v-per+.4)/.3))
            for sx in ((-1, 1) if dx else (1,)): g.el(W/2+sx*dx*k, 290+dy*k, (21 if dx else 26)*k*pul*(1.5 if i == 4 else 1), 19*k*pul, None, a, hat='#FF5C8A', kal=9)
            etiket(g, n, W/2, 640, 76, '#D9527A', zip_((v-.6)/.8)*(1-yum((v-per+.35)/.3)))
        giris(g, t, 'Yüzümü Tanıyorum')
    return D, kare, [BASLIK+i*per+.05 for i in range(6)]


vid('v16', 'Yüzümü Tanıyorum', og, 12, 'Göz, burun, ağız, kulak, saç ve yanak. Kendi yüzünüzde gösterin.', vucut, nese2)

# ---------------- OYUN VE EĞLENCE


def ceee():
    L = ['Ayı', 'Kedi', 'Panda', 'Tavşan', 'Fil', 'Aslan', 'Koala', 'Köpek']; per = 6.6; D = BASLIK+per*len(L)+1

    def kare(g, t):
        i = max(0, min(7, int((t-BASLIK)//per))); v = t-BASLIK-i*per; cayir(g, t); acik = yum((v-2.6)/.35)*(1-yum((v-per+.7)/.5))
        if t >= BASLIK:
            hayvan(g, L[i], W/2, 330, 1.5+.12*acik*math.sin(t*8)*.3, t, 'acik' if acik > .5 else 'gul', el=acik); r = ('#FF8FA8', '#8FB8F2', '#FFC95C', '#8FD9B6')[i % 4]
            for s in (-1, 1):
                x = W/2+s*(155+acik*430); g.kutu(x-165, 70, 330, 520, 30, r); [g.kutu(x-165+q*66+20, 70, 22, 520, 8, karis(r, '#ffffff', .25)) for q in range(5)]
            g.kutu(90, 40, W-180, 34, 17, '#B98563'); konfeti(g, v-2.7, i, W/2, 320, 1.5, 30)
            etiket(g, 'Neredesin?', W/2, 650, 70, MUR, zip_((v-.5)/.6)*(1-yum((v-2.3)/.3))); etiket(g, 'Ce-ee!', W/2, 650, 96, '#D9527A', zip_((v-2.7)/.7)*(1-yum((v-per+.6)/.3)))
        giris(g, t, 'Ce-ee Oyunu')
    return D, kare, [BASLIK+i*per+2.65 for i in range(8)]


vid('v17', 'Ce-ee Oyunu', oy, 12, 'Perdenin arkasında kim var? Bebeklerin en sevdiği saklambaç.', ceee, nese3, 7.2)


def dans():
    L = ['Panda', 'Kedi', 'Tavşan', 'Ayı', 'Penguen']; D = 62

    def kare(g, t):
        def f(q): dogrusal(q.c, W, H, '#7A62B8', '#E88FB8'); q.el(W/2, 640, 760, 150, '#FFD9E8', .5)
        sabit(g, 'dans', f)
        for i in range(6): a = .5*math.sin(t*1.1+i); x = 110+i*212; g.cok([(x-12, -10), (x+12, -10), (x+400*math.sin(a)+110, 720), (x+400*math.sin(a)-110, 720)], ('#FFE27A', '#8FD3F2', '#FFB3CC')[i % 3], .13)
        b = t*2*PI*112/60/2
        for i, n in enumerate(L):
            x = 160+i*240; z = 30*abs(math.sin(b+i*.0)); g.c.save(); g.c.translate(x, 430-z); g.c.rotate(.16*math.sin(b+i)); hayvan(g, n, 0, 0, .98, t+i, 'acik', el=.5+.5*math.sin(b), bas=.1*math.sin(b)); g.c.restore()
        r = R_(7)
        for i in range(16): y = H-(t*r.uniform(60, 120)+r.uniform(0, 900)) % 900; g.yazi(r.choice('♪♫'), 40+i*82+20*math.sin(t+i), y, 48, '#ffffff', a=.0, font='DejaVu Sans'); g.yildiz(40+i*82+20*math.sin(t+i), y, 13, '#FFF3C4', t+i, .85)
        giris(g, t, 'Dans Zamanı')
    return D, kare, []


vid('v18', 'Dans Zamanı', oy, 12, 'Hayvan dostlarla birlikte ayağa kalkın ve sallanın.', dans, nese2, 12)


def balonlar():
    D = 60; r = R_(11); B = []; ef = []
    for i in range(34):
        t0 = 1.8+i*1.65; x = r.uniform(130, 1150); p = t0+r.uniform(3.2, 5.2); B.append((t0, x, p, r.choice(('#FF8FA8', '#FFC95C', '#8FD3F2', '#B79BE8', '#8FD9B6', '#FF9F6B')), r.uniform(.95, 1.45)))
        if p < D-1: ef.append(p)

    def kare(g, t):
        cayir(g, t)
        for i, (a, x, p, rk, k) in enumerate(B):
            if a < t < p: balon(g, x+22*math.sin(t*1.3+i), 830-(t-a)*150, k, rk, t+i)
            elif p <= t < p+.8:
                q = t-p; y = 830-(p-a)*150; konfeti(g, q+.02, i, x+22*math.sin(p*1.3+i), y, .8, 16)
                if q < .18: g.yildiz(x, y, 90*(q/.18), '#ffffff', a=.8-q*4)
        hayvan(g, 'Ayı', 190, 520, .8, t, 'acik', el=1); hayvan(g, 'Tavşan', 1090, 520, .8, t+1, 'acik', el=1); giris(g, t, 'Pat Pat Balonlar')
    return D, kare, sorted(ef)


vid('v19', 'Pat Pat Balonlar', oy, 12, 'Renkli balonlar uçuyor ve patlıyor. Patlamaları birlikte bekleyin.', balonlar, nese1, 12)


def kovalamaca():
    D = 58

    def kare(g, t):
        cayir(g, t)
        for j in range(8): cicek(g, (j*190-t*120) % (W+190)-95, 590, 1, ('#FF8FA8', '#B79BE8', '#FFC95C')[j % 3], t+j)
        for i, (n, d) in enumerate((('Civciv', 0), ('Civciv', 150), ('Civciv', 290), ('Ördek', 470))):
            x = W+100-((t*0+0)*1)-d if False else 960-d*1.35+40*math.sin(t*.8+i); z = 50*abs(math.sin(t*4.2+i*.6)); k = .62 if n == 'Civciv' else .95; hayvan(g, n, x, (500 if n == 'Civciv' else 440)-z, k, t+i, 'acik', bas=.1*math.sin(t*8+i))
        kelebek(g, 1130+30*math.sin(t*2), 280+60*math.sin(t*1.4), 1.1, '#8FB8F2', t, .3); giris(g, t, 'Civcivlerin Gezintisi')
    return D, kare, []


vid('v20', 'Civcivlerin Gezintisi', oy, 12, 'Anne ördek ve küçükler kelebeğin peşinde.', kovalamaca, M('kuzu', 'kalimba', oct_=0, eslik='kalimba'), 9)


def balik_bak():
    D = 64

    def kare(g, t):
        su(g, t)
        for i, (n, y, v, k) in enumerate((('Balık', 200, 70, .8), ('Yunus', 330, 105, 1), ('Balık', 470, 90, .6), ('Kaplumbağa', 540, 46, .8), ('Balina', 170, 34, 1.15), ('Balık', 380, 120, .5))):
            x = (t*v+i*420) % (W+520)-260; deniz(g, n, x, y+24*math.sin(t*1.1+i), k, t+i)
        deniz(g, 'Denizanası', 1010, 260+70*math.sin(t*.6), .75, t); deniz(g, 'Ahtapot', 210, 540, .7, t); deniz(g, 'Yengeç', 700+240*math.sin(t*.35), 640, .55, t); giris(g, t, 'Akvaryum')
    return D, kare, []


vid('v21', 'Akvaryum', oy, 12, 'Sakin bir deniz altı manzarası.', balik_bak, sakin2, 14)


def tren():
    D = 60; YOL = ['Kedi', 'Ayı', 'Tavşan', 'Panda']

    def kare(g, t):
        cayir(g, t)
        for j in range(5): x = (j*330-t*95) % (W+330)-165; g.kutu(x-9, 400, 18, 110, 8, '#9A6A48'); g.el(x, 370, 54, 62, '#7CCB6E')
        g.kutu(-10, 610, W+20, 14, 2, '#8A7A9A'); [g.kutu((j*70-t*190) % (W+70)-70, 620, 40, 16, 4, '#B08A6A') for j in range(20)]
        X = 150*math.sin(t*.35)-0
        for i, n in enumerate(YOL):
            x = 760-i*215+X; dy = 3*math.sin(t*9+i); hayvan(g, n, x, 445+dy, .62, t+i, 'acik' if (t+i) % 2 < 1 else 'gul', el=1 if (t+i) % 3 < 1.5 else 0); r = ('#6FA8E8', '#FFC24D', '#8FD9B6', '#B79BE8')[i]; g.kutu(x-92, 500+dy, 184, 84, 20, r); g.kutu(x-92, 540+dy, 184, 12, 5, '#fff', .6); g.kutu(x+88, 560, 40, 9, 3, '#5B4A7A'); [(lambda q: None)(0)]
            for q in (-52, 52):
                a = t*5; g.el(x+q, 590, 23, 23, '#4A4354'); g.el(x+q, 590, 12, 12, '#E9E4EE'); g.cizgi([(x+q, 590), (x+q+11*math.cos(a), 590+11*math.sin(a))], '#A9A4B5', 3)
        tasit(g, 'Tren', 1000+X, 528, 1.05, t); giris(g, t, 'Neşeli Tren')
    return D, kare, []


vid('v22', 'Neşeli Tren', oy, 12, 'Çuf çuf! Hayvan yolcularla kırlarda bir gezinti.', tren, M('kopru', 'kalimba', oct_=0, eslik='kalimba'), 9)


def siyahbeyaz():
    D = 66

    def kare(g, t):
        i = int(t//11) % 6; v = t-i*11; g.kutu(0, 0, W, H, 0, '#ffffff'); K = '#1B1722'; c = g.c
        if i == 0: [g.el(W/2, H/2, r_, r_, K if q % 2 == 0 else '#ffffff') for q, r_ in enumerate([330-55*j+22*math.sin(t*1.2) for j in range(6)])]
        if i == 1: [g.kutu((j*160+t*36) % (W+160)-160, 0, 80, H, 0, K) for j in range(9)]
        if i == 2: [g.kutu(x*160+(80 if y % 2 else 0)-80, y*120, 80, 120, 0, K) for x in range(10) for y in range(6)]; g.el(W/2+260*math.sin(t*.8), H/2, 130, 130, '#ffffff'); g.el(W/2+260*math.sin(t*.8), H/2, 95, 95, '#E8364F')
        if i == 3: g.yildiz(W/2, H/2, 250+24*math.sin(t*1.6), K, t*.25); g.yildiz(W/2, H/2, 120, '#ffffff', -t*.25)
        if i == 4: g.el(W/2, H/2, 270, 270, K); g.el(W/2, H/2, 240, 240, '#ffffff'); [g.el(W/2+s*95, H/2-50, 34, 44*(1 if t % 3 > .16 else .1), K) for s in (-1, 1)]; g.yay(W/2, H/2+30, 110, .15*PI, .85*PI, K, 24)
        if i == 5: g.kalp(W/2, H/2, 230*(1+.07*math.sin(t*2.6)), K); g.kalp(W/2, H/2+6, 130*(1+.07*math.sin(t*2.6)), '#ffffff'); g.kalp(W/2, H/2+8, 66*(1+.07*math.sin(t*2.6)), '#E8364F')
        a = max(1-yum(v/.7), yum((v-10.4)/.6)); g.kutu(0, 0, W, H, 0, '#ffffff', a)
    return D, kare, []


vid('v23', 'Siyah Beyaz Şekiller', oy, 12, 'Yüksek karşıtlıklı, ağır hareket eden sade desenler.', siyahbeyaz, sakin2, 6)


def kaleydo():
    D = 60; r = R_(21); P = [(r.uniform(40, 330), r.uniform(0, 6.28), r.uniform(.1, .4)*r.choice((-1, 1)), r.uniform(16, 52), r.choice(('#FF8FA8', '#FFC95C', '#8FD3F2', '#B79BE8', '#8FD9B6')), r.randrange(3)) for _ in range(12)]

    def kare(g, t):
        zemin(g, '#FFF3F7', '#EAF1FF'); c = g.c
        for q in range(8):
            c.save(); c.translate(W/2, H/2); c.rotate(q*PI/4+t*.06)
            for i, (R, a, v, s, rk, tp) in enumerate(P): A = a+t*v; RR = R*1.05+46*math.sin(t*.7+i); x, y = RR*math.cos(A*.5), RR*math.sin(A*.5)*.42; (g.el(x, y, s, s, rk, .82) if tp == 0 else g.kalp(x, y, s*.9, rk, .85) if tp == 1 else g.yildiz(x, y, s, rk, t*.5, .85))
            c.restore()
        g.el(W/2, H/2, 40+6*math.sin(t*2), 40+6*math.sin(t*2), '#ffffff'); giris(g, t, 'Renk Çiçeği')
    return D, kare, []


vid('v24', 'Renk Çiçeği', oy, 12, 'Yavaşça açılıp kapanan renkli desenler.', kaleydo, sakin1, 10)


def bahce():
    D = 60

    def kare(g, t):
        cayir(g, t)
        for j in range(11): z = zip_((t-2-j*.7)/1.2); cicek(g, 70+j*115, 590-(j % 3)*34, (1.2+.3*(j % 2))*max(z, .01), ('#FF8FA8', '#B79BE8', '#FFC95C', '#8FD3F2', '#FF9F6B')[j % 5], t+j, 80) if z > 0 else None
        for i in range(7): kelebek(g, 640+520*math.sin(t*.23*(1+i*.12)+i*1.9), 250+150*math.sin(t*.41+i*2.3), .85+.1*(i % 3), ('#FF8FA8', '#8FB8F2', '#FFC95C', '#B79BE8', '#8FD9B6', '#FF9F6B', '#F7A8D8')[i], t+i, .3*math.sin(t+i))
        hayvan(g, 'Kedi', 1050, 480, .8, t, 'acik', bas=.15*math.sin(t*.8)); giris(g, t, 'Kelebek Bahçesi')
    return D, kare, []


vid('v25', 'Kelebek Bahçesi', oy, 12, 'Çiçekler açıyor, kelebekler uçuyor.', bahce, M('menuet', ('celesta', 'kutu'), oct_=0), 15)


def hazirlik():
    L = [('Banyo zamanı', '#4A90E2'), ('Pijama zamanı', '#9B6BD1'), ('Diş fırçalama', '#4FB866'), ('Kitap zamanı', '#FF8E3C'), ('İyi geceler', '#6A5AC0')]; per = 11; D = BASLIK+per*5+1

    def kare(g, t):
        u = t-BASLIK; i = max(0, min(4, int(u//per))); v = u-i*per
        zemin(g, *(('#D9F3FF', '#F3FCFF'), ('#EFE6FF', '#FFF3FA'), ('#DFF7EC', '#F6FFF9'), ('#FFEBD6', '#FFF8EE'), ('#3E3F80', '#7A6AB8'))[i])
        if i == 0:
            hayvan(g, 'Ayı', W/2, 330, 1.35, t, 'acik'); g.kutu(330, 420, 620, 180, 80, '#ffffff'); g.kutu(300, 400, 680, 44, 22, '#F2F7FF'); r = R_(3); [g.el(330+r.uniform(0, 620), 400-r.uniform(0, 46)+6*math.sin(t*2+q), r.uniform(18, 46), r.uniform(18, 46), '#ffffff', .92) for q in range(24)]; [g.el(200+q*110, H-((t*70+q*97) % 760), 16, 16, None, .9, hat='#8FD3F2', kal=3) for q in range(9)]
        if i == 1: hayvan(g, 'Tavşan', W/2, 330, 1.4, t, 'gul', el=1); g.c.save(); g.c.new_path(); g.c.arc(W/2, 330+104*1.4, 112, -.35, PI+.35); g.c.clip(); g.kutu(W/2-130, 400, 260, 220, 10, '#B79BE8'); [g.yildiz(W/2-90+q % 4*60, 460+q//4*46, 12, '#FFF3C4') for q in range(12)]; g.c.restore()
        if i == 2: hayvan(g, 'Kedi', W/2, 330, 1.5, t, 'acik'); x = W/2+30*math.sin(t*9); g.kutu(x-10, 358, 250, 20, 10, '#FF8FA8'); g.kutu(x-30, 344, 66, 22, 6, '#ffffff'); [g.el(W/2-40+q*26+8*math.sin(t*3+q), 382+8*math.sin(t*4+q), 10, 10, '#ffffff', .95) for q in range(4)]
        if i == 3: hayvan(g, 'Panda', W/2, 300, 1.4, t); c_ = [('#FF8FA8', -1), ('#8FB8F2', 1)]; [g.cok([(W/2, 440), (W/2+s*220, 410), (W/2+s*220, 570), (W/2, 600)], r, 1, 14) or g.cok([(W/2, 446), (W/2+s*200, 420), (W/2+s*200, 554), (W/2, 584)], '#ffffff', 1, 8) for r, s in c_]; g.yildiz(W/2-105, 500, 34, '#FFC95C'); g.kalp(W/2+105, 500, 30, '#FF8FA8')
        if i == 4: r = R_(8); [g.yildiz(r.uniform(0, W), r.uniform(0, 420), r.uniform(4, 11), '#FFF3C4', a=.5+.5*math.sin(t*1.6+r.uniform(0, 6))) for _ in range(46)]; ay(g, 1040, 170, 100); hayvan(g, 'Ayı', W/2, 400, 1.2, t, 'uyku'); g.kutu(W/2-250, 480, 500, 180, 60, '#8FB8F2'); [g.el(W/2-200+q*100, 560, 20, 20, '#ffffff', .5) for q in range(5)]; [g.yazi('z', 790+q*36, 250-q*46+6*math.sin(t*2+q), 44+q*16, '#ffffff', a=.8) for q in range(3)]
        if u >= 0: etiket(g, L[i][0], W/2, 660 if i != 4 else 90, 66, L[i][1], zip_((v-.7)/.8)*(1-yum((v-per+.35)/.3)))
        giris(g, t, 'Uykuya Hazırlık')
    return D, kare, [BASLIK+i*per+.05 for i in range(5)]


uy = 'uyku'
vid('v26', 'Uykuya Hazırlık', uy, 18, 'Banyo, pijama, diş fırçalama, kitap ve iyi geceler sırası.', hazirlik, sakin1, 48)


def gece_g(g, t, ust='#2E3068', alt='#6C5FA8'):
    def f(q): dogrusal(q.c, W, H, ust, alt); tepe(q, W, H, 560, '#4A4788', .5); tepe(q, W, H, 620, '#3E3C78', 2)
    sabit(g, 'gece'+ust, f); r = R_(13)
    for _ in range(55): x, y, s, p = r.uniform(0, W), r.uniform(0, 470), r.uniform(3, 9), r.uniform(0, 6.28); g.yildiz(x, y, s, '#FFF3C4', a=.45+.45*math.sin(t*1.1+p))


def aydede():
    D = 76

    def kare(g, t):
        gece_g(g, t); g.c.save(); g.c.translate(W/2, 10); g.c.rotate(.05*math.sin(t*.7)); g.c.translate(-W/2, -10); g.cizgi([(W/2-60, -20), (W/2-60, 160)], '#FFF3C4', 3, .5); ay(g, W/2, 290, 165); insan(g, W/2-6, 330, .62, tip='bebek', ag='uyku', kiyafet='#8FD3F2', t=t) if False else None; g.c.restore()
        [g.bulut((i*520+t*8) % (W+320)-160, 420+i*50, 1.1, '#8C84C8', .75) for i in range(3)]; s = 1-yum((t-D+8)/8)*.7
        g.kutu(0, 0, W, H, 0, '#1E1F48', 1-s); giris(g, t, 'Ay Dede Uyuyor')
    return D, kare, []


vid('v27', 'Ay Dede Uyuyor', uy, 12, 'Sallanan ay ve yıldızlar, sonunda yavaşça kararır.', aydede, M('brahms', ('kutu', 'celesta'), 5, 60), 12)


def koyun():
    D = 74; per = 6.6

    def kare(g, t):
        gece_g(g, t); ay(g, 1090, 150, 90)
        for x in range(420, 880, 88): g.kutu(x, 440, 26, 150, 10, '#E8D6C4')
        g.kutu(400, 470, 480, 22, 10, '#E8D6C4'); g.kutu(400, 530, 480, 22, 10, '#E8D6C4'); u = t-BASLIK
        if 0 <= u < per*10:
            i = int(u//per); v = u-i*per; f = v/per; x = -160+f*1600; z = 230*math.sin(PI*max(0, min(1, (f-.27)/.42))); g.c.save(); g.c.translate(x, 470-z); g.c.rotate(.22*math.cos(PI*max(0, min(1, (f-.27)/.42))) if z > 1 else 0); hayvan(g, 'Koyun', 0, 0, .82, t, 'uyku' if i > 6 else 'gul'); g.c.restore()
            g.yazi(str(i+1), 180, 160, 170, '#FFE9A8', a=yum((v-1.5)/.6)*(1-yum((v-per+.5)/.4)))
        giris(g, t, 'Koyun Sayalım')
    return D, kare, []


vid('v28', 'Koyun Sayalım', uy, 24, 'Çitten atlayan on koyunu yavaşça sayın.', koyun, M('kayik', ('kutu', 'celesta'), 3, 56), 12.4)


def uykuhay():
    L = ['Ayı', 'Kedi', 'Tavşan', 'Panda', 'Koala', 'Baykuş', 'Fil']; per = 9; D = BASLIK+per*7+3

    def kare(g, t):
        gece_g(g, t, '#34305E', '#8A6AA8'); u = t-BASLIK; i = max(0, min(6, int(u//per))); v = u-i*per; a = yum(v/1)*(1-yum((v-per+1)/1)) if u >= 0 else 0
        g.c.push_group(); g.el(W/2, 560, 380, 90, '#8C84C8'); hayvan(g, L[i], W/2, 340+5*math.sin(t*1.5), 1.35, t*.5, 'uyku', bas=.09*math.sin(t*.7)); [g.yazi('z', 830+q*40, 240-q*50+8*math.sin(t*1.5+q), 46+q*18, '#ffffff', a=.7) for q in range(3)]; g.yazi('İyi geceler '+L[i], W/2, 664, 60, '#FFF3E0'); g.c.pop_group_to_source(); g.c.paint_with_alpha(a); giris(g, t, 'Hayvanlar Uyuyor')
    return D, kare, []


vid('v29', 'Hayvanlar Uyuyor', uy, 12, 'Yedi hayvana tek tek iyi geceler diyelim.', uykuhay, M('ayisigi', ('kutu', 'celesta'), 5, 58), 7)


def yagmur():
    D = 66

    def kare(g, t):
        cayir(g, t, '#B8C9DE', '#E6EEF6', '#94C99A', '#7FB98A', False); r = R_(17)
        for _ in range(90): x = r.uniform(0, W); y = (r.uniform(0, H)+t*r.uniform(420, 560)) % (H+40)-20; g.cizgi([(x, y), (x-4, y+22)], '#8FB8E0', 3.4, .75)
        for i in range(5): f = (t*.7+i*.2) % 1; g.el(180+i*230, 650, 60*f, 14*f, None, 1-f, hat='#ffffff', kal=4)
        for x, n, rk in ((430, 'Tavşan', '#FF8FA8'), (850, 'Ördek', '#FFC95C')):
            hayvan(g, n, x, 440+6*abs(math.sin(t*2)), .92, t, 'acik'); g.kutu(x+58, 250, 9, 240, 4, '#7A6A8A'); g.c.new_path(); g.c.arc(x+30, 285, 150, PI, 2*PI); g.c.close_path(); g.renk(rk); g.c.fill(); [g.el(x-83+q*75, 286, 37, 22, rk) for q in range(4)]
        giris(g, t, 'Yağmurlu Gün')
    return D, kare, []


vid('v30', 'Yağmurlu Gün', oy, 12, 'Şemsiyelerin altında yağmuru dinliyoruz.', yagmur, sakin2, 9)


def yildizsarki():
    D = 70

    def kare(g, t):
        gece_g(g, t, '#3A3C80', '#C58BC8'); q = 60/74
        for i in range(7): b = t/q; h_ = 26*max(0, math.sin((b-i*.5)*PI/2)); g.c.save(); g.c.translate(150+i*163, 300+60*math.sin(i*1.1)-h_); rk = ('#FFD66B', '#FF9FB8', '#8FD3F2', '#B9E8A0', '#FFB98A', '#CDB3F5', '#FFE9A8')[i]; g.yildiz(0, 0, 66, rk, .1*math.sin(t*2+i)); yuz(g, 0, -2, .55, 1. if (t+i*.6) % 3 < .13 else 0, ara=27); agiz(g, 0, 14, .6, 'acik' if math.sin((b-i*.5)*PI/2) > .4 else 'gul'); g.c.restore()
        hayvan(g, 'Baykuş', 640, 560, .75, t, bas=.12*math.sin(t*1.5)); giris(g, t, 'Minik Yıldız')
    return D, kare, []


vid('v31', 'Minik Yıldız', oy, 12, 'Şarkı söyleyen yıldızlar. Ezgiye kendi sözlerinizle eşlik edin.', yildizsarki, M('yildiz', ('kutu', 'celesta')), 11)


def tembel():
    D = 60

    def kare(g, t):
        cayir(g, t); uy_ = t % 12 < 6.5; g.kutu(330, 440, 620, 130, 40, '#B98563'); g.kutu(350, 390, 580, 110, 44, '#ffffff'); g.kutu(330, 330, 40, 260, 18, '#A5714F'); g.kutu(910, 330, 40, 260, 18, '#A5714F')
        if uy_: hayvan(g, 'Maymun', 640, 345+4*math.sin(t*2), .95, t, 'uyku'); [g.yazi('z', 760+q*34, 230-q*40, 40+q*14, '#7A6AB8') for q in range(3)]
        else: hayvan(g, 'Maymun', 640, 300-46*abs(math.sin(t*4)), .95, t, 'acik', el=1)
        g.kutu(350, 450, 580, 110, 40, '#8FD3F2'); [g.el(410+q*92, 505, 19, 19, '#ffffff', .6) for q in range(6)]
        z = 0 if uy_ else .22*math.sin(t*26); g.c.save(); g.c.translate(1090, 430); g.c.rotate(z); g.el(0, 0, 66, 66, '#FF7A8A'); g.el(0, 0, 50, 50, '#ffffff'); g.cizgi([(0, 0), (0, -32)], MUR, 6); g.cizgi([(0, 0), (20, 10)], MUR, 6); g.el(-44, -58, 22, 22, '#FFC95C'); g.el(44, -58, 22, 22, '#FFC95C'); g.c.restore()
        etiket(g, 'Uyan, uyan!', 640, 650, 70, '#D9527A', zip_((t % 12-6.5)/.6) if not uy_ else 0); giris(g, t, 'Uykucu Maymun')
    return D, kare, [6.5, 18.5, 30.5, 42.5, 54.5]


vid('v32', 'Uykucu Maymun', oy, 12, 'Saat çalıyor, maymun uyanıyor. Tekrarlayan neşeli bir oyun.', tembel, M('tembel', ('kalimba', 'celesta'), 0, 104, oct_=0, eslik='kalimba'), 7.6)


def eslestir():
    L = [('İnek', 'süt'), ('Tavşan', 'Havuç'), ('Maymun', 'Muz'), ('Ayı', 'Çilek'), ('Fil', 'Karpuz'), ('Sincap', 'Mısır')]; L[0] = ('Keçi', 'Armut'); per = 9.4; D = BASLIK+per*6+1

    def kare(g, t):
        cayir(g, t); u = t-BASLIK; i = max(0, min(5, int(u//per))); v = u-i*per; h, y = L[i]
        if u >= 0:
            ye = v > 5.4; hayvan(g, h, 400, 360, 1.35, t, 'acik' if ye or v % 1 < .4 else 'gul', el=1 if ye else 0); x = 930-yum((v-4)/1.3)*330; k = 1.35*zip_((v-1.2)/.7)*(1-yum((v-5.6)/2.4)); yiyecek(g, y, x, 330+110*yum((v-4)/1.3), max(k, .001), t) if k > .02 else None; konfeti(g, v-5.4, i, 440, 330, 1.4, 22)
            etiket(g, f'{h} ne yiyor?' if v < 4.2 else f'{y}! Afiyet olsun!', W/2, 648, 64, '#D9527A', zip_((v-.5)/.6) if v < 4.2 else zip_((v-4.2)/.6)*(1-yum((v-per+.35)/.3)))
        giris(g, t, 'Kim Ne Yiyor?')
    return D, kare, [BASLIK+i*per+5.4 for i in range(6)]


vid('v33', 'Kim Ne Yiyor?', og, 24, 'Hayvanlarla yiyecekleri eşleştiriyoruz. Önce çocuğunuz tahmin etsin.', eslestir, nese3, 8.6)


def aile():
    L = [('Anne', 'anne', '#FF8FA8', '#6B4636'), ('Baba', 'baba', '#6FA8E8', '#4A3530'), ('Bebek', 'bebek', '#FFE08A', '#8A5A3B'), ('Çocuk', 'cocuk', '#8FD9B6', '#5B3B2E')]; per = 8; D = BASLIK+per*5+2

    def kare(g, t):
        desen('#FFEFF3', '#EAF4FF', '#ffffff')(g, t); u = t-BASLIK; i = max(0, min(4, int(u//per))); v = u-i*per
        if u >= 0:
            if i < 4: n, tp, ky, sc = L[i]; z = zip_(v/.8)*(1-yum((v-per+.35)/.3)); insan(g, W/2, 290, max(2.1*z, .01), tip=tp, kiyafet=ky, sac=sc, t=t, ag='acik' if t % 1.6 < .7 else 'gul'); [g.kalp(W/2+s*(250+30*math.sin(t*2+q)), 200+q*110, 24+q*5, '#FF8FA8', .85) for q in range(3) for s in (-1, 1)]
            else: n = 'Ailem'; [insan(g, x, y, k, tip=tp, kiyafet=ky, sac=sc, t=t+x, ag='acik' if (t+x) % 1.6 < .7 else 'gul') for x, y, k, (_, tp, ky, sc) in ((430, 260, 1.5, L[0]), (850, 250, 1.5, L[1]), (560, 420, 1., L[2]), (740, 400, 1.1, L[3]))]; g.kalp(640, 130, 60*(1+.1*math.sin(t*4)), '#F0606E')
            etiket(g, n, W/2, 650, 78, '#D9527A', zip_((v-.7)/.8)*(1-yum((v-per+.3)/.3) if i < 4 else 1))
        giris(g, t, 'Benim Ailem')
    return D, kare, [BASLIK+i*per+.05 for i in range(5)]


vid('v34', 'Benim Ailem', og, 12, 'Anne, baba, bebek ve çocuk. Kendi aile fotoğraflarınızla tekrar edin.', aile, O(271, 60, 'major', ('C F G C', 'Am F G C'), 88, 4, ['celesta', 'kalimba']), 40)


def golge():
    L = ['Tavşan', 'Fil', 'Kedi', 'Zürafa', 'Ördek', 'Baykuş', 'Aslan']; per = 7.6; D = BASLIK+per*7+1

    def kare(g, t):
        desen('#F3ECFF', '#FFF2E6', '#ffffff')(g, t); u = t-BASLIK; i = max(0, min(6, int(u//per))); v = u-i*per
        if u >= 0:
            c = g.c; z = zip_(v/.8)*(1-yum((v-per+.35)/.3)); ac = yum((v-3.6)/.5); c.push_group(); c.save(); c.translate(W/2, 320); c.scale(max(z, .001), max(z, .001)); hayvan(g, L[i], 0, 0, 1.5, t, 'acik' if ac > .5 else 'gul', kirp=0. if ac < 1 else None); c.restore(); p = c.pop_group(); c.set_source(p); c.paint_with_alpha(ac)
            if ac < 1: g.renk('#5B4A7A', 1-ac); c.mask(p)
            konfeti(g, v-3.7, i, W/2, 320, 1.4, 26); etiket(g, 'Bu kim?' if v < 3.5 else L[i]+'!', W/2, 646, 76, MUR if v < 3.5 else '#D9527A', zip_((v-.5)/.6) if v < 3.5 else zip_((v-3.6)/.6)*(1-yum((v-per+.3)/.3)))
        giris(g, t, 'Gölge Bilmecesi')
    return D, kare, [BASLIK+i*per+3.6 for i in range(7)]


vid('v35', 'Gölge Bilmecesi', og, 24, 'Gölgeden hayvanı tahmin edin.', golge, nese1, 9)


def nefes():
    D = 74

    def kare(g, t):
        zemin(g, '#DDEBFF', '#F6ECFF'); f = (t % 9)/9; al = f < .5; q = .5-.5*math.cos(2*PI*f); k = .8+.55*q
        [g.el(W/2, 310, (190+j*42)*k, (190+j*42)*k, '#B79BE8', .13) for j in range(3)]; g.el(W/2, 310, 180*k, 180*k, '#C9B3F2'); yuz(g, W/2, 300, 1.7*k, 0, 'uyku', ara=30); agiz(g, W/2, 345, 1.4*k, 'uyku' if not al else 'gul'); etiket(g, 'Nefes al' if al else 'Yavaşça ver', W/2, 648, 66, '#7A62B8'); giris(g, t, 'Balon Nefesi')
    return D, kare, []


vid('v36', 'Balon Nefesi', uy, 30, 'Büyüyen balonla birlikte sakin nefes oyunu.', nefes, sakin2, 7)


# ---------------------------------------------------------------- üretim
def muzik(v, D, ef, yol):
    m, son, islak = v['muz'](D)
    n = int(D*ses.SR); L, R = ses.yanki(m.L, m.R, islak=islak*.8)
    L = np.pad(L, (0, max(0, n-len(L))))[:n]; R = np.pad(R, (0, max(0, n-len(R))))[:n]
    pk = max(np.abs(L).max(), np.abs(R).max()); L, R = L/pk*.8, R/pk*.8
    for e in ef:
        if isinstance(e, tuple): t, j = e; y = ses.kalimba(ses.hz(72+[0, 2, 4, 5, 7, 9, 11, 12, 14, 16][j]), .5, 1)*.5
        else: t = e; q = ses._t(.16); y = np.sin(2*np.pi*(420*q+2600*q*q))*np.exp(-q*20)*np.minimum(1, q/.004)*.42; z = ses.celesta(1318.5, .5, 1)*.16; z[:len(y)] += y; y = z
        i = int(t*ses.SR); y = y[:max(0, n-i)]; L[i:i+len(y)] += y; R[i:i+len(y)] += y
    ses.yaz(L, R, yol, .82, '96k', 2.5)


def uret(a):
    id, out = a; v = next(x for x in V if x['id'] == id); D, kare, ef = v['kur'](); yol = f'{out}/{id}.mp4'; ses_y = tempfile.mktemp(suffix='.m4a'); muzik(v, D, ef, ses_y)
    s = cairo.ImageSurface(cairo.FORMAT_RGB24, W, H); c = cairo.Context(s); g = C(c); N_ = int(D*FPS)
    p = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'bgr0', '-s', f'{W}x{H}', '-r', str(FPS), '-i', '-', '-i', ses_y, '-c:v', 'libx264', '-preset', 'fast', '-tune', 'animation', '-crf', '27', '-pix_fmt', 'yuv420p', '-profile:v', 'main', '-g', '96', '-c:a', 'copy', '-movflags', '+faststart', '-shortest', yol], stdin=subprocess.PIPE)
    for i in range(N_):
        t = i/FPS; c.save(); kare(g, t); f = max(1-t/.4, (t-D+.6)/.5, 0)
        if f > 0: g.kutu(0, 0, W, H, 0, '#FFF6F8', min(1, f))
        c.restore(); s.flush(); p.stdin.write(s.get_data())
    p.stdin.close(); p.wait(); os.remove(ses_y)
    sn = subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', yol], capture_output=True, text=True).stdout.strip()
    ok = bool(sn) and abs(float(sn)-D) < 2; print(id, v['ad'], round(D), os.path.getsize(yol)//1024, 'KB', '' if ok else 'HATA', flush=True); return ok


def kapak(out):
    os.makedirs(out, exist_ok=True); kat = []
    for v in V:
        D, kare, ef = v['kur'](); s = cairo.ImageSurface(cairo.FORMAT_RGB24, W, H); kare(C(cairo.Context(s)), v['kapak']); s.write_to_png('/tmp/_k.png')
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', '/tmp/_k.png', '-vf', 'scale=640:-1', '-q:v', '4', f"{out}/{v['id']}.jpg"], check=True)
        kat.append(dict(id=v['id'], ad=v['ad'], kat=v['kat'], ay=v['ay'], acik=v['acik'], sure=round(D), kaynak='Özgün yapım: Bebeğim ve Biz'))
    json.dump(kat, open(f'{out}/video.json', 'w'), ensure_ascii=False, indent=1)


def ana():
    import ses_ek, video_ek  # ikinci paketler
    if sys.argv[1] == '--kapak': kapak(sys.argv[2])
    else:
        os.makedirs(sys.argv[1], exist_ok=True)
        with Pool(2) as p: h = p.map(uret, [(v['id'], sys.argv[1]) for v in V if len(sys.argv) < 3 or v['id'] in sys.argv[2:]], chunksize=1)
        assert all(h), 'Bazı videolar üretilemedi'


if __name__ == '__main__':
    import video  # paketler aynı modüle eklensin
    video.ana()
