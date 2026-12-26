"""Bebeğim ve Biz – özgün ses kütüphanesi üretimi.

Bütün sesler bu dosyadaki kodla sentezlenir; hazır kayıt ya da örnek (sample) kullanılmaz.
Klasik ezgilerin bestecileri/kaynakları kamu malıdır. Diğerleri özgün üretimdir.
Kullanım: python3 ses.py <çıktı_klasörü> [id ...]
"""
import json, os, subprocess, sys, zlib
import numpy as np
from scipy.signal import fftconvolve, butter, sosfilt, sosfiltfilt

SR = 44100
N = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}


def midi(s):
    i = 1
    v = N[s[0]]
    while s[i] in '#b':
        v += 1 if s[i] == '#' else -1
        i += 1
    return v + 12 * (int(s[i:]) + 1)


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


# ---------------------------------------------------------------- çalgılar
def _t(d):
    return np.arange(int(SR * d)) / SR


def kutu(f, d, v):  # müzik kutusu
    t = _t(3.2)
    y = np.sin(2*np.pi*f*t)*np.exp(-t*1.7) + .34*np.sin(2*np.pi*f*3.0*t)*np.exp(-t*4.5) \
        + .13*np.sin(2*np.pi*f*5.8*t)*np.exp(-t*10) + .10*np.sin(2*np.pi*f*2.001*t)*np.exp(-t*2.6)
    y *= np.minimum(1, t/.003)
    return y*v*.62


def arp(f, d, v):  # arp / yumuşak tel
    t = _t(3.4)
    y = 0
    for k in range(1, 9):
        if f*k > 9000:
            break
        y = y + np.sin(2*np.pi*f*k*t*(1+.00012*k*k))*np.exp(-t*(1.05+.62*k))/k**1.55
    y *= np.minimum(1, t/.006)
    return y*v*.72


def celesta(f, d, v):
    t = _t(2.8)
    y = np.sin(2*np.pi*f*t + 1.1*np.exp(-t*6)*np.sin(2*np.pi*f*4*t))*np.exp(-t*1.9)
    y += .25*np.sin(2*np.pi*2*f*t)*np.exp(-t*3)
    y *= np.minimum(1, t/.004)
    return y*v*.6


def kalimba(f, d, v):
    t = _t(2.2)
    y = np.sin(2*np.pi*f*t)*np.exp(-t*2.4) + .22*np.sin(2*np.pi*f*2*t)*np.exp(-t*5) \
        + .10*np.sin(2*np.pi*f*6.2*t)*np.exp(-t*22)
    y *= np.minimum(1, t/.004)
    return y*v*.8


def piyano(f, d, v):
    t = _t(max(2.6, d*1.2+1.2))
    y = 0
    for k in range(1, 11):
        if f*k > 7000:
            break
        y = y + np.sin(2*np.pi*f*k*t*np.sqrt(1+.0003*k*k)+k)*np.exp(-t*(.75+.42*k))/k**1.75
    y *= np.minimum(1, t/.007)
    return y*v*.62


def fluet(f, d, v):
    t = _t(d+.35)
    vib = .0035*np.sin(2*np.pi*4.6*t)*np.minimum(1, t/.5)
    ph = 2*np.pi*np.cumsum(f*(1+vib))/SR
    e = np.minimum(1, t/.09)*np.clip((d+.35-t)/.3, 0, 1)
    return (np.sin(ph)+.16*np.sin(2*ph)+.05*np.sin(3*ph))*e*v*.42


def ped(f, d, v):  # yumuşak zemin
    t = _t(d+1.4)
    e = np.minimum(1, t/.9)*np.clip((d+1.4-t)/1.4, 0, 1)
    y = 0
    for det in (-.0022, .0, .0024):
        y = y + np.sin(2*np.pi*f*(1+det)*t+det*900) + .22*np.sin(2*np.pi*2*f*(1+det)*t)
    return y/3*e*v*.34


def bas(f, d, v):
    t = _t(d+.6)
    e = np.minimum(1, t/.03)*np.exp(-t*.8)*np.clip((d+.6-t)/.4, 0, 1)
    return (np.sin(2*np.pi*f*t)+.18*np.sin(4*np.pi*f*t))*e*v*.5


CALGI = dict(kutu=kutu, arp=arp, celesta=celesta, kalimba=kalimba, piyano=piyano, fluet=fluet, ped=ped, bas=bas)


class Miks:
    def __init__(s, sure):
        s.L = np.zeros(int(SR*(sure+6)))
        s.R = s.L.copy()

    def nota(s, c, m, t, d, v=1., pan=0.):
        y = CALGI[c](hz(m), d, v)
        i = int(t*SR)
        if i >= len(s.L):
            return
        y = y[:len(s.L)-i]
        a = (pan+1)*np.pi/4
        s.L[i:i+len(y)] += y*np.cos(a)*1.2
        s.R[i:i+len(y)] += y*np.sin(a)*1.2


def yanki(L, R, sure=2.4, islak=.26, seed=3):
    r = np.random.default_rng(seed)
    n = int(SR*sure)
    t = np.arange(n)/SR
    out = []
    for x in (L, R):
        ir = r.standard_normal(n)*np.exp(-t*3.1/sure*2.2)*np.minimum(1, t/.02)
        ir = sosfilt(butter(2, [180, 4200], 'band', fs=SR, output='sos'), ir)
        ir /= np.sqrt(np.sum(ir**2))
        w = fftconvolve(x, ir)[:len(x)]
        out.append(x*(1-islak*.4)+w*islak)
    return out


# ---------------------------------------------------------------- klasik ezgiler
def oku(s):
    r = []
    for tok in s.replace('|', ' ').split():
        n, d = tok.split(':')
        r.append((None if n == 'r' else midi(n), float(d)))
    return r


