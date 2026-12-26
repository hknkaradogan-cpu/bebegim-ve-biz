"""İkinci ses paketi: yeni çalgılar, kamu malı ezgiler, özgün ninniler ve doğa sesleri. ses.py tarafından yüklenir."""
import zlib
import numpy as np
import ses as S
from ses import _t, SR, CALGI, EZGI, DIZI, ekle, klasik, ozgun, Miks, midi, oku, _bant, _yavas, _ekle, _gur

PI2 = 2*np.pi


def gitar(f, d, v):  # naylon telli gitar
    t = _t(3.0); y = 0
    for k in range(1, 12):
        if f*k > 6500: break
        y = y+np.sin(PI2*f*k*t*(1+.00004*k*k))*np.exp(-t*(1.2+.55*k))*np.sin(k*np.pi*.23)/k**1.15
    return y*np.minimum(1, t/.004)*v*.85


def cam(f, d, v):  # cam armonika
    t = _t(d+1.2); e = np.minimum(1, t/.16)*np.clip((d+1.2-t)/1.1, 0, 1)
    return (np.sin(PI2*f*t+.25*np.sin(PI2*4.1*t))+.12*np.sin(PI2*2.01*f*t)+.05*np.sin(PI2*3*f*t))*e*v*.36


def ney(f, d, v):  # nefesli, ney tınısına yakın
    t = _t(d+.4); vib = .005*np.sin(PI2*4.9*t)*np.clip((t-.25)/.5, 0, 1); ph = PI2*np.cumsum(f*(1+vib-.012*np.exp(-t*18)))/SR
    e = np.minimum(1, t/.11)*np.clip((d+.4-t)/.35, 0, 1); r = np.random.default_rng(int(f*10)); n = r.standard_normal(len(t))
    n = S.sosfilt(S.butter(2, [f*.9, min(f*3.2, 9000)], 'band', fs=SR, output='sos'), n)
    return (np.sin(ph)+.34*np.sin(2*ph)+.12*np.sin(3*ph)+.05*np.sin(4*ph)+.16*n)*e*v*.33


def koro(f, d, v):  # mırıltıya benzeyen yumuşak koro (ses sentezi, gerçek insan sesi değildir)
    t = _t(d+.55); e = np.minimum(1, t/.14)*np.clip((d+.55-t)/.5, 0, 1); r = np.random.default_rng(int(f*7)); y = 0
    ks = np.arange(1, max(2, min(16, int(3600/f)))); q = ks*f
    a = (1/(1+((q-310)/170)**2)+.36/(1+((q-820)/190)**2)+.05/(1+((q-2300)/320)**2))/ks**.35; a /= np.sqrt(np.sum(a**2))
    for c in (-5, -2, 2, 6):
        ph = PI2*np.cumsum(f*2**(c/1200)*(1+.0042*np.sin(PI2*r.uniform(4.6, 5.6)*t+r.uniform(0, 6))*np.minimum(1, t/.6)))/SR+r.uniform(0, 6)
        for k, z in zip(ks, a): y = y+z*np.sin(k*ph)
    return y*e*v*.17


CALGI.update(gitar=gitar, cam=cam, ney=ney, koro=koro)
DIZI.update(hicaz=[0, 1, 4, 5, 7, 8, 10], huseyni=[0, 2, 3, 5, 7, 9, 10], kurdi=[0, 1, 3, 5, 7, 8, 10], rast=[0, 2, 4, 5, 7, 9, 11])

