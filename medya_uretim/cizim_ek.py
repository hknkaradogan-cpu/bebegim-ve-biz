"""İkinci çizim paketi: eşya, giysi, oyuncak, çalgı, hava, böcek, gezegen ve dinozorlar. Hepsi özgün, parametrik çizimdir."""
import math
from cizim import *
from cizim import _sirin

K_, A_, Y_, M_, S_, T_, P_, KO = '#F0606E', '#6FA8E8', '#6CC18A', '#B79BE8', '#FFC95C', '#FF9F6B', '#FF8FA8', '#5B4A5E'

EV = ['Kaşık', 'Tabak', 'Bardak', 'Yatak', 'Sandalye', 'Lamba', 'Saat', 'Anahtar']
GIYSI = ['Şapka', 'Kazak', 'Pantolon', 'Çorap', 'Ayakkabı', 'Eldiven', 'Atkı', 'Elbise']
OYUNCAK = ['Top', 'Küpler', 'Uçurtma', 'Topaç', 'Kova', 'Halkalar', 'Oyuncak Ayı']
CALGI = ['Davul', 'Gitar', 'Piyano', 'Flüt', 'Çan', 'Marakas', 'Ksilofon']
HAVA = ['Güneşli', 'Bulutlu', 'Yağmurlu', 'Karlı', 'Rüzgârlı', 'Şimşekli', 'Gökkuşağı']
BOCEK = ['Uğur Böceği', 'Arı', 'Kelebek', 'Salyangoz', 'Karınca', 'Tırtıl']
GEZ = ['Merkür', 'Venüs', 'Dünya', 'Mars', 'Jüpiter', 'Satürn', 'Uranüs', 'Neptün']
DINO = ['Uzun Boyunlu', 'Tireks', 'Triseratops', 'Stegozor', 'Uçan Sürüngen']


def esya(g, ad, x, y, k=1., t=0.):
    c = g.c; c.save(); c.translate(x, y); c.rotate(.035*math.sin(t*1.7)); c.scale(max(k, .001), max(k, .001)); _ciz(g, ad, t); c.restore()


def _bacak(g, xs, y, h, r, w=26):
    for x in xs: g.kutu(x-w/2, y, w, h, w*.45, r)