AK = {'': (0, 4, 7), 'm': (0, 3, 7), '7': (0, 4, 10), 'dim': (0, 3, 6), 'maj7': (0, 4, 11)}


def akor(s):
    i = 2 if len(s) > 1 and s[1] in '#b' else 1
    kok = midi(s[:i]+'3')
    if kok > 55:
        kok -= 12
    return [kok+x for x in AK[s[i:]]]


# ad: (ölçü vuruşu, giriş vuruşu, bpm, ezgi, akorlar(her ölçüye bir ya da 'X/Y'))
EZGI = {
 'yildiz': (4, 0, 74, "C4:1 C4:1 G4:1 G4:1 | A4:1 A4:1 G4:2 | F4:1 F4:1 E4:1 E4:1 | D4:1 D4:1 C4:2 | G4:1 G4:1 F4:1 F4:1 | E4:1 E4:1 D4:2 | G4:1 G4:1 F4:1 F4:1 | E4:1 E4:1 D4:2 | C4:1 C4:1 G4:1 G4:1 | A4:1 A4:1 G4:2 | F4:1 F4:1 E4:1 E4:1 | D4:1 D4:1 C4:2",
            "C F/C F/C G/C C/F C/G C/F C/G C F/C F/C G/C"),
 'brahms': (3, 1, 66, "E4:.5 E4:.5 | G4:1.5 E4:.5 E4:1 | G4:2 E4:.5 G4:.5 | C5:1 B4:1.5 A4:.5 | A4:1 G4:1 D4:.5 E4:.5 | F4:1 D4:1 D4:.5 E4:.5 | F4:2 D4:.5 F4:.5 | B4:.5 A4:.5 G4:1 B4:1 | C5:2 C4:.5 C4:.5 | C5:2 A4:.5 F4:.5 | G4:2 E4:.5 C4:.5 | F4:1 G4:1 A4:1 | G4:2 C4:.5 C4:.5 | C5:2 A4:.5 F4:.5 | G4:2 E4:.5 C4:.5 | F4:1 E4:1 D4:1 | C4:2",
            "C C C C G G G C F C G C F C G C"),
 'tembel': (4, 0, 76, "C4:1 D4:1 E4:1 C4:1 | C4:1 D4:1 E4:1 C4:1 | E4:1 F4:1 G4:2 | E4:1 F4:1 G4:2 | G4:.5 A4:.5 G4:.5 F4:.5 E4:1 C4:1 | G4:.5 A4:.5 G4:.5 F4:.5 E4:1 C4:1 | C4:1 G3:1 C4:2 | C4:1 G3:1 C4:2",
            "C C C C C C G/C G/C"),
 'nese': (4, 0, 72, "E4:1 E4:1 F4:1 G4:1 | G4:1 F4:1 E4:1 D4:1 | C4:1 C4:1 D4:1 E4:1 | E4:1.5 D4:.5 D4:2 | E4:1 E4:1 F4:1 G4:1 | G4:1 F4:1 E4:1 D4:1 | C4:1 C4:1 D4:1 E4:1 | D4:1.5 C4:.5 C4:2 | D4:1 D4:1 E4:1 C4:1 | D4:1 E4:.5 F4:.5 E4:1 C4:1 | D4:1 E4:.5 F4:.5 E4:1 D4:1 | C4:1 D4:1 G3:2 | E4:1 E4:1 F4:1 G4:1 | G4:1 F4:1 E4:1 D4:1 | C4:1 C4:1 D4:1 E4:1 | D4:1.5 C4:.5 C4:2",
            "C G C G C G C G/C G/C G/C G/C Am/G C G C G/C"),
 'ayisigi': (4, 0, 72, "C4:1 C4:1 C4:1 D4:1 | E4:2 D4:2 | C4:1 E4:1 D4:1 D4:1 | C4:4 | C4:1 C4:1 C4:1 D4:1 | E4:2 D4:2 | C4:1 E4:1 D4:1 D4:1 | C4:4 | D4:1 D4:1 D4:1 D4:1 | A3:2 A3:2 | D4:1 C4:1 B3:1 A3:1 | G3:4 | C4:1 C4:1 C4:1 D4:1 | E4:2 D4:2 | C4:1 E4:1 D4:1 D4:1 | C4:4",
             "C C/G C/G C C C/G C/G C G Am D7 G C C/G C/G C"),
 'sus': (4, 1, 74, "G3:1 | E4:1 E4:.5 E4:.5 F4:1 E4:1 | D4:1 D4:2 G3:1 | D4:1 D4:.5 D4:.5 D4:1 E4:1 | C4:3 G3:1 | E4:1 E4:.5 E4:.5 F4:1 E4:1 | D4:1 D4:2 G3:1 | D4:1 D4:.5 D4:.5 D4:1 E4:1 | C4:3",
         "C G G C C G G C"),
 'yesilkol': (3, 1, 84, "A3:1 | C4:2 D4:1 | E4:1.5 F4:.5 E4:1 | D4:2 B3:1 | G3:1.5 A3:.5 B3:1 | C4:2 A3:1 | A3:1.5 G#3:.5 A3:1 | B3:2 G#3:1 | E3:2 A3:1 | C4:2 D4:1 | E4:1.5 F4:.5 E4:1 | D4:2 B3:1 | G3:1.5 A3:.5 B3:1 | C4:1.5 B3:.5 A3:1 | G#3:1.5 F#3:.5 G#3:1 | A3:3 | A3:3 | G4:3 | G4:1.5 F#4:.5 E4:1 | D4:2 B3:1 | G3:1.5 A3:.5 B3:1 | C4:2 A3:1 | A3:1.5 G#3:.5 A3:1 | B3:2 G#3:1 | E3:3 | G4:3 | G4:1.5 F#4:.5 E4:1 | D4:2 B3:1 | G3:1.5 A3:.5 B3:1 | C4:1.5 B3:.5 A3:1 | G#3:1.5 F#3:.5 G#3:1 | A3:3 | A3:2",
              "Am C G G Am Am E E Am C G G Am E Am Am C C G G Am Am E E C C G G Am E Am Am"),
 'menuet': (3, 0, 84, "D5:1 G4:.5 A4:.5 B4:.5 C5:.5 | D5:1 G4:1 G4:1 | E5:1 C5:.5 D5:.5 E5:.5 F#5:.5 | G5:1 G4:1 G4:1 | C5:1 D5:.5 C5:.5 B4:.5 A4:.5 | B4:1 C5:.5 B4:.5 A4:.5 G4:.5 | F#4:1 G4:.5 A4:.5 B4:.5 G4:.5 | A4:3 | D5:1 G4:.5 A4:.5 B4:.5 C5:.5 | D5:1 G4:1 G4:1 | E5:1 C5:.5 D5:.5 E5:.5 F#5:.5 | G5:1 G4:1 G4:1 | C5:1 D5:.5 C5:.5 B4:.5 A4:.5 | B4:1 C5:.5 B4:.5 A4:.5 G4:.5 | A4:1 B4:.5 A4:.5 G4:.5 F#4:.5 | G4:3",
            "G G C G Am G D D G G C G Am G D G"),
 'elise': (3, 1, 84, "E5:.5 D#5:.5 | E5:.5 D#5:.5 E5:.5 B4:.5 D5:.5 C5:.5 | A4:1.5 C4:.5 E4:.5 A4:.5 | B4:1.5 E4:.5 G#4:.5 B4:.5 | C5:1.5 E4:.5 E5:.5 D#5:.5 | E5:.5 D#5:.5 E5:.5 B4:.5 D5:.5 C5:.5 | A4:1.5 C4:.5 E4:.5 A4:.5 | B4:1.5 E4:.5 C5:.5 B4:.5 | A4:3 | r:.5 B4:.5 C5:.5 D5:.5 E5:1 | E5:.5 G4:.5 F5:.5 E5:.5 D5:1 | D5:.5 F4:.5 E5:.5 D5:.5 C5:1 | C5:.5 E4:.5 D5:.5 C5:.5 B4:1 | B4:1 r:1 E5:.5 D#5:.5 | E5:.5 D#5:.5 E5:.5 B4:.5 D5:.5 C5:.5 | A4:1.5 C4:.5 E4:.5 A4:.5 | B4:1.5 E4:.5 C5:.5 B4:.5 | A4:2",
           "Am Am E Am Am Am E Am C G Am E E Am Am E Am"),
 'yuva': (4, 0, 56, "E4:1.5 G4:.5 G4:2 | E4:1.5 D4:.5 C4:2 | D4:1 E4:1 G4:1.5 E4:.5 | D4:4 | E4:1.5 G4:.5 G4:2 | E4:1.5 D4:.5 C4:2 | D4:1 E4:1 D4:1.5 C4:.5 | C4:4 | A4:1.5 C5:.5 C5:2 | B4:1 G4:1 A4:2 | A4:1 C5:1 B4:1 G4:1 | A4:4 | E4:1.5 G4:.5 G4:2 | E4:1.5 D4:.5 C4:2 | D4:1 E4:1 D4:1.5 C4:.5 | C4:4",
          "C C G G C C G C F Em/Am F/G Am C C G C"),
 'sabah': (3, 0, 66, "G4:.5 E4:.5 D4:.5 C4:.5 D4:.5 E4:.5 | G4:.5 E4:.5 D4:.5 C4:.5 D4:.25 E4:.25 D4:.25 E4:.25 | G4:.5 E4:.5 G4:.5 A4:.5 E4:.5 A4:.5 | G4:.5 E4:.5 D4:.5 C4:1.5 | G4:.5 E4:.5 D4:.5 C4:.5 D4:.5 E4:.5 | G4:.5 E4:.5 D4:.5 C4:.5 D4:.25 E4:.25 D4:.25 E4:.25 | G4:.5 E4:.5 G4:.5 A4:.5 E4:.5 A4:.5 | B4:.5 G4:.5 F#4:.5 E4:1.5",
           "C C Am C C C Am Em"),
 'kayik': (3, 0, 70, "C4:1.5 C4:1.5 | C4:1 D4:.5 E4:1.5 | E4:1 D4:.5 E4:1 F4:.5 | G4:3 | C5:.5 C5:.5 C5:.5 G4:.5 G4:.5 G4:.5 | E4:.5 E4:.5 E4:.5 C4:.5 C4:.5 C4:.5 | G4:1 F4:.5 E4:1 D4:.5 | C4:3",
           "C C C C C C G C"),
 'ciftlik': (4, 0, 104, "G4:1 G4:1 G4:1 D4:1 | E4:1 E4:1 D4:2 | B4:1 B4:1 A4:1 A4:1 | G4:3 D4:1 | G4:1 G4:1 G4:1 D4:1 | E4:1 E4:1 D4:2 | B4:1 B4:1 A4:1 A4:1 | G4:3 D4:.5 D4:.5 | G4:1 G4:1 G4:1 D4:.5 D4:.5 | G4:1 G4:1 G4:2 | G4:.5 G4:.5 G4:1 G4:.5 G4:.5 G4:1 | G4:.5 G4:.5 G4:.5 G4:.5 G4:1 G4:1 | G4:1 G4:1 G4:1 D4:1 | E4:1 E4:1 D4:2 | B4:1 B4:1 A4:1 A4:1 | G4:4",
             "G C/G G/D G G C/G G/D G G G G G G C/G G/D G"),
 'kopru': (4, 0, 100, "G4:1.5 A4:.5 G4:1 F4:1 | E4:1 F4:1 G4:2 | D4:1 E4:1 F4:2 | E4:1 F4:1 G4:2 | G4:1.5 A4:.5 G4:1 F4:1 | E4:1 F4:1 G4:2 | D4:2 G4:2 | E4:1 C4:3",
           "C C G C C C G C"),
 'kuzu': (4, 0, 104, "E4:1 D4:1 C4:1 D4:1 | E4:1 E4:1 E4:2 | D4:1 D4:1 D4:2 | E4:1 G4:1 G4:2 | E4:1 D4:1 C4:1 D4:1 | E4:1 E4:1 E4:1 E4:1 | D4:1 D4:1 E4:1 D4:1 | C4:4",
          "C C G C C C G C"),
}