EZGI.update({
 'mozart331': (3, 0, 66, "E4:.75 F4:.25 E4:.5 G4:1 G4:.5 | D4:.75 E4:.25 D4:.5 F4:1 F4:.5 | C4:1 C4:.5 D4:1 D4:.5 | E4:1 G4:.5 F4:.5 E4:.5 D4:.5 | E4:.75 F4:.25 E4:.5 G4:1 G4:.5 | D4:.75 E4:.25 D4:.5 F4:1 F4:.5 | C4:1 D4:.5 E4:1 F4:.5 | E4:1 D4:.5 C4:1.5",
               "C G Am/G C/G C G Am/F G/C"),
 'londonderry': (4, 1.5, 62, "B3:.5 C4:.5 D4:.5 | E4:1.5 D4:.5 E4:.5 A4:.5 G4:.5 E4:.5 | D4:.5 C4:.5 A3:1.5 C4:.5 E4:.5 F4:.5 | G4:1.5 A4:.5 G4:.5 E4:.5 C4:.5 E4:.5 | D4:2.5 B3:.5 C4:.5 D4:.5 | E4:1.5 D4:.5 E4:.5 A4:.5 G4:.5 E4:.5 | D4:.5 C4:.5 A3:1.5 B3:.5 C4:.5 D4:.5 | E4:1.5 F4:.5 E4:.5 D4:.5 C4:.5 D4:.5 | C4:2.5 G4:.5 A4:.5 B4:.5 | C5:1.5 B4:.5 B4:.5 A4:.5 G4:.5 A4:.5 | G4:.5 E4:.5 C4:1.5 G4:.5 A4:.5 B4:.5 | C5:1.5 B4:.5 B4:.5 A4:.5 G4:.5 E4:.5 | D4:2.5 G4:.5 G4:.5 G4:.5 | E5:1.5 D5:.5 D5:.5 C5:.5 A4:.5 C5:.5 | G4:.5 E4:.5 C4:1.5 B3:.5 C4:.5 D4:.5 | E4:.5 A4:.5 G4:.5 E4:.5 D4:.5 C4:.5 A3:.5 B3:.5 | C4:2.5",
                 "C F/Am C G C F/Am C/G C C/F C/Am C/F G C/F C/Am C/G C"),
 'skye': (3, 0, 64, "G4:.75 A4:.25 G4:.5 C5:1 C5:.5 | D5:.75 E5:.25 D5:.5 G5:1.5 | E5:.75 D5:.25 E5:.5 C5:1 C5:.5 | A4:1.5 G4:1.5 | G4:.75 A4:.25 G4:.5 C5:1 C5:.5 | D5:.75 E5:.25 D5:.5 G5:1.5 | E5:.75 D5:.25 E5:.5 C5:1 C5:.5 | C5:3 | E5:.75 C5:.25 E5:.5 E5:1.5 | D5:.75 A4:.25 D5:.5 D5:1.5 | C5:.75 A4:.25 C5:.5 C5:1 C5:.5 | A4:3 | E5:.75 C5:.25 E5:.5 E5:1.5 | D5:.75 A4:.25 D5:.5 D5:1.5 | C5:.75 A4:.25 C5:.5 C5:1 C5:.5 | A4:1.5 G4:1.5",
          "C G Am F/C C G Am/G C Am Dm Am F Am Dm Am F/G"),
 'humoresk': (4, 0, 58, "C4:.75 D4:.25 C4:.75 D4:.25 E4:.75 G4:.25 A4:.75 G4:.25 | C5:.75 B4:.25 D5:.75 C5:.25 B4:.75 D5:.25 C5:.75 A4:.25 | G4:.75 G4:.25 A4:.75 G4:.25 C5:.75 A4:.25 G4:.75 E4:.25 | D4:4 | C4:.75 D4:.25 C4:.75 D4:.25 E4:.75 G4:.25 A4:.75 G4:.25 | C5:.75 B4:.25 D5:.75 C5:.25 B4:.75 D5:.25 C5:.75 A4:.25 | G4:.75 G4:.25 C5:.75 C4:.25 D4:1 G4:1 | C4:4",
              "C F/Am C G C F/Am C/G C"),
 'bahar': (4, 1, 76, "C5:1 | E5:1 E5:1 E5:1 D5:.5 C5:.5 | G5:3 G5:.5 F5:.5 | E5:1 E5:1 E5:1 D5:.5 C5:.5 | G5:3 G5:.5 F5:.5 | E5:1 F5:.5 G5:.5 F5:1 E5:1 | D5:3 C5:1 | E5:1 E5:1 E5:1 D5:.5 C5:.5 | G5:3 G5:.5 F5:.5 | E5:1 E5:1 E5:1 D5:.5 C5:.5 | G5:3 G5:.5 F5:.5 | E5:1 F5:.5 G5:.5 F5:1 E5:1 | D5:3",
           "C C C C C/F G C C C C C/F G"),
 'koral': (3, 0, 62, "r:.3333 G4:.3333 A4:.3334 B4:.3333 D5:.3333 C5:.3334 C5:.3333 E5:.3333 D5:.3334 | D5:.3333 G5:.3333 F#5:.3334 G5:.3333 D5:.3333 B4:.3334 G4:.3333 A4:.3333 B4:.3334 | C5:.3333 D5:.3333 E5:.3334 D5:.3333 C5:.3333 B4:.3334 A4:.3333 B4:.3333 G4:.3334 | F#4:.3333 G4:.3333 A4:.3334 D4:.3333 F#4:.3333 A4:.3334 C5:.3333 B4:.3333 A4:.3334 | B4:.3333 G4:.3333 A4:.3334 B4:.3333 D5:.3333 C5:.3334 C5:.3333 E5:.3333 D5:.3334 | D5:.3333 G5:.3333 F#5:.3334 G5:.3333 D5:.3333 B4:.3334 G4:.3333 A4:.3333 B4:.3334 | E4:.3333 D5:.3333 C5:.3334 B4:.3333 A4:.3333 G4:.3334 D4:.3333 G4:.3333 F#4:.3334 | G4:3",
           "G G Am D G G C/D G"),
 'surpriz': (4, 0, 74, "C4:1 C4:1 E4:1 E4:1 | G4:1 G4:1 E4:2 | F4:1 F4:1 D4:1 D4:1 | B3:1 B3:1 G3:2 | C4:1 C4:1 E4:1 E4:1 | G4:1 G4:1 E4:2 | C5:1 C5:1 F#4:1 F#4:1 | G4:4",
             "C C G G C C Am/D7 G"),
 'tuna': (3, 1, 92, "C4:1 | C4:1 E4:1 G4:1 | G4:2 G5:1 | G5:2 E5:1 | E5:2 C4:1 | C4:1 E4:1 G4:1 | G4:2 G5:1 | G5:2 F5:1 | F5:2 B3:1 | B3:1 D4:1 A4:1 | A4:2 A5:1 | A5:2 F5:1 | F5:2 B3:1 | B3:1 D4:1 A4:1 | A4:2 A5:1 | A5:2 E5:1 | E5:2",
          "C C C C C C G G G G G G G G C C"),
 'bonnie': (3, 1, 78, "G3:1 | E4:1.5 D4:.5 C4:1 | D4:1 C4:1 A3:1 | G3:1 E3:2 | E3:2 G3:1 | E4:1.5 D4:.5 C4:1 | C4:1 B3:1 C4:1 | D4:3 | D4:2 G3:1 | E4:1.5 D4:.5 C4:1 | D4:1 C4:1 A3:1 | G3:1 E3:2 | E3:2 G3:1 | A3:1 D4:1 C4:1 | B3:1 A3:1 B3:1 | C4:3 | C4:3 | G3:3 | C4:3 | A3:3 | D4:2 C4:1 | B3:1 B3:1 B3:1 | B3:1 A3:1 B3:1 | C4:1 D4:1 E4:1 | C4:3 | G3:3 | C4:3 | A3:3 | D4:2 C4:1 | B3:1 B3:1 B3:1 | B3:1 A3:1 B3:1 | C4:3 | C4:2",
            "C F C C C C G G C F C C F G C C C C F F G G C C C C F F G G C C"),
 'clementine': (3, 1, 82, "C4:.5 C4:.5 | C4:1 G3:1 E4:.5 E4:.5 | E4:1 C4:1 C4:.5 E4:.5 | G4:1.5 G4:.5 F4:.5 E4:.5 | D4:2 D4:.5 E4:.5 | F4:1 F4:1 E4:.5 D4:.5 | E4:1 C4:1 C4:.5 E4:.5 | D4:1.5 G3:.5 B3:.5 D4:.5 | C4:2",
                "C C C G G C G C"),
 'eskidost': (4, 1, 72, "G3:1 | C4:1.5 C4:.5 C4:1 E4:1 | D4:1.5 C4:.5 D4:1 E4:1 | C4:1.5 C4:.5 E4:1 G4:1 | A4:3 A4:1 | G4:1.5 E4:.5 E4:1 C4:1 | D4:1.5 C4:.5 D4:1 E4:1 | C4:1.5 A3:.5 A3:1 G3:1 | C4:3 A4:1 | G4:1.5 E4:.5 E4:1 C4:1 | D4:1.5 C4:.5 D4:1 A4:1 | G4:1.5 E4:.5 E4:1 G4:1 | A4:3 A4:1 | G4:1.5 E4:.5 E4:1 C4:1 | D4:1.5 C4:.5 D4:1 E4:1 | C4:1.5 A3:.5 A3:1 G3:1 | C4:3",
              "C G C F C G F/G C C G C F C G F/G C"),
 'sakura': (4, 0, 62, "A4:1 A4:1 B4:2 | A4:1 A4:1 B4:2 | A4:1 B4:1 C5:1 B4:1 | A4:1 B4:.5 A4:.5 F4:2 | E4:1 C4:1 E4:1 F4:1 | E4:1 E4:.5 C4:.5 B3:2 | A4:1 B4:1 C5:1 B4:1 | A4:1 B4:.5 A4:.5 F4:2 | E4:1 C4:1 E4:1 F4:1 | E4:1 E4:.5 C4:.5 B3:2 | A4:1 A4:1 B4:2 | A4:1 A4:1 B4:2 | E4:1 F4:1 B4:.5 A4:.5 F4:1 | E4:4",
            "Am Am Am F Am Em Am F Am Em Am Am F Am"),
 'yasemin': (4, 0, 66, "E4:1 E4:.5 G4:.5 A4:.5 C5:.5 C5:.5 A4:.5 | G4:1 G4:.5 A4:.5 G4:2 | E4:1 E4:.5 G4:.5 A4:.5 C5:.5 C5:.5 A4:.5 | G4:1 G4:.5 A4:.5 G4:2 | G4:1 G4:1 G4:1 E4:.5 G4:.5 | A4:1 A4:1 G4:2 | E4:1 D4:.5 E4:.5 G4:1 E4:.5 D4:.5 | C4:1 C4:.5 D4:.5 C4:2 | E4:.5 D4:.5 C4:.5 E4:.5 D4:1.5 E4:.5 | G4:1 A4:.5 C5:.5 G4:2 | D4:1 E4:.5 G4:.5 D4:.5 E4:.5 C4:.5 A3:.5 | G3:2 A3:1 C4:1 | D4:1.5 E4:.5 C4:.5 D4:.5 C4:.5 A3:.5 | G3:4",
             "C C C C C F/C C/G C C/G C G/Am G/F G/Am C"),
 'kir': (3, 1, 80, "G3:1 | G3:1 C4:1 D4:1 | E4:2 C4:.5 B3:.5 | A3:1 F4:1 F4:1 | F4:2 F4:.5 F4:.5 | G4:1 C4:1 C4:1 | C4:1 B3:1 C4:1 | D4:3 | D4:2 G3:1 | G3:1 C4:1 D4:1 | E4:2 C4:.5 B3:.5 | A3:1 F4:1 F4:1 | F4:2 F4:.5 F4:.5 | E4:1 D4:1 C4:1 | B3:1 C4:1 D4:1 | C4:3 | C4:2",
         "C C F F C C G G C C F F C G C C"),
})