def _ciz(g, ad, t):
    c = g.c; s = lambda y=6, kk=1., ara=28: _sirin(g, y, kk, t, ara)
    # --- ev
    if ad == 'Kaşık': g.kutu(-11, -10, 22, 150, 11, '#B9C3D6'); g.el(0, -66, 54, 70, '#D3DBEA'); g.el(-20, -92, 10, 20, '#fff', .8, .4); s(-60, .8, 24)
    elif ad == 'Tabak': g.el(0, 0, 130, 130, '#FFFFFF'); g.el(0, 0, 130, 130, None, hat=P_, kal=9); g.el(0, 0, 88, 88, '#FFF1F5'); s(-4, 1.15)
    elif ad == 'Bardak': g.yay(82, 6, 42, -1.4, 1.4, A_, 20); g.kutu(-86, -86, 172, 184, 40, A_); g.kutu(-86, -40, 172, 16, 4, '#fff', .55); s(24, 1.1)
    elif ad == 'Yatak':
        g.kutu(-160, -96, 34, 190, 16, '#A5714F'); g.kutu(130, -40, 30, 134, 14, '#A5714F'); g.kutu(-140, 6, 284, 52, 20, '#fff'); g.kutu(-122, -36, 92, 52, 24, '#FFE3EB'); g.kutu(-40, -14, 180, 74, 28, M_)
        for i in range(5): g.el(-16+i*34, 26, 8, 8, '#fff', .7)
        g.yazi('z', 40+6*math.sin(t*2), -70, 46, '#7A6AB8'); g.yazi('z', 84+6*math.sin(t*2+1), -112, 34, '#7A6AB8')
    elif ad == 'Sandalye': _bacak(g, (-66, 66), 20, 110, '#A5714F', 22); g.kutu(-82, -130, 164, 128, 34, T_); g.kutu(-90, 0, 180, 40, 18, karis(T_, '#5B4A5E', .15)); s(-66)
    elif ad == 'Lamba': g.el(0, 40, 150, 120, '#FFF3B8', .55+.15*math.sin(t*2)); g.kutu(-9, 10, 18, 100, 8, '#8A7A9A'); g.kutu(-60, 100, 120, 24, 12, '#8A7A9A'); g.cok([(-48, -100), (48, -100), (92, 14), (-92, 14)], S_, 1, 20); s(-34)
    elif ad == 'Saat':
        for q in (-1, 1): g.el(q*62, -96, 36, 34, S_); g.kutu(q*62-12, 88, 24, 36, 11, KO)
        g.el(0, 0, 116, 116, K_); g.el(0, 0, 92, 92, '#fff'); g.cizgi([(0, 0), (54*math.sin(t*.5), -54*math.cos(t*.5))], KO, 8); g.cizgi([(0, 0), (34*math.sin(t*.12+1), -34*math.cos(t*.12+1))], KO, 11); g.el(0, 0, 9, 9, K_)
        for q in range(12): a = q*PI/6; g.el(78*math.cos(a), 78*math.sin(a), 4.5, 4.5, KO)
    elif ad == 'Anahtar': c.rotate(-.5); g.el(-78, 0, 62, 62, S_); g.el(-78, 0, 24, 24, '#FFF4D0'); g.kutu(-24, -14, 160, 28, 12, S_); g.kutu(74, 6, 20, 44, 8, S_); g.kutu(110, 6, 20, 34, 8, S_)
    # --- giysi
    elif ad == 'Şapka': g.el(0, 46, 146, 30, karis(K_, KO, .15)); g.egri([(-92, 46), (-96, -110), (96, -110), (92, 46)], None, dol=K_); g.kutu(-93, 14, 186, 26, 8, '#fff', .85); g.el(0, -76, 17, 17, '#fff'); s(-20, .9)
    elif ad == 'Kazak':
        for q in (-1, 1): g.cok([(q*70, -74), (q*150, 34), (q*110, 62), (q*56, 0)], Y_, 1, 24)
        g.kutu(-84, -92, 168, 184, 30, Y_); g.kutu(-84, 66, 168, 28, 12, karis(Y_, KO, .15)); g.el(0, -92, 40, 20, karis(Y_, KO, .25)); [g.el(-54+i*36, 40, 10, 10, '#fff', .8) for i in range(4)]; s(-20)
    elif ad == 'Pantolon': g.kutu(-80, -110, 160, 90, 22, A_); [g.kutu(q-37, -60, 74, 176, 22, A_) for q in (-43, 43)]; [g.kutu(q-37, 92, 74, 24, 8, '#CFE2FA') for q in (-43, 43)]; g.kutu(-80, -110, 160, 26, 10, '#4F7FC4'); g.el(0, -97, 8, 8, S_); s(-52, .9)
    elif ad == 'Çorap':
        for dx, r in ((-58, P_), (62, S_)):
            g.kutu(dx-38, -110, 76, 160, 26, r); g.kutu(dx-38, 14, 128 if dx < 0 else 112, 74, 36, r); g.kutu(dx-42, -114, 84, 32, 12, '#fff'); [g.kutu(dx-38, -60+i*34, 76, 13, 4, '#fff', .65) for i in range(3)]
    elif ad == 'Ayakkabı':
        g.egri([(-120, 50), (-126, -70), (-40, -84), (-24, -40), (20, -10), (128, -14), (130, 50)], None, dol=T_); g.kutu(-128, 42, 262, 28, 13, '#fff'); g.kutu(-128, 56, 262, 14, 7, '#D9D3E2')
        for i in range(3): g.cizgi([(-18+i*26, -30+i*11), (6+i*26, -52+i*13)], '#fff', 9)
        _sirin(g, 14, .7, t, 24)
    elif ad == 'Eldiven': g.el(-74, 10, 32, 56, M_, aci=-.5); g.kutu(-62, -106, 136, 170, 62, M_); g.kutu(-60, 52, 132, 50, 18, '#fff'); [g.el(-40+i*30, 77, 7, 7, M_) for i in range(4)]; g.yildiz(6, -30, 34, S_)
    elif ad == 'Atkı': g.kutu(-112, -76, 224, 70, 34, K_); g.kutu(18, -40, 70, 156, 14, K_); [g.kutu(18, -6+i*38, 70, 16, 3, '#fff', .8) for i in range(3)]; [g.kutu(20+i*18, 108, 9, 26, 4, K_) for i in range(4)]; [g.kutu(-92+i*50, -76, 14, 70, 4, '#fff', .8) for i in range(4)]
    elif ad == 'Elbise': g.cok([(-44, -100), (44, -100), (56, -20), (120, 100), (-120, 100), (-56, -20)], P_, 1, 26); g.kutu(-60, -28, 120, 20, 9, '#fff', .9); [g.kalp(-78+i*52, 72, 13, '#fff', .9) for i in range(4)]; [g.cizgi([(q*34, -104), (q*28, -132)], P_, 13) for q in (-1, 1)]; s(18)
    # --- oyuncak
    elif ad == 'Top':
        c.rotate(.5*math.sin(t*1.5)); c.save(); c.new_path(); c.arc(0, 0, 118, 0, 2*PI); c.clip()
        for i, r in enumerate((K_, '#fff', A_, '#fff', S_, '#fff')): a = i*PI/3; g.cok([(0, 0), (260*math.cos(a), 260*math.sin(a)), (260*math.cos(a+PI/3), 260*math.sin(a+PI/3))], r)
        c.restore(); g.el(0, 0, 26, 26, '#fff'); g.el(-44, -58, 20, 13, '#fff', .8, -.6)
    elif ad == 'Küpler':
        for X, Y, r, h in ((-62, 60, A_, 'A'), (62, 60, S_, 'B'), (0, -56, P_, 'C')): g.kutu(X-58, Y-58, 116, 116, 22, r); g.kutu(X-42, Y-42, 84, 84, 15, '#fff', .9); g.yazi(h, X, Y, 66, r)
    elif ad == 'Uçurtma':
        d = 12*math.sin(t*2); g.egri([(0, 100), (40+d, 130), (-40+d, 150), (10, 176)], KO, 4); [g.cok([(q*20+(-1)**i*14, 126+i*20), (q*20+(-1)**i*14+q*14, 118+i*20), (q*20+(-1)**i*14+q*14, 134+i*20)], S_, 1, 5) for i in range(2) for q in (-1, 1)]
        g.cok([(0, -130), (96, -20), (0, 110), (-96, -20)], K_, 1, 10); g.cok([(0, -130), (96, -20), (0, -20)], A_); g.cok([(0, 110), (-96, -20), (0, -20)], S_); _sirin(g, -24, .9, t)
    elif ad == 'Topaç': c.rotate(.12*math.sin(t*5)); g.kutu(-9, -140, 18, 60, 8, KO); g.el(0, -26, 118, 66, M_); g.el(0, -40, 118, 40, P_); g.cok([(-90, 8), (90, 8), (0, 124)], S_, 1, 12); [g.el(-70+((i*46+t*120) % 184), -34, 10, 9, '#fff') for i in range(4) if abs(-70+((i*46+t*120) % 184)) < 96]
    elif ad == 'Kova': g.yay(0, -60, 84, PI, 2*PI, '#8A7A9A', 11); g.cok([(-96, -60), (96, -60), (70, 104), (-70, 104)], A_, 1, 20); g.kutu(-108, -76, 216, 34, 15, '#4F7FC4'); g.kutu(104, -40, 18, 90, 8, K_); g.el(113, 74, 32, 42, K_); s(30)
    elif ad == 'Halkalar': g.kutu(-9, -130, 18, 200, 9, '#A5714F'); [g.kutu(-w/2, 62-i*42, w, 40, 20, r) for i, (w, r) in enumerate(((240, K_), (204, T_), (168, S_), (132, Y_), (98, A_)))]; g.el(0, -134, 20, 20, M_); g.kutu(-130, 98, 260, 20, 9, '#A5714F')
    elif ad == 'Oyuncak Ayı': hayvan(g, 'Ayı', 0, -20, .95, t); g.kalp(0, 98, 24, K_)
    # --- çalgı
    elif ad == 'Davul':
        g.kutu(-112, -50, 224, 134, 26, K_); [g.cizgi([(-100+i*50, -40), (-75+i*50, 74), (-50+i*50, -40)], '#fff', 6, .9) for i in range(4)]; g.el(0, -52, 114, 36, '#fff'); g.el(0, -52, 114, 36, None, hat=S_, kal=11)
        for q in (-1, 1): h = 26*max(0, math.sin(t*7+(q > 0)*PI)); g.cizgi([(q*110, -150-h), (q*36, -62-h)], '#A5714F', 12); g.el(q*36, -62-h, 15, 15, S_)
    elif ad == 'Gitar': c.rotate(.42); g.kutu(-15, -176, 30, 170, 6, '#8A5A3B'); g.kutu(-23, -196, 46, 44, 11, '#6B4636'); g.el(0, 74, 82, 74, '#E8A25E'); g.el(0, -6, 60, 54, '#E8A25E'); g.el(0, 32, 27, 27, '#6B4636'); g.kutu(-34, 94, 68, 14, 6, '#6B4636'); [g.cizgi([(q, -170), (q+1.4*math.sin(t*50), -20), (q, 96)], '#fff', 2) for q in (-8, 0, 8)]
    elif ad == 'Piyano':
        g.kutu(-150, -92, 300, 184, 24, M_); g.kutu(-134, 0, 268, 80, 8, '#fff'); basi = int(t*4) % 7
        for i in range(7): g.kutu(-132+i*38, 2, 36, 76, 6, '#FFE3EB' if i == basi else '#fff'); g.cizgi([(-132+i*38, 4), (-132+i*38, 78)], '#D9D3E2', 2)
        [g.kutu(-132+i*38+25, 0, 22, 44, 5, KO) for i in (0, 1, 3, 4, 5)]; _sirin(g, -48, .95, t)
    elif ad == 'Flüt': c.rotate(-.32); g.kutu(-168, -19, 336, 38, 18, '#D9A05E'); g.kutu(-168, -23, 48, 46, 14, '#A5714F'); g.kutu(74, -23, 18, 46, 7, '#A5714F'); [g.el(-78+i*32, -4, 9, 9, '#6B4636') for i in range(5)]
    elif ad == 'Çan': c.rotate(.2*math.sin(t*5)); g.el(0, 96, 26, 26, '#C98A2E'); g.egri([(-114, 80), (-70, 50), (-86, -110), (0, -114), (86, -110), (70, 50), (114, 80)], None, dol=S_); g.kutu(-120, 62, 240, 30, 15, '#F2A92E'); g.el(0, -122, 16, 16, '#F2A92E'); s(-14)
    elif ad == 'Marakas':
        for q, r in ((-1, P_), (1, Y_)): c.save(); c.rotate(q*.42+.12*math.sin(t*12+q)); g.kutu(-9+q*20, -20, 18, 150, 8, '#A5714F'); g.el(q*20, -62, 54, 66, r); [g.el(q*20-30+i*20, -62+(9 if i % 2 else -9), 7, 7, '#fff', .9) for i in range(4)]; c.restore()
    elif ad == 'Ksilofon':
        g.cok([(-160, 58), (160, 26), (160, 48), (-160, 94)], '#A5714F', 1, 8); g.cok([(-160, -58), (160, -26), (160, -48), (-160, -94)], '#A5714F', 1, 8)
        for i, r in enumerate((K_, T_, S_, Y_, A_, M_, P_)): h = 216-i*19; g.kutu(-154+i*44, -h/2, 38, h, 12, r); g.el(-135+i*44, -h/2+17, 4.5, 4.5, '#fff'); g.el(-135+i*44, h/2-17, 4.5, 4.5, '#fff')
        q = int(t*3) % 7; h = 20*abs(math.sin(t*3*PI)); g.cizgi([(-135+q*44, -h), (-90+q*44, -120-h)], KO, 8); g.el(-135+q*44, -h, 15, 15, '#fff')
    # --- hava
    elif ad in HAVA: _hava(g, ad, t)
    elif ad in BOCEK: _bocek(g, ad, t)
    elif ad in GEZ: _gez(g, ad, t)
    elif ad in DINO: _dino(g, ad, t)
    else: raise KeyError(ad)