PRELUD = """C4 E4 G4 C5 E5;C4 D4 A4 D5 F5;B3 D4 G4 D5 F5;C4 E4 G4 C5 E5;C4 E4 A4 E5 A5;C4 D4 F#4 A4 D5;B3 D4 G4 D5 G5;B3 C4 E4 G4 C5;A3 C4 E4 G4 C5;D3 A3 D4 F#4 C5;G3 B3 D4 G4 B4;G3 Bb3 E4 G4 C#5;F3 A3 D4 A4 D5;F3 Ab3 D4 F4 B4;E3 G3 C4 G4 C5;E3 F3 A3 C4 F4;D3 F3 A3 C4 F4;G2 D3 G3 B3 F4;C3 E3 G3 C4 E4;C3 G3 Bb3 C4 E4;F2 F3 A3 C4 E4;F#2 C3 A3 C4 Eb4;Ab2 F3 B3 C4 D4;G2 F3 G3 B3 D4;G2 E3 G3 C4 E4;G2 D3 G3 C4 F4;G2 D3 G3 B3 F4;G2 Eb3 A3 C4 F#4;G2 E3 G3 C4 G4;G2 D3 G3 C4 F4;G2 D3 G3 B3 F4;C2 C3 G3 Bb3 E4;C2 C3 E3 G3 C4"""