def gymno(hedef=140):
    m = Miks(hedef+30); q = 60/66; t = .4; bas = [('G2', ('B3', 'D4', 'F#4')), ('D2', ('A3', 'C#4', 'F#4'))]
    ez = [(4, 1, 'F#5'), (4, 2, 'A5'), (5, 0, 'G5'), (5, 1, 'F#5'), (5, 2, 'C#5'), (6, 0, 'B4'), (6, 1, 'C#5'), (6, 2, 'D5'), (7, 0, 'A4'), (8, 0, 'F#4')]
    for tur in range(4):
        for b in range(12):
            B, A = bas[b % 2]; x = t+b*3*q
            m.nota('bas', midi(B)+12, x, 3*q, .5); m.nota('ped', midi(B)+24, x, 3*q, .16)
            for a in A: m.nota('piyano', midi(a), x+q, 2*q, .26, -.2)
        for b, v, n in ez: m.nota('piyano' if tur % 2 == 0 else 'cam', midi(n), t+(b*3+v)*q, (6 if b == 8 else 3 if b == 7 else 1)*q, .62, .15)
        t += 36*q
    return m, t+3, .32


S.gymno = gymno
KAMU, OZ, SENT, N_, M_, D_, B_ = S.KAMU, S.OZ, S.SENT, S.N_, S.M_, S.D_, S.B_