def gunes(g, x, y, r, t):
    for i in range(12):
        a = i*PI/6+t*.25; g.cizgi([(x+r*1.22*math.cos(a), y+r*1.22*math.sin(a)), (x+r*1.55*math.cos(a), y+r*1.55*math.sin(a))], '#FFC24D', r*.13)
    g.el(x, y, r, r, '#FFD66B'); yuz(g, x, y-r*.08, r/95, 1. if t % 3.2 < .13 else 0); agiz(g, x, y+r*.24, r/95, 'acik' if t % 2 < 1 else 'gul')


def _hava(g, ad, t):
    if ad == 'Güneşli': gunes(g, 0, 0, 92, t)
    elif ad == 'Gökkuşağı':
        for i, r in enumerate((K_, T_, S_, Y_, A_, M_)): g.yay(0, 70, 150-i*19, PI, 2*PI, r, 20)
        for q in (-1, 1): g.bulut(q*108, 74, .72)
    else:
        if ad == 'Bulutlu': gunes(g, 70, -60, 52, t); g.bulut(90+10*math.sin(t), 58, .7, '#F1F4FB')
        rk = {'Bulutlu': '#fff', 'Yağmurlu': '#B8C9DE', 'Karlı': '#DCE6F4', 'Rüzgârlı': '#EAF2FB', 'Şimşekli': '#8F96B8'}[ad]; g.bulut(-6, -26, 1.65, rk); yuz(g, 0, -30, 1., 1. if t % 3 < .13 else 0); agiz(g, 0, 2, 1., {'Şimşekli': 'saskin', 'Rüzgârlı': 'acik'}.get(ad, 'gul'))
        if ad == 'Yağmurlu':
            for i in range(9): f = (t*1.1+i*.37) % 1; X = -120+i*30; g.egri([(X, 54+f*110-15), (X-13, 54+f*110+4), (X-9, 54+f*110+16), (X, 54+f*110+16), (X+9, 54+f*110+16), (X+13, 54+f*110+4), (X, 54+f*110-15)], None, a=1-f*.6, dol='#6FB6F2')
        if ad == 'Karlı':
            for i in range(9):
                f = (t*.4+i*.37) % 1; X = -120+i*30+10*math.sin(t*2+i); Y = 50+f*120
                for z in range(3): a = z*PI/3+t; g.cizgi([(X-11*math.cos(a), Y-11*math.sin(a)), (X+11*math.cos(a), Y+11*math.sin(a))], '#7FB5E8', 4, 1-f*.6)
        if ad == 'Şimşekli' and t % 1.6 < .9: g.cok([(10, 40), (-34, 104), (0, 104), (-22, 170), (48, 84), (12, 84), (34, 40)], '#FFD23E', 1, 8)
        if ad == 'Rüzgârlı':
            for i in range(3): dx = 26*math.sin(t*3+i); y = 66+i*30; g.egri([(-130+dx, y), (-60+dx, y-16), (20+dx, y+16), (96+dx, y), (134+dx, y-12), (118+dx, y-40), (94+dx, y-22)], '#8FB8E0', 9, .9)