def klasik(ad, calgi='kutu', trans=0, bpm=None, hedef=115, zemin=True, eslik='arp', oct_=12, islak=.26):
    olcu, giris, b, ez, ak = EZGI[ad]
    bpm = bpm or b
    q = 60/bpm
    ez = oku(ez)
    ak = ak.split()
    tur = giris + olcu*len(ak)
    kac = max(1, round((hedef-6)/(tur*q)))
    top = tur*q*kac
    m = Miks(top+4)
    r = np.random.default_rng(zlib.crc32(ad.encode()))
    for k in range(kac):
        t = .4+k*tur*q
        c2 = calgi if not isinstance(calgi, (list, tuple)) else calgi[k % len(calgi)]
        for n, d in ez:
            if n is not None:
                m.nota(c2, n+trans+oct_, t+r.normal(0, .006), d*q, .78+r.random()*.16, .12)
            t += d*q
        for i, a in enumerate(ak):
            par = a.split('/')
            for j, p in enumerate(par):
                bas0 = .4+k*tur*q+(giris+i*olcu+j*olcu/len(par))*q
                n = akor(p)
                L = olcu/len(par)
                if zemin:
                    for x in n:
                        m.nota('ped', x+trans+12, bas0, L*q, .30, (x % 3-1)*.4)
                m.nota('bas', n[0]+trans, bas0, L*q, .42)
                pat = [0, 1, 2, 1] if olcu == 4 else [0, 1, 2]
                for z in range(int(L)):
                    x = n[pat[z % len(pat)]]
                    m.nota(eslik, x+trans+12, bas0+z*q+r.normal(0, .008), q, .30, -.3)
    return m, top+3.5, islak


def prelud():
    m = Miks(150)
    q = .27
    t = .3
    bars = [[midi(x) for x in b.split()] for b in PRELUD.split(';')]
    for bi, b in enumerate(bars):
        yv = 1+.35*max(0, bi-28)/5
        for _ in range(2):
            for i in (0, 1, 2, 3, 4, 2, 3, 4):
                m.nota('arp', b[i], t, .5, .62-.05*(i > 1), (i-2)*.18)
                t += q*yv
        m.nota('ped', b[0]+(12 if b[0] < 48 else 0), t-16*q*yv, 16*q*yv, .3)
    for i, x in enumerate(('C3', 'G3', 'C4', 'E4', 'G4', 'C5')):
        m.nota('arp', midi(x), t+i*.09, 2, .6)
    return m, t+4, .28


def kanon():
    ak = 'D A Bm F#m G D G A'.split()
    ust = [['F#5', 'E5', 'D5', 'C#5', 'B4', 'A4', 'B4', 'C#5'], ['D5', 'C#5', 'B4', 'A4', 'G4', 'F#4', 'G4', 'E4']]
    q = .82
    m = Miks(125)
    t = .4
    for tur in range(4):
        for i, a in enumerate(ak):
            n = akor(a)
            for x in n:
                m.nota('ped', x+12, t, 4*q*.9, .28, (x % 3-1)*.4)
            m.nota('bas', n[0], t, 3*q, .4)
            for j, z in enumerate((0, 1, 2, 1)):
                m.nota('arp', n[z]+12, t+j*q, q, .34, -.3)
            u = midi(ust[0][i])
            if tur == 0:
                m.nota('kutu', u, t, 3, .7, .1)
            elif tur == 1:
                m.nota('kutu', u, t, 3, .65, .1)
                m.nota('kutu', midi(ust[1][i]), t+2*q, 2, .5, .2)
            elif tur == 2:
                for j, dz in enumerate((0, 1, 2, 1)):
                    m.nota('celesta', n[dz]+24, t+(j+.5)*q, 1, .34, .3)
                m.nota('kutu', u, t, 3, .6, .1)
            else:
                m.nota('kutu', u, t, 3, .6, .1)
            t += 4*q
    for x in ('D3', 'A3', 'D4', 'F#4', 'D5'):
        m.nota('arp', midi(x), t, 3, .5)
    return m, t+4, .3