# ---- kamu malı ninni ve ezgiler
ekle('n17', 'Vadideki Ev', N_, 'Geniş bir İrlanda ezgisi, gitar ve ney tınısı.', KAMU+' (Londonderry ezgisi, 1855)', lambda: klasik('londonderry', ('gitar', 'ney'), 2, 58, oct_=0, eslik='gitar'))
ekle('n18', 'Adaya Yolculuk', N_, 'Kayık gibi sallanan İskoç ezgisi.', KAMU+' (İskoç halk ezgisi, 1884)', lambda: klasik('skye', ('kutu', 'cam'), 0, 58, oct_=0))
ekle('n19', 'Mozart’tan Yumuşak Tema', N_, 'La majör sonatın sakin teması, müzik kutusuyla.', KAMU+' (W. A. Mozart, 1784)', lambda: klasik('mozart331', ('kutu', 'arp'), 2, 56))
ekle('n20', 'Kiraz Çiçekleri', N_, 'Japon halk ezgisi, arp ile.', KAMU+' (Japon halk ezgisi)', lambda: klasik('sakura', ('arp', 'ney'), 0, 56, oct_=0))
ekle('n21', 'Yasemin Kokusu', N_, 'Çin halk ezgisi, kalimba ve cam sesiyle.', KAMU+' (Çin halk ezgisi, 18. yy)', lambda: klasik('yasemin', ('kalimba', 'cam'), 0, 60))
ekle('n22', 'Denizin Ötesi', N_, 'Üç vuruşlu, sallanan bir ezgi.', KAMU+' (İskoç halk ezgisi, 1881)', lambda: klasik('bonnie', ('gitar', 'kutu'), 3, 70, oct_=12, eslik='gitar'))
ekle('n23', 'Kır Evi', N_, 'Geniş çayırları anlatan sakin bir ezgi.', KAMU+' (Amerikan halk ezgisi, 1873)', lambda: klasik('kir', ('gitar', 'celesta'), 3, 68, oct_=12, eslik='gitar'))
ekle('n24', 'Eski Dostlar', N_, 'Tanıdık İskoç ezgisinin ninni hâli.', KAMU+' (İskoç halk ezgisi, 1799)', lambda: klasik('eskidost', ('koro', 'kutu'), 3, 60, oct_=12))
ekle('n25', 'Minik Yıldız – Mırıltı', N_, 'Yumuşak koro tınısı, mırıldanır gibi.', KAMU+' (Fransız halk ezgisi, 18. yy)', lambda: klasik('yildiz', 'koro', 5, 62, oct_=0))
ekle('n26', 'Minik Yıldız – Arp', N_, 'Aynı ezginin ağır arp yorumu.', KAMU+' (Fransız halk ezgisi, 18. yy)', lambda: klasik('yildiz', ('arp', 'cam'), 2, 58, oct_=12))
ekle('n27', 'Brahms Ninnisi – Mırıltı', N_, 'Sevilen ninni, koro tınısıyla.', KAMU+' (J. Brahms, 1868)', lambda: klasik('brahms', ('koro', 'cam'), 3, 58, oct_=0))
ekle('n28', 'Brahms Ninnisi – Gitar', N_, 'Sıcak naylon telli gitar yorumu.', KAMU+' (J. Brahms, 1868)', lambda: klasik('brahms', 'gitar', 0, 60, oct_=0, eslik='gitar'))
ekle('n29', 'Sus Bebeğim – Gitar', N_, 'Halk ninnisinin gitarla yorumu.', KAMU+' (Amerikan halk ninnisi)', lambda: klasik('sus', ('gitar', 'koro'), 4, 64, eslik='gitar'))
# ---- özgün ninniler
OZL = [
 ('n30', 'Hicaz Ninni', 'Anadolu’nun hicaz tınısında, ney sesiyle.', 211, 57, 'hicaz', ('A Bb Gm A', 'Dm Gm Bb A'), 54, 3, ['ney', 'arp'], 0, .34),
 ('n31', 'Hüseyni Ninni', 'Bozkır türkülerini andıran sıcak bir ninni.', 223, 57, 'huseyni', ('Am G D Am', 'C G Em Am'), 60, 4, ['ney', 'gitar'], 0, .3),
 ('n32', 'Kürdî Ninni', 'Yumuşak ve biraz hüzünlü.', 227, 57, 'kurdi', ('Am Bb Gm Am', 'F Gm Bb Am'), 56, 3, ['gitar', 'koro'], 0, .32),
 ('n33', 'Rast Ninni', 'Ferah ve huzurlu.', 229, 60, 'rast', ('C F G C', 'Am Dm G C'), 60, 4, ['ney', 'kutu'], 0, .3),
 ('n34', 'Zeytin Dalı', 'Ege rüzgârı gibi hafif gitar.', 233, 62, 'huseyni', ('Dm C G Dm', 'F C Am Dm'), 62, 3, ['gitar', 'cam'], 0, .3),
 ('n35', 'Kapadokya Gecesi', 'Ağır, geniş ve yıldızlı.', 239, 55, 'nihavent', ('Gm Cm D Gm', 'Eb F Bb D'), 52, 4, ['ney', 'celesta'], 0, .4),
 ('n36', 'Tüy Gibi', 'Çok hafif çanlar.', 241, 65, 'major', ('F Dm Bb C', 'Bb F Gm C'), 56, 3, ['celesta', 'cam'], 0, .42),
 ('n37', 'Mırıl Mırıl', 'Baştan sona yumuşak koro tınısı.', 251, 60, 'major', ('C G Am F', 'F C F G'), 58, 4, ['koro'], 0, .34),
 ('n38', 'Süt Liman', 'Durgun deniz gibi yavaş arp.', 257, 58, 'major', ('Bb F Gm Eb', 'Eb Bb Cm F'), 52, 4, ['arp', 'cam'], 0, .4),
 ('n39', 'Pencerede Kar', 'Kış gecesi için müzik kutusu.', 263, 64, 'minor', ('Em C G D', 'Am Em C D'), 60, 3, ['kutu', 'cam'], 0, .36),
 ('n40', 'Minik Ayak İzleri', 'Kalimbayla tatlı bir yürüyüş.', 269, 60, 'major', ('C Em F G', 'Am F Dm G'), 64, 4, ['kalimba', 'gitar'], 0, .26),
 ('n41', 'Papatya', 'Aydınlık ve sade.', 271, 62, 'major', ('D A Bm G', 'G D Em A'), 62, 3, ['kutu', 'gitar'], 0, .3),
 ('n42', 'Büyükannenin Koltuğu', 'Sallanan sandalye temposunda piyano.', 277, 56, 'major', ('Ab Fm Bbm Eb', 'Bbm Eb Ab Fm'), 56, 3, ['piyano', 'celesta'], 0, .3),
 ('n43', 'Işık Kapanınca', 'Az notalı, uzun yankılı.', 281, 57, 'major', ('A E F#m D', 'D A Bm E'), 48, 4, ['cam', 'arp'], 0, .44),
 ('n44', 'Yorgun Serçe', 'Günün sonunda dinlenen bir ezgi.', 283, 59, 'dor', ('Bm A G Bm', 'D A Em Bm'), 58, 3, ['fluet', 'gitar'], 0, .32),
 ('n45', 'Battaniye', 'Sıcacık, kalın zeminli.', 293, 53, 'major', ('F Bb F C', 'Dm Bb Gm C'), 54, 4, ['koro', 'piyano'], 12, .3),
 ('n46', 'Ayın Beşiği', 'Beşik sallanır gibi iki yana.', 307, 60, 'major', ('C Am Dm G', 'F G Em Am'), 54, 3, ['kutu', 'koro'], 0, .34),
 ('n47', 'Uzak Tren', 'Uzaktan gelen yumuşak piyano.', 311, 55, 'major', ('G D Em C', 'C G Am D'), 60, 4, ['piyano', 'cam'], 0, .36),
 ('n48', 'Son Yıldız', 'Uykuya geçiş için çok yavaş.', 313, 62, 'lidya', ('D E D A', 'Bm E D D'), 46, 4, ['celesta', 'cam'], 0, .46),
 ('n49', 'Annemin Sesi', 'Koro tınısı ve arp ile sıcak bir ninni.', 317, 57, 'major', ('A D A E', 'F#m D Bm E'), 58, 3, ['koro', 'arp'], 0, .32),
 ('n50', 'İyi Geceler Dünya', 'Günü kapatan ninni.', 331, 60, 'major', ('C F Am G', 'F C Dm G'), 56, 4, ['kutu', 'koro', 'arp'], 0, .34),
]
for id, ad, ac, sd, kok, dz, il, bpm, olc, cal, oc, isl in OZL:
    ekle(id, ad, N_, ac, OZ, lambda a=(sd, kok, dz, il, bpm, olc, cal), oc=oc, isl=isl: ozgun(*a, oct_=oc, islak=isl, eslik='gitar' if 'gitar' in a[6] else 'arp'))