def _bocek(g, ad, t):
    c = g.c; kirp = 1. if t % 3.1 < .13 else 0.
    if ad == 'Uğur Böceği':
        [g.cizgi([(q*70, -20+i*40), (q*(118+5*math.sin(t*9+i)), -28+i*48)], KO, 10) for q in (-1, 1) for i in range(3)]; g.el(0, -78, 62, 54, KO); [g.egri([(q*20, -120), (q*28, -146), (q*46, -156), (q*56, -152)], KO, 7) for q in (-1, 1)]
        g.el(0, 24, 104, 100, K_); g.cizgi([(0, -70), (0, 122)], KO, 8); [g.el(q*x, y, 17, 17, KO) for q in (-1, 1) for x, y in ((44, -22), (58, 40), (28, 84))]; [g.el(q*24, -84, 16, 18*(1-kirp)+1, '#fff') for q in (-1, 1)]; [g.el(q*24, -82, 8, 9*(1-kirp)+1, '#2B2233') for q in (-1, 1)]; g.yay(0, -62, 13, .2*PI, .8*PI, '#fff', 5)
    elif ad == 'Arı':
        f = .6+.4*math.sin(t*34); [g.el(q*36-8, -92, 38, 58*f+8, '#DDF1FF', .85, aci=q*.4) for q in (-1, 1)]; g.cok([(-118, 0), (-158, 12), (-118, 26)], KO, 1, 8)
        c.save(); c.new_path(); c.save(); c.scale(1.26, .92); c.arc(0, 10, 100, 0, 2*PI); c.restore(); c.clip(); g.kutu(-140, -110, 280, 240, 0, S_); [g.kutu(-104+i*52, -110, 25, 240, 0, KO) for i in range(3)]; c.restore()
        [g.egri([(60+q*22, -66), (70+q*24, -106), (84+q*24, -114), (92+q*24, -110)], KO, 7) for q in (0, 1)]; yuz(g, 78, -2, .82, kirp, ara=24); agiz(g, 78, 26, .8, 'acik' if t % 1.4 < .6 else 'gul')
    elif ad == 'Kelebek': kelebek(g, 0, 0, 2.3, P_, t*.35)
    elif ad == 'Salyangoz':
        g.kutu(-140, 54, 270, 52, 26, '#FFDFA8'); g.kutu(78, -50, 56, 150, 27, '#FFDFA8'); g.el(-26, 0, 92, 92, T_); [g.yay(-26+i*3, i*2, 70-i*21, t*.0, 1.75*PI, '#fff', 11, .75) for i in range(3)]
        for q in (0, 1): X = 92+q*30+4*math.sin(t*2+q); g.cizgi([(92+q*28, -40), (X, -96)], '#FFDFA8', 11); g.el(X, -102, 15, 15, '#fff'); g.el(X+2, -102, 8, 8*(1-kirp)+1, '#2B2233')
        g.yay(116, -18, 13, .1*PI, .8*PI, KO, 5); g.el(98, -6, 9, 6, '#FF9DB5')
    elif ad == 'Karınca':
        [g.cizgi([(-30+i*32, 20), (-46+i*36+8*math.sin(t*9+i), 92)], KO, 9) for i in range(4)]; g.el(-88, 0, 66, 52, '#7A4A3E'); g.el(0, 8, 40, 32, '#8F5A4A'); g.el(80, -26, 56, 52, '#7A4A3E'); [g.egri([(70+q*26, -70), (74+q*30, -104), (92+q*34, -118), (104+q*34, -112)], KO, 7) for q in (0, 1)]; yuz(g, 88, -32, .72, kirp, ara=24); agiz(g, 88, -6, .7)
    elif ad == 'Tırtıl':
        for i in range(5): X = -128+i*52; Y = 34+13*math.sin(t*4-i*1.1); g.kutu(X-15, Y+30, 11, 30, 5, KO); g.kutu(X+5, Y+30, 11, 30, 5, KO); g.el(X, Y, 44, 44, ('#8FD07C', '#A9DE8E')[i % 2])
        Y = -6+9*math.sin(t*4-5); g.el(120, Y, 58, 56, '#8FD07C'); [g.egri([(108+q*26, Y-48), (104+q*30, Y-78), (112+q*32, Y-92), (120+q*32, Y-94)], KO, 6) or g.el(120+q*32, Y-96, 8, 8, K_) for q in (0, 1)]; yuz(g, 124, Y-4, .82, kirp, ara=26); agiz(g, 124, Y+22, .8)