DIZI = {'major': [0, 2, 4, 7, 9], 'minor': [0, 3, 5, 7, 10], 'nihavent': [0, 2, 3, 5, 7, 8, 10], 'lidya': [0, 2, 4, 6, 7, 9, 11],
        'dor': [0, 2, 3, 5, 7, 9, 10]}


def ozgun(seed, kok, dizi, iler, bpm, olcu, calgi, eslik='arp', hedef=112, islak=.3, oct_=0):
    """Motif tabanlı AABA beste: her cümle akor seslerine oturur, küçük aralıklarla ilerler."""
    r = np.random.default_rng(seed)
    q = 60/bpm
    D = DIZI[dizi]
    skala = sorted({kok+12*o+d for o in range(-1, 3) for d in D})
    A = iler[0].split()
    B = iler[1].split()

    def cumle(ak, rit):
        mel = []
        son = kok+12+D[2]
        for i, a in enumerate(ak):
            ch = {x % 12 for x in akor(a)}
            for j, d in enumerate(rit[i % len(rit)]):
                ad = [s for s in skala if kok+5 <= s <= kok+24 and abs(s-son) <= 7]
                if j == 0:
                    ad = [s for s in ad if s % 12 in ch] or ad
                w = np.array([np.exp(-abs(s-son)/2.4)*(.35 if s == son else 1)*np.exp(-abs(s-kok-13)/11) for s in ad])
                son = int(r.choice(ad, p=w/w.sum()))
                mel.append((son, d))
        kap = [s for s in skala if s % 12 == kok % 12 and abs(s-son) <= 7] or [kok+12]
        mel[-1] = (kap[0], mel[-1][1])
        return mel
    R3 = [[1.5, .5, 1], [2, 1], [1, 1, 1], [3]]
    R4 = [[1.5, .5, 2], [1, 1, 2], [2, 1, 1], [4]]
    rit = R3 if olcu == 3 else R4
    a1 = cumle(A, rit)
    b1 = cumle(B, rit[::-1][1:]+[rit[-1]])
    a2 = a1[:-3]+cumle(A[-1:], [rit[-1]])if len(a1) > 6 else a1
    if abs(sum(d for _, d in a2)-olcu*len(A)) > 1e-6:
        a2 = a1
    parc = [(a1, A), (a2, A), (b1, B), (a2, A)]
    tur = sum(olcu*len(x[1]) for x in parc)*q
    kac = max(1, round((hedef-6)/tur))
    m = Miks(tur*kac+5)
    t0 = .5
    for k in range(kac):
        for pi, (mel, ak) in enumerate(parc):
            t = t0
            c = calgi[(k+pi//2) % len(calgi)]
            for n, d in mel:
                m.nota(c, n+oct_, t+r.normal(0, .009), d*q, .66+r.random()*.16, .12)
                t += d*q
            for i, a in enumerate(ak):
                n = akor(a)
                b = t0+i*olcu*q
                for x in n:
                    m.nota('ped', x+12, b, olcu*q, .33, (x % 3-1)*.45)
                m.nota('bas', n[0], b, olcu*q, .4)
                seq = [n[0], n[2], n[1]+12, n[2]] if olcu == 4 else [n[0], n[2], n[1]+12]
                for z, x in enumerate(seq):
                    m.nota(eslik, x+12, b+z*q+r.normal(0, .008), q, .30, -.32)
            t0 += olcu*len(ak)*q
    m.nota(calgi[0], kok+12+oct_, t0, 3, .5)
    m.nota('ped', kok+12, t0, 3, .3)
    return m, t0+4, islak


# ---------------------------------------------------------------- doğa ve beyaz gürültü (kesintisiz döngü)
def _gur(r, n, us):
    """FFT ile renkli gürültü: periyodiktir, bu yüzden kusursuz döngüye girer."""
    f = np.fft.rfftfreq(n, 1/SR)
    f[0] = f[1]
    X = (r.standard_normal(len(f))+1j*r.standard_normal(len(f)))*np.maximum(f, 25)**(-us/2)
    y = np.fft.irfft(X, n)
    return y/np.std(y)


def _bant(y, lo, hi):
    X = np.fft.rfft(y)
    f = np.fft.rfftfreq(len(y), 1/SR)
    H = 1/np.sqrt(1+(lo/np.maximum(f, 1))**6)/np.sqrt(1+(f/hi)**6)
    y = np.fft.irfft(X*H, len(y))
    return y/np.std(y)


def _yavas(r, n, k, lo=0., hi=1.):
    """k yavaş salınımlı periyodik zarf"""
    t = np.arange(n)/n
    y = sum(np.sin(2*np.pi*(j*t+r.random()))/j**.5 for j in range(1, k+1))
    y = (y-y.min())/(y.max()-y.min())
    return lo+(hi-lo)*y


def _ekle(L, i, y):
    n = len(L)
    np.add.at(L, (np.arange(len(y))+int(i)) % n, y)


def dogal(ad, sure=48):
    r = np.random.default_rng(zlib.crc32(ad.encode()))
    n = SR*sure
    g = lambda us=1: _gur(r, n, us)
    if ad == 'beyaz':
        L, R = [_bant(g(0), 60, 9000) for _ in 'ab']
    elif ad == 'pembe':
        L, R = [_bant(g(1), 40, 12000) for _ in 'ab']
    elif ad == 'kahverengi':
        L, R = [_bant(g(2), 30, 4000) for _ in 'ab']
    elif ad == 'yagmur':
        ch = []
        for _ in 'ab':
            y = _bant(g(.6), 500, 9000)*_yavas(r, n, 5, .75, 1)+.35*_bant(g(1.5), 60, 500)
            for _ in range(sure*38):
                f = r.uniform(1400, 5200)
                t = _t(.03)
                _ekle(y, r.integers(n), np.sin(2*np.pi*f*t*(1+t*6))*np.exp(-t*220)*r.uniform(.6, 3.2))
            ch.append(y)
        L, R = ch
    elif ad == 'dalga':
        z = np.arange(n)/n
        e = (np.maximum(0, np.sin(2*np.pi*6*z))**1.6*.85+np.maximum(0, np.sin(2*np.pi*5*z+1.3))**2*.6)+.12
        L, R = [_bant(g(1), 120, 5200)*e+.35*_bant(g(1.8), 40, 300)*(.4+e) for _ in 'ab']
    elif ad == 'dere':
        ch = []
        for _ in 'ab':
            y = .5*_bant(g(.8), 350, 5200)*_yavas(r, n, 9, .8, 1)
            for _ in range(sure*46):
                f = r.uniform(420, 1700)
                t = _t(r.uniform(.04, .1))
                _ekle(y, r.integers(n), np.sin(2*np.pi*(f*t+f*3*t*t))*np.sin(np.pi*t/t[-1])*r.uniform(.2, 1.1))
            ch.append(y)
        L, R = ch
    elif ad == 'ruzgar':
        ch = []
        a, b = _yavas(r, n, 6), _yavas(r, n, 9)
        for _ in 'ab':
            ch.append(_bant(g(1), 90, 420)*(.45+.55*a)+.55*_bant(g(1), 380, 1100)*b**2)
        L, R = ch
    elif ad == 'kalp':
        bpm = 70
        k = round(sure*bpm/60)
        y = .22*_bant(g(2), 40, 420)*(1+.25*np.sin(2*np.pi*k*np.arange(n)/n))
        for i in range(k):
            for dt, a, f in ((0, 5.2, 58), (.29, 3.6, 72)):
                t = _t(.24)
                _ekle(y, i*n/k+dt*SR, np.sin(2*np.pi*f*t*(1-.5*t))*np.exp(-t*17)*np.minimum(1, t/.012)*a)
        L = y
        R = np.roll(y, 40)
    elif ad == 'kurutma':
        t = np.arange(n)/SR
        h = sum(np.sin(2*np.pi*round(f*sure)/sure*t)*a for f, a in ((236, .3), (472, .14), (944, .08)))
        L, R = [_bant(g(.5), 280, 7200)+h for _ in 'ab']
    elif ad == 'supurge':
        t = np.arange(n)/SR
        h = sum(np.sin(2*np.pi*round(f*sure)/sure*t)*a for f, a in ((118, .5), (355, .24), (710, .12)))
        L, R = [_bant(g(1), 160, 5200)+h for _ in 'ab']
    elif ad == 'vantilator':
        t = np.arange(n)/SR
        am = 1+.12*np.sin(2*np.pi*round(7.5*sure)/sure*t)
        L, R = [(_bant(g(1.4), 70, 2200))*am for _ in 'ab']
    elif ad == 'gece':
        ch = []
        for c in range(2):
            y = .3*_bant(g(1.3), 90, 900)
            for bocek in range(3):
                f = 3300+bocek*420+c*90
                per = [.92, 1.2, 1.5][bocek]
                k = round(sure/per)
                for i in range(k):
                    for z in range(3):
                        t = _t(.045)
                        _ekle(y, (i*sure/k+z*.062+bocek*.31+c*.02)*SR, np.sin(2*np.pi*f*t)*np.sin(np.pi*t/.045)**2*(.55-.12*bocek))
            ch.append(y)
        L, R = ch
    elif ad == 'tren':
        y1 = .8*_bant(g(1.7), 40, 700)
        k = round(sure/1.6)
        for i in range(k):
            for dt in (0, .17, .62, .79):
                t = _t(.12)
                _ekle(y1, (i*sure/k+dt)*SR, (r.standard_normal(len(t))*.5+np.sin(2*np.pi*95*t)*2)*np.exp(-t*34)*np.minimum(1, t/.006))
        y1 = _bant(y1, 35, 1500)
        L = y1
        R = np.roll(y1, 300)*.9+.12*_bant(g(1.5), 60, 900)
    elif ad == 'ates':
        ch = []
        for _ in 'ab':
            y = _bant(g(1.8), 60, 800)*_yavas(r, n, 12, .6, 1)
            for _ in range(sure*7):
                t = _t(r.uniform(.004, .022))
                _ekle(y, r.integers(n), r.standard_normal(len(t))*np.exp(-t*260)*r.uniform(.8, 5))
            ch.append(y)
        L, R = ch
    elif ad == 'kuslar':
        ch = [.16*_bant(g(1), 200, 2600)*_yavas(r, n, 6, .6, 1) for _ in 'ab']
        for _ in range(sure*2):
            pan = r.random()
            f0 = r.uniform(2300, 4300)
            i = r.integers(n)
            for z in range(r.integers(2, 6)):
                d = r.uniform(.06, .14)
                t = _t(d)
                f = f0*(1+r.uniform(-.16, .2)*np.sin(np.pi*t/d*r.uniform(.6, 1.4)))
                y = np.sin(2*np.pi*np.cumsum(f)/SR)*np.sin(np.pi*t/d)**1.5*r.uniform(.15, .5)
                _ekle(ch[0], i, y*(1-pan))
                _ekle(ch[1], i, y*pan)
                i += int((d+r.uniform(.03, .1))*SR)
        L, R = ch
    return L, R


# ---------------------------------------------------------------- katalog
KAMU = 'Kamu malı ezgi. Düzenleme ve seslendirme: Bebeğim ve Biz'
OZ = 'Özgün beste: Bebeğim ve Biz'
SENT = 'Özgün ses üretimi: Bebeğim ve Biz'
K = []


def ekle(id, ad, kat, acik, kaynak, fn, gomulu=False):
    K.append(dict(id=id, ad=ad, kat=kat, acik=acik, kaynak=kaynak, fn=fn, gomulu=gomulu))


N_, M_, D_, B_ = 'ninni', 'melodi', 'doga', 'gurultu'
ekle('n01', 'Minik Yıldız', N_, 'Müzik kutusu ile herkesin bildiği yıldız ezgisi.', KAMU+' (Fransız halk ezgisi, 18. yy)', lambda: klasik('yildiz', 'kutu'), True)
ekle('n02', 'Brahms Ninnisi', N_, 'Dünyanın en sevilen ninnisi, müzik kutusu ve arp ile.', KAMU+' (J. Brahms, 1868)', lambda: klasik('brahms', 'kutu', 5, oct_=0+12), True)
ekle('n03', 'Brahms Ninnisi – Piyano', N_, 'Aynı ninninin yumuşak piyano yorumu.', KAMU+' (J. Brahms, 1868)', lambda: klasik('brahms', 'piyano', 3, 60, oct_=0))
ekle('n04', 'Ay Işığında', N_, 'Sade ve yavaş, flüt ile.', KAMU+' (Fransız halk ezgisi)', lambda: klasik('ayisigi', ('fluet', 'kutu'), 5, 66, oct_=0), True)
ekle('n05', 'Sus Bebeğim', N_, 'Kalimba ile sıcak bir halk ninnisi.', KAMU+' (Amerikan halk ninnisi)', lambda: klasik('sus', 'kalimba', 2, 70))
ekle('n06', 'Sakin Kayık', N_, 'Beşik gibi sallanan kayık ezgisi.', KAMU+' (halk ezgisi, 1881)', lambda: klasik('kayik', ('celesta', 'kutu'), 3, 60))
ekle('n07', 'Tembel Çocuk – Yavaş', N_, 'Tanıdık ezginin uyku öncesi yavaş hâli.', KAMU+' (Fransız halk ezgisi)', lambda: klasik('tembel', 'kutu', 5, 62))
ekle('n08', 'Yuvaya Dönüş', N_, 'Geniş ve huzurlu bir ezgi, arp ve flüt ile.', KAMU+' (A. Dvořák, 1893)', lambda: klasik('yuva', ('fluet', 'arp'), 2, 54, oct_=0))
ekle('n09', 'Uyku Treni', N_, 'Yumuşak adımlarla ilerleyen özgün ninni.', OZ, lambda: ozgun(11, 60, 'major', ('C Am F G', 'F C F G'), 66, 4, ['kutu', 'celesta']), True)
ekle('n10', 'Pamuk Bulutlar', N_, 'Müzik kutusu ile üç vuruşlu, salınan ninni.', OZ, lambda: ozgun(23, 62, 'major', ('D Bm G A', 'G D G A'), 72, 3, ['kutu', 'arp']), True)
ekle('n11', 'Nihavent Ninni', N_, 'Anadolu tınısına yakın, minör bir ninni.', OZ, lambda: ozgun(37, 57, 'nihavent', ('Am Dm E Am', 'F G C E'), 60, 3, ['fluet', 'arp'], oct_=0))
ekle('n12', 'Anne Kokusu', N_, 'Piyano ile yavaş ve sıcak.', OZ, lambda: ozgun(41, 58, 'major', ('Bb Gm Eb F', 'Eb Bb Cm F'), 58, 4, ['piyano']))
ekle('n13', 'Baba Kucağı', N_, 'Kalimba ve yumuşak zemin.', OZ, lambda: ozgun(53, 55, 'major', ('G Em C D', 'C G Am D'), 64, 4, ['kalimba', 'kutu'], oct_=0))
ekle('n14', 'Ay Dede', N_, 'Gece için ağır, minör bir ezgi.', OZ, lambda: ozgun(67, 59, 'minor', ('Bm G D A', 'G D Em A'), 56, 4, ['celesta', 'arp']))
ekle('n15', 'Yıldız Tozu', N_, 'Parlak çanlar ve geniş yankı.', OZ, lambda: ozgun(71, 64, 'major', ('E C#m A B', 'A E A B'), 60, 3, ['celesta', 'kutu'], islak=.4))
ekle('n16', 'Beşik', N_, 'Kesintisiz sallanan, çok sade ninni.', OZ, lambda: ozgun(83, 60, 'major', ('C F C G', 'F C G G'), 54, 3, ['arp', 'kutu']), True)

ekle('m01', 'Do Majör Prelüd', M_, 'Akıp giden arp sesleri.', KAMU+' (J. S. Bach, 1722)', prelud, True)
ekle('m02', 'Kanon', M_, 'Barok kanonun yavaş müzik kutusu yorumu.', KAMU+' (J. Pachelbel, ~1690)', kanon, True)
ekle('m03', 'Sol Majör Menuet', M_, 'Zarif bir dans, çok hafif.', KAMU+' (C. Petzold, ~1725)', lambda: klasik('menuet', 'kutu', 0, 76, oct_=0))
ekle('m04', 'Elise İçin', M_, 'Yumuşak piyano ile kısa bölüm.', KAMU+' (L. van Beethoven, 1810)', lambda: klasik('elise', 'piyano', 0, 70, oct_=0))
ekle('m05', 'Neşeye Övgü – Yavaş', M_, 'Bildik ezginin dingin hâli.', KAMU+' (L. van Beethoven, 1824)', lambda: klasik('nese', ('celesta', 'arp'), 2, 62))
ekle('m06', 'Sabah Esintisi', M_, 'Güne yumuşak uyanış için.', KAMU+' (E. Grieg, 1875)', lambda: klasik('sabah', ('fluet', 'celesta'), 4, 58, oct_=12))
ekle('m07', 'Yeşil Kollar', M_, 'Eski bir halk ezgisi, arp ile.', KAMU+' (İngiliz halk ezgisi, 16. yy)', lambda: klasik('yesilkol', 'arp', 0, 72))
ekle('m08', 'Orman Yolu', M_, 'Sakin yürüyüş temposunda.', OZ, lambda: ozgun(97, 62, 'dor', ('Dm G Dm C', 'F C G Dm'), 70, 4, ['kalimba', 'fluet']))
ekle('m09', 'Kar Taneleri', M_, 'Tane tane düşen çanlar.', OZ, lambda: ozgun(101, 65, 'lidya', ('F G F C', 'Dm G F F'), 58, 4, ['celesta'], islak=.42))
ekle('m10', 'Deniz Kabuğu', M_, 'Dalgalanan arp ve geniş zemin.', OZ, lambda: ozgun(113, 57, 'major', ('A F#m D E', 'D A D E'), 60, 3, ['arp', 'celesta'], islak=.38))
ekle('m11', 'Uyku Öncesi', M_, 'Banyo ve pijama vakti için.', OZ, lambda: ozgun(127, 60, 'major', ('Cmaj7 Fmaj7 Cmaj7 G', 'Am Fmaj7 Dm G'), 62, 4, ['piyano', 'celesta']))
ekle('m12', 'Gece Lambası', M_, 'Çok yavaş ve az notalı.', OZ, lambda: ozgun(139, 55, 'major', ('G C G D', 'Em C G D'), 48, 4, ['celesta', 'arp'], oct_=0))

for i, (a, ad, ac) in enumerate([('yagmur', 'Yağmur', 'Cama vuran sürekli yağmur.'), ('dalga', 'Deniz Dalgaları', 'Kıyıya yavaşça gelip giden dalgalar.'),
                                ('dere', 'Dere', 'Taşların arasından akan su.'), ('ruzgar', 'Rüzgâr', 'Uzaktan gelen hafif rüzgâr.'),
                                ('gece', 'Yaz Gecesi', 'Cırcır böcekleri ve sessiz bir gece.'), ('kuslar', 'Kuş Sesleri', 'Sabah bahçesi.'),
                                ('ates', 'Şömine', 'Çıtırdayan ateş.')], 1):
    ekle(f'd{i:02d}', ad, D_, ac, SENT, lambda a=a: a, True)
for i, (a, ad, ac) in enumerate([('beyaz', 'Beyaz Gürültü', 'Dengeli, sürekli ses.'), ('pembe', 'Pembe Gürültü', 'Beyazdan daha yumuşak.'),
                                ('kahverengi', 'Kahverengi Gürültü', 'Derin ve tok.'), ('kalp', 'Anne Kalbi', 'Anne karnını andıran kalp atışı.'),
                                ('kurutma', 'Saç Kurutma Makinesi', 'Birçok bebeğin sevdiği ses.'), ('supurge', 'Elektrik Süpürgesi', 'Uzaktan gelen süpürge sesi.'),
                                ('vantilator', 'Vantilatör', 'Yavaşça dönen pervane.'), ('tren', 'Gece Treni', 'Düzenli ray sesi.')], 1):
    ekle(f'g{i:02d}', ad, B_, ac, SENT, lambda a=a: a, True)


SOZ = {}


def yaz(L, R, yol, tepe=.8, br='80k', fade=None):
    y = np.stack([L, R], 1)
    y -= y.mean(0)
    y = np.tanh(y/np.max(np.abs(y))*1.15)
    y *= tepe/np.max(np.abs(y))
    if fade:
        k = int(fade*SR)
        y[-k:] *= np.linspace(1, 0, k)[:, None]**1.5
    p = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 's16le', '-ar', str(SR), '-ac', '2', '-i', '-', '-c:a', 'aac', '-b:a', br,
                          '-movflags', '+faststart', yol], stdin=subprocess.PIPE)
    p.communicate((y*32767).astype('<i2').tobytes())
    return len(y)/SR