# ---- melodiler
ekle('m13', 'Bach – Akan Su', M_, 'Kesintisiz akan üçlemeler.', KAMU+' (J. S. Bach, 1723)', lambda: klasik('koral', ('kutu', 'arp'), 0, 54, oct_=0))
ekle('m14', 'Bahar – Yavaş', M_, 'Vivaldi’nin Bahar’ı, sakin tempoda.', KAMU+' (A. Vivaldi, 1725)', lambda: klasik('bahar', ('celesta', 'kutu'), 0, 66, oct_=0))
ekle('m15', 'Sürpriz Senfoni – Yavaş', M_, 'Haydn’ın tanıdık teması, sürprizsiz.', KAMU+' (J. Haydn, 1791)', lambda: klasik('surpriz', ('kalimba', 'celesta'), 5, 64))
ekle('m16', 'Humoresk', M_, 'Hafifçe zıplayan sevimli tema.', KAMU+' (A. Dvořák, 1894)', lambda: klasik('humoresk', ('piyano', 'kutu'), 5, 48))
ekle('m17', 'Mavi Tuna – Ninni', M_, 'Ünlü valsin yavaş müzik kutusu hâli.', KAMU+' (J. Strauss II, 1867)', lambda: klasik('tuna', ('kutu', 'arp'), 2, 84, oct_=0))
ekle('m18', 'Gymnopédie No. 1', M_, 'Açılış bölümü, çok ağır piyano.', KAMU+' (E. Satie, 1888)', gymno)
ekle('m19', 'Madenci Kızı', M_, 'Neşeli halk ezgisinin yavaş hâli.', KAMU+' (Amerikan halk ezgisi, 1884)', lambda: klasik('clementine', ('kalimba', 'gitar'), 5, 72, eslik='gitar'))
ekle('m20', 'Portakal Bahçesi', M_, 'Gitar ile sıcak bir akşamüstü.', OZ, lambda: ozgun(337, 57, 'huseyni', ('Am Dm G C', 'F G Em Am'), 72, 4, ['gitar'], eslik='gitar'))
ekle('m21', 'Bulut Sayma', M_, 'Hayal kurmak için geniş sesler.', OZ, lambda: ozgun(347, 60, 'lidya', ('C D C G', 'Am D C C'), 54, 4, ['cam', 'celesta'], islak=.45))
ekle('m22', 'Yağmurdan Sonra', M_, 'Damla damla kalimba.', OZ, lambda: ozgun(349, 62, 'major', ('D G Bm A', 'G D Em A'), 76, 4, ['kalimba', 'celesta'], islak=.34))
ekle('m23', 'Akşam Yürüyüşü', M_, 'Sakin piyano ve flüt.', OZ, lambda: ozgun(353, 58, 'major', ('Bb Eb Cm F', 'Gm Eb Bb F'), 66, 4, ['piyano', 'fluet']))
ekle('m24', 'Kitap Saati', M_, 'Birlikte kitap okurken arka plan için.', OZ, lambda: ozgun(359, 55, 'major', ('G Em Am D', 'C D Bm Em'), 60, 4, ['gitar', 'piyano'], eslik='gitar'))