def _gez(g, ad, t):
    c = g.c; i = GEZ.index(ad); R = (74, 92, 100, 84, 132, 104, 98, 98)[i]; r1, r2 = (('#C9BBAE', '#A9998C'), ('#FFD59A', '#F2B36A'), ('#6FB6F2', '#7CCB6E'), ('#F08A5E', '#D96A44'), ('#F2CDA0', '#D99F6E'), ('#F7DDA0', '#E3BC72'), ('#A9E6E8', '#7CCFD6'), ('#6F8FF0', '#4F6FD6'))[i]
    if ad == 'Satürn': g.c.save(); g.c.rotate(-.3); g.el(0, 0, 192, 50, None, hat='#E8C98A', kal=20); g.c.restore()
    c.save(); c.new_path(); c.arc(0, 0, R, 0, 2*PI); c.clip(); g.kutu(-R, -R, 2*R, 2*R, 0, r1)
    if ad in ('Jüpiter', 'Satürn', 'Venüs', 'Uranüs', 'Neptün'): [g.kutu(-R, -R+R*(.22+.46*j)+4*math.sin(t+j), 2*R, R*.17, 6, r2, .8) for j in range(4)]
    if ad == 'Jüpiter': g.el(50, 62, 27, 17, '#D9705E')
    if ad == 'Dünya': [g.el(((j*88+t*26) % 320)-160, dy, a, b, r2) for j, (dy, a, b) in enumerate(((-44, 50, 26), (30, 36, 34), (-10, 28, 18), (62, 42, 18)))]; [g.el(((j*120-t*18) % 320)-160, -66+j*56, 34, 9, '#fff', .85) for j in range(3)]
    if ad in ('Merkür', 'Mars'): [g.el(dx*R, dy*R, q*R, q*R, r2, .75) for dx, dy, q in ((-.55, -.5, .18), (.5, -.62, .14), (.62, .35, .2), (-.5, .55, .15), (.0, .74, .11))]
    c.restore()
    if ad == 'Satürn': c.save(); c.rotate(-.3); c.save(); c.scale(192, 50); c.new_path(); c.arc(0, 0, 1, .08, PI-.08); c.restore(); g.renk('#E8C98A'); c.set_line_width(20); c.stroke(); c.restore()
    yuz(g, 0, -10, R/108, 1. if t % 3 < .13 else 0); agiz(g, 0, 22*R/100, R/108, 'acik' if t % 1.8 < .8 else 'gul')