def main():
    import ses as S, ses_ek  # ikinci paket kataloğa eklenir
    if __name__ == '__main__': return S.main()
    out = sys.argv[1]
    sec = set(sys.argv[2:])
    os.makedirs(out, exist_ok=True)
    kat = []
    for k in K:
        if sec and k['id'] not in sec:
            continue
        v = k['fn']()
        yol = f"{out}/{k['id']}.m4a"
        if isinstance(v, str):
            L, R = dogal(v)
            d = yaz(L, R, yol, .5, '72k')
        else:
            m, son, islak = v
            n = int(son*SR)
            L, R = yanki(m.L[:n], m.R[:n], islak=islak)
            d = yaz(L, R, yol, .8, '80k', 3)
        kat.append(dict(id=k['id'], ad=k['ad'], kat=k['kat'], acik=k['acik'], kaynak=k['kaynak'], sure=round(d), gomulu=k['gomulu'],
                        dongu=isinstance(v, str), **({'soz': SOZ[k['id']]} if k['id'] in SOZ else {})))
        print(k['id'], k['ad'], round(d), os.path.getsize(yol)//1024, 'KB', flush=True)
    if not sec:
        json.dump(kat, open(f'{out}/ses.json', 'w'), ensure_ascii=False, indent=1)


if __name__ == '__main__':
    main()