_eski = S.dogal


def dogal(ad, sure=48):
    r = np.random.default_rng(zlib.crc32(ad.encode())); n = SR*sure; g = lambda us=1: _gur(r, n, us); zt = np.arange(n)/SR
    if ad == 'cadir':
        ch = []
        for _ in 'ab':
            y = .5*_bant(g(1), 200, 3000)*_yavas(r, n, 7, .7, 1)
            for _ in range(sure*30):
                t = _t(.05); f = r.uniform(300, 900); _ekle(y, r.integers(n), np.sin(PI2*f*t)*np.exp(-t*90)*r.uniform(.4, 2.6))
            ch.append(y)
        return ch
    if ad == 'selale': return [_bant(g(.9), 90, 7000)*_yavas(r, n, 11, .9, 1)+.5*_bant(g(1.8), 40, 400) for _ in 'ab']
    if ad == 'canlar':
        L = .10*_bant(g(1), 90, 700)*_yavas(r, n, 6, .5, 1); R = .10*_bant(g(1), 90, 700)*_yavas(r, n, 6, .5, 1)
        for _ in range(int(sure*.9)):
            f = S.hz(r.choice([79, 81, 84, 86, 88, 91])); t = _t(4); y = (np.sin(PI2*f*t)*np.exp(-t*1.1)+.4*np.sin(PI2*f*2.76*t)*np.exp(-t*2.6))*np.minimum(1, t/.003)*r.uniform(.25, .7); p = r.random(); i = r.integers(n)
            _ekle(L, i, y*np.cos(p*np.pi/2)); _ekle(R, i, y*np.sin(p*np.pi/2))
        return L, R
    if ad == 'kurbaga':
        L, R = [.22*_bant(g(1.3), 90, 900) for _ in 'ab']
        for c, (f, per, p) in enumerate(((520, 2.4, .25), (640, 3.0, .7), (430, 4.0, .5))):
            k = round(sure/per)
            for i in range(k):
                for z in range(2):
                    t = _t(.26); y = np.sin(PI2*f*t*(1+.05*t))*(.5+.5*np.sign(np.sin(PI2*38*t)))*np.sin(np.pi*t/.26)**1.2*(.45-.08*c); y = np.convolve(y, np.ones(24)/24, 'same')
                    j = (i*sure/k+z*.36+c*.7)*SR; _ekle(L, j, y*(1-p)); _ekle(R, j, y*p)
        return L, R
    if ad == 'rahim':
        k = round(sure*72/60); w = .5+.5*np.sin(PI2*k*np.arange(n)/n-1); y = _bant(g(1.6), 60, 520)*(.35+.65*w**2)
        for i in range(k):
            t = _t(.2); _ekle(y, i*n/k, np.sin(PI2*55*t*(1-.4*t))*np.exp(-t*19)*np.minimum(1, t/.012)*2.6)
        return y, np.roll(y, 60)
    if ad == 'sss':
        per = 2.4; k = round(sure/per); f = (np.arange(n)/n*k) % 1; e = np.clip(f/.14, 0, 1)*np.clip((.74-f)/.22, 0, 1); e = e**1.3
        return [_bant(g(.4), 1100, 6800)*(.05+.95*e) for _ in 'ab']
    if ad == 'mirilti':
        k = round(sure/3.2); f = (np.arange(n)/n*k) % 1; ic = f < .5; e = np.where(ic, np.sin(np.pi*f/.5), .75*np.sin(np.pi*(f-.5)/.5))**.6; hzz = 25+1.5*np.where(ic, 1, -1); ph = PI2*np.cumsum(hzz)/SR; ph *= round(ph[-1]/PI2)*PI2/ph[-1]
        dar = (.5+.5*np.sin(ph))**5; y = _bant(_bant(g(1), 50, 900)*dar+.35*dar, 40, 700)*e; return y, np.roll(y, 120)
    if ad == 'saat':
        y = .05*_bant(g(1.5), 60, 900)
        for i in range(sure):
            t = _t(.06); f = 2100 if i % 2 else 1700; _ekle(y, i*SR, (np.sin(PI2*f*t)*np.exp(-t*160)+.6*np.sin(PI2*420*t)*np.exp(-t*90))*2.2)
        return y, np.roll(y, 30)
    if ad == 'araba':
        h = sum(np.sin(PI2*round(f*sure)/sure*zt+f)*a for f, a in ((46, .6), (92, .3), (138, .12))); return [_bant(g(1.7), 40, 900)*_yavas(r, n, 9, .85, 1)+h*.8 for _ in 'ab']
    if ad == 'camasir':
        k = round(sure/1.5); e = .6+.4*np.sin(PI2*k*np.arange(n)/n)**2; h = np.sin(PI2*round(60*sure)/sure*zt)*.3; return [_bant(g(1.1), 90, 2200)*e+h for _ in 'ab']
    if ad == 'ucak':
        h = sum(np.sin(PI2*round(f*sure)/sure*zt+f)*a for f, a in ((88, .35), (131, .2))); return [_bant(g(1.3), 60, 3200)+h for _ in 'ab']
    if ad == 'orman':
        L, R = _eski('ruzgar', sure); a, b = _eski('kuslar', sure); f = lambda x: x/np.std(x); return f(L)*.6+f(a)*.5, f(R)*.6+f(b)*.5
    if ad == 'okyanusgece':
        L, R = _eski('dalga', sure); a, b = _eski('gece', sure); f = lambda x: x/np.std(x); return f(L)+f(a)*.22, f(R)+f(b)*.22
    return _eski(ad, sure)