def _dino(g, ad, t):
    c = g.c; kirp = 1. if t % 3 < .13 else 0.; s = math.sin(t*2)
    if ad == 'Uzun Boyunlu':
        r = '#8FD9B6'; g.egri([(-60, 40), (-140, 60), (-170, 100), (-186, 60+8*s)], r, 34); _bacak(g, (-62, -18, 34, 70), 56, 66, karis(r, KO, .1), 34); g.el(0, 36, 106, 66, r); c.save(); c.translate(70, 20); c.rotate(.05*s); g.cizgi([(0, 10), (44, -110)], r, 48); g.el(66, -138, 60, 44, r); yuz(g, 70, -144, .74, kirp, ara=24); agiz(g, 74, -118, .75); c.restore(); [g.el(-56+i*34, 14+(i % 2)*22, 11, 11, '#fff', .5) for i in range(4)]
    elif ad == 'Tireks':
        r = '#FFB26B'; g.egri([(-30, 60), (-110, 80), (-140, 60), (-164, 20+8*s)], r, 42); _bacak(g, (-28, 34), 66, 62, karis(r, KO, .12), 44); g.el(0, 36, 74, 84, r); g.el(4, 54, 46, 56, '#FFF1DE'); [g.cizgi([(q, 10), (q+26, 26+6*s)], karis(r, KO, .12), 17) for q in (30, 58)]; g.kutu(-52, -140, 160, 116, 48, r); [g.cok([(18+i*24, -36), (30+i*24, -36), (24+i*24, -22)], '#fff', 1, 3) for i in range(3)]; yuz(g, 30, -92, 1., kirp, ara=32); agiz(g, 34, -62, 1.05, 'acik' if t % 2 < 1 else 'gul'); [g.cok([(-58-i*8, -96+i*40), (-86-i*8, -84+i*40), (-58-i*8, -70+i*40)], K_, 1, 6) for i in range(4)]
    elif ad == 'Triseratops':
        r = '#8FB8F2'; g.egri([(-70, 40), (-130, 40), (-160, 60), (-176, 34+6*s)], r, 30); _bacak(g, (-74, -24, 26), 66, 56, karis(r, KO, .12), 38); g.el(-26, 34, 104, 68, r); g.el(62, -34, 96, 92, '#FFC9A3'); [g.el(62+78*math.cos(a), -34+74*math.sin(a), 14, 14, '#fff') for a in (-2.7, -2.1, -1.57, -1., -.4)]; g.el(70, -6, 70, 62, r); [g.cok([(q-12, -48), (q+12, -48), (q+(q-70)*.3, -104)], '#fff', 1, 6) for q in (42, 100)]; g.cok([(62, 8), (80, 8), (72, -22)], '#fff', 1, 6); yuz(g, 70, -16, .92, kirp, ara=34); agiz(g, 71, 30, .9)
    elif ad == 'Stegozor':
        r = '#C9B3F2'; [g.cok([(x-26, y+18), (x+26, y+18), (x, y-40)], T_, 1, 14) for x, y in ((-92, 2), (-44, -34), (8, -44), (58, -26))]; g.egri([(-80, 40), (-140, 50), (-160, 40), (-184, 16+7*s)], r, 28); [g.cok([(-172+i*16, 8), (-162+i*16, 14), (-178+i*16, -22)], '#fff', 1, 4) for i in range(2)]; _bacak(g, (-58, -10, 40), 60, 60, karis(r, KO, .12), 38); g.el(-10, 32, 112, 70, r); g.el(112, 36, 58, 46, r); yuz(g, 120, 28, .78, kirp, ara=25); agiz(g, 122, 52, .78)
    else:
        r = '#7CCFD6'; f = 34*math.sin(t*5)
        for q in (-1, 1): g.cok([(q*24, -4), (q*186, -50-f), (q*122, 26-f*.3), (q*70, 24), (q*30, 50)], r, 1, 16)
        g.el(0, 24, 42, 62, karis(r, '#ffffff', .3)); g.cok([(-14, -96), (-78, -132), (-30, -70)], T_, 1, 12); g.el(0, -62, 56, 48, r); g.cok([(-16, -38), (16, -38), (0, 6)], S_, 1, 10); yuz(g, 0, -70, .85, kirp, ara=28); [g.kutu(q*18-6, 78, 12, 30, 5, T_) for q in (-1, 1)]