S.dogal = dogal
for i, (a, ad, ac) in enumerate([('cadir', 'Çadırda Yağmur', 'Kumaşa vuran tok damlalar.'), ('selale', 'Şelale', 'Uzaktan gelen güçlü su sesi.'), ('orman', 'Orman', 'Yapraklarda rüzgâr ve kuşlar.'),
                                ('kurbaga', 'Göl Kenarı', 'Gece kurbağaları.'), ('canlar', 'Rüzgâr Çanı', 'Bahçede hafifçe çalan çanlar.'), ('okyanusgece', 'Sahilde Gece', 'Dalgalar ve cırcır böcekleri.')], 8):
    ekle(f'd{i:02d}', ad, D_, ac, SENT, lambda a=a: a)
for i, (a, ad, ac) in enumerate([('rahim', 'Anne Karnı', 'Nabızla dalgalanan boğuk ses.'), ('sss', 'Şşş Şşş', 'Düzenli “şşş” sesi.'), ('mirilti', 'Kedi Mırıltısı', 'Uyuyan bir kedi gibi.'), ('saat', 'Eski Saat', 'Yavaş tik tak.'),
                                ('araba', 'Araba Yolculuğu', 'Uzun yolda motor uğultusu.'), ('camasir', 'Çamaşır Makinesi', 'Düzenli dönen tambur.'), ('ucak', 'Uçak Kabini', 'Sürekli ve derin uğultu.')], 9):
    ekle(f'g{i:02d}', ad, B_, ac, SENT, lambda a=a: a)

# ---- eşlik sözleri (özgün; Bebeğim ve Biz için yazıldı)
SOZ = {
 ('n01', 'n25', 'n26'): "Yıldız ışır usulca\nGece iner bahçeye\nAy Dede de gülümser\nRüyalar seni bekler\nYıldız ışır usulca\nUyku konsun gözüne",
 ('n07',): "Uyu bebek, uyu bebek\nAy çıktı, ay çıktı\nKuşlar yuvasında\nKuşlar yuvasında\nSen de yum, sen de yum",
 ('n04',): "Ay doğar pencereye\nIşığı serin\nYastığın bulut olsun\nUykun da derin\nAnnen burada, baban burada\nKorkma küçüğüm\nSabah olunca yine\nGülsün bu yüzün",
 ('n02', 'n03', 'n27', 'n28'): "Gözlerin ağır ağır\nKapanıyor artık\nBattaniyen sıcacık\nHer yer karanlık\nBen hep yanındayım\nSen rahat uyu\nSabah güneş doğunca\nÖperim yüzünü",
 ('n05', 'n29'): "Sus bebeğim, gece oldu\nGökyüzü yıldızla doldu\nBir kedi geçti usul usul\nBıyığında gümüş bir pul\nBir de baykuş dalda oturur\nSen uyuyunca o da durur",
 ('n06',): "Çek kürekleri yavaşça\nSu bizi taşır\nUyku denen adaya\nKayık yanaşır",
 ('n16',): "Salla salla beşiği\nRüzgâr açsın eşiği\nDışarıda kar olsa da\nEvimizin var ışığı",
 ('n12',): "Kokum yastığında kalsın\nElim elinde dursun\nBugün de çok büyüdün sen\nUykun yumuşak olsun",
 ('n13',): "Babanın omzu geniş\nBaşını koy üstüne\nBugünden kalan her ses\nKarışsın gülüşüne",
 ('n14',): "Ay Dede, Ay Dede\nLambanı kıs biraz\nBizim evde minik biri\nEsniyor, uykusu az\nAy Dede, Ay Dede\nPerdeden bak bize\nBir avuç yıldız bırak\nBeşiğin üstüne",
 ('n49',): "Sesim sana yorgan olsun\nGece uzun, yol kısa\nBen buradayım, uyu sen\nRüyan bitse de sonsa da",
 ('n50',): "İyi geceler pencere\nİyi geceler ağaç\nİyi geceler minik ayak\nYarın yine koşacak\nİyi geceler dünya\nİyi geceler sana",
}
S.SOZ = {i: s for k, s in SOZ.items() for i in k}
S.SOZ['n49'] = "Sesim sana yorgan olsun\nGece uzun, yol kısa\nBen buradayım, uyu sen\nGün doğunca kalk usulca"
