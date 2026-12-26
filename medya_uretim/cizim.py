"""Bebeğim ve Biz – özgün çizim kitaplığı (cairo). Bütün karakterler parametrik ve bize özgüdür."""
import math
import cairocffi as cairo

PI = math.pi
MUR = '#4A3558'


def rgb(h, a=1.):
    h = h.lstrip('#')
    if len(h) == 3:
        h = ''.join(q*2 for q in h)
    return int(h[0:2], 16)/255, int(h[2:4], 16)/255, int(h[4:6], 16)/255, a


def karis(a, b, k):
    A, B = rgb(a), rgb(b)
    return '#'+''.join(f'{round((x+(y-x)*k)*255):02x}' for x, y in zip(A[:3], B[:3]))


class C:
    """Kısa çizim yardımcıları"""
    def __init__(s, ctx):
        s.c = ctx

    def renk(s, h, a=1.):
        s.c.set_source_rgba(*rgb(h, a))

    def el(s, x, y, rx, ry=None, r='#ffffff', a=1., aci=0., hat=None, kal=3):
        c = s.c
        c.save(); c.translate(x, y); c.rotate(aci); c.scale(max(rx, .01), max(ry if ry is not None else rx, .01))
        c.new_sub_path(); c.arc(0, 0, 1, 0, 2*PI); c.restore()
        if r:
            s.renk(r, a); c.fill_preserve() if hat else c.fill()
        if hat:
            s.renk(hat, a); c.set_line_width(kal); c.stroke()

    def kutu(s, x, y, w, h, k, r='#ffffff', a=1.):
        c = s.c; k = min(k, w/2, h/2)
        c.new_sub_path()
        c.arc(x+w-k, y+k, k, -PI/2, 0); c.arc(x+w-k, y+h-k, k, 0, PI/2)
        c.arc(x+k, y+h-k, k, PI/2, PI); c.arc(x+k, y+k, k, PI, 1.5*PI); c.close_path()
        s.renk(r, a); c.fill()

    def cok(s, p, r, a=1., yuv=0):
        c = s.c
        c.new_path()
        for i, q in enumerate(p):
            (c.move_to if i == 0 else c.line_to)(*q)
        c.close_path(); s.renk(r, a)
        if yuv:
            c.set_line_join(cairo.LINE_JOIN_ROUND); c.set_line_width(yuv); c.stroke_preserve()
        c.fill()

    def egri(s, p, r, kal=5, a=1., dol=None):
        """p: başlangıç, sonra (c1,c2,son) üçlüleri düz liste"""
        c = s.c; c.new_path(); c.move_to(*p[0])
        for i in range(1, len(p), 3):
            c.curve_to(*p[i], *p[i+1], *p[i+2])
        if dol:
            s.renk(dol, a); c.fill_preserve() if r else c.fill()
        if r:
            s.renk(r, a); c.set_line_width(kal); c.set_line_cap(cairo.LINE_CAP_ROUND); c.set_line_join(cairo.LINE_JOIN_ROUND); c.stroke()

    def yay(s, x, y, r, a0, a1, renk, kal=5, a=1.):
        s.c.new_path(); s.c.arc(x, y, r, a0, a1); s.renk(renk, a); s.c.set_line_width(kal); s.c.set_line_cap(cairo.LINE_CAP_ROUND); s.c.stroke()

    def cizgi(s, p, r, kal=5, a=1.):
        s.c.new_path(); s.c.move_to(*p[0])
        for q in p[1:]:
            s.c.line_to(*q)
        s.renk(r, a); s.c.set_line_width(kal); s.c.set_line_cap(cairo.LINE_CAP_ROUND); s.c.set_line_join(cairo.LINE_JOIN_ROUND); s.c.stroke()

    def yildiz(s, x, y, r, renk, aci=0., a=1., n=5, ic=.52):
        p = []
        for i in range(2*n):
            R = r if i % 2 == 0 else r*ic
            t = aci-PI/2+i*PI/n
            p.append((x+R*math.cos(t), y+R*math.sin(t)))
        s.cok(p, renk, a, r*.22)

    def kalp(s, x, y, r, renk, a=1., aci=0.):
        c = s.c; c.save(); c.translate(x, y); c.rotate(aci); c.scale(r, r)
        c.new_path(); c.move_to(0, .9)
        c.curve_to(-.55, .5, -1.05, .1, -1, -.35); c.curve_to(-.95, -.9, -.25, -.95, 0, -.4)
        c.curve_to(.25, -.95, .95, -.9, 1, -.35); c.curve_to(1.05, .1, .55, .5, 0, .9); c.close_path(); c.restore()
        s.renk(renk, a); c.fill()

    def bulut(s, x, y, k, renk='#ffffff', a=1.):
        c = s.c; c.push_group()
        for dx, dy, r in ((-58, 6, 34), (-20, -14, 46), (30, -8, 40), (66, 10, 28)):
            s.el(x+dx*k, y+dy*k, r*k, r*k, renk)
        s.kutu(x-90*k, y+4*k, 182*k, 36*k, 18*k, renk)
        c.pop_group_to_source(); c.paint_with_alpha(a)

    def yazi(s, t, x, y, boy, renk=MUR, hiza=.5, font='Baloo 2', a=1., kalin=True, dis=None):
        c = s.c
        c.select_font_face(font, cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD if kalin else cairo.FONT_WEIGHT_NORMAL)
        c.set_font_size(boy)
        xb, yb, w, h, xa, ya = c.text_extents(t)
        c.move_to(x-xa*hiza, y+boy*.35)
        if dis:
            c.text_path(t); s.renk(dis, a); c.set_line_width(boy*.16); c.set_line_join(cairo.LINE_JOIN_ROUND); c.stroke_preserve(); s.renk(renk, a); c.fill()
        else:
            s.renk(renk, a); c.show_text(t)
        return xa


def dogrusal(c, W, H, ust, alt):
    g = cairo.LinearGradient(0, 0, 0, H)
    g.add_color_stop_rgba(0, *rgb(ust)); g.add_color_stop_rgba(1, *rgb(alt))
    c.set_source(g); c.paint()


# ------------------------------------------------------------------ yüz
def yuz(g, x, y, k, kirp=0., agiz='gul', yanak='#FF9DB5', ara=34, goz=9.5, renk='#3B2A45'):
    for sx in (-1, 1):
        ex = x+sx*ara*k
        if agiz == 'uyku':
            g.yay(ex, y-2*k, goz*1.05*k, .15*PI, .85*PI, renk, 4.2*k)
        elif kirp > .5:
            g.cizgi([(ex-goz*k, y), (ex+goz*k, y)], renk, 4.2*k)
        else:
            g.el(ex, y, goz*k, goz*1.15*k*(1-kirp), renk)
            g.el(ex+3*k, y-4*k, 3.3*k, 3.3*k, '#ffffff')
        if yanak:
            g.el(ex+sx*15*k, y+19*k, 11*k, 7*k, yanak, .55)


def agiz(g, x, y, k, tip='gul', renk='#3B2A45'):
    if tip == 'gul':
        g.yay(x, y, 11*k, .12*PI, .88*PI, renk, 4*k)
    elif tip == 'acik':
        g.egri([(x-15*k, y), (x-12*k, y+24*k), (x+12*k, y+24*k), (x+15*k, y), (x+6*k, y+3*k), (x-6*k, y+3*k), (x-15*k, y)], None, dol='#B8405E')
        g.el(x, y+13*k, 7*k, 4*k, '#FF8FA3')
    elif tip == 'uyku':
        g.el(x, y+7*k, 5*k, 6*k, '#B8405E')
    elif tip == 'uzgun':
        g.yay(x, y+16*k, 11*k, 1.15*PI, 1.85*PI, renk, 4*k)
    elif tip == 'saskin':
        g.el(x, y+9*k, 8*k, 11*k, '#B8405E')
    elif tip == 'duz':
        g.cizgi([(x-10*k, y+6*k), (x+10*k, y+6*k)], renk, 4*k)


# ------------------------------------------------------------------ hayvanlar (oturan, önden)
HAY = {
 'İnek': dict(r='#FFFFFF', ic='#FFD9E0', kulak='yan', bn='#FFB8C6', ek=('benek', 'boynuz'), be='#5B4A5E'),
 'Koyun': dict(r='#FFE3CF', ic='#FFC9B0', kulak='yan', bn=None, ek=('yun',), govde='#FFFFFF'),
 'Keçi': dict(r='#EADBC8', ic='#D9BFA3', kulak='yan', bn='#FFF4E6', ek=('boynuz2', 'sakal')),
 'Eşek': dict(r='#A9A4B5', ic='#F2C9D4', kulak='uzun', bn='#E9E4EE', ek=('percem',)),
 'Kedi': dict(r='#FFB768', ic='#FFD9E0', kulak='sivri', bn='#FFF1DE', ek=('biyik', 'alin')),
 'Köpek': dict(r='#D9A47A', ic='#A97450', kulak='sarkik', bn='#FFF1E0', ek=('goz_leke',)),
 'Ayı': dict(r='#B98563', ic='#E8BE9F', kulak='yuv', bn='#F2D9C4', ek=()),
 'Tilki': dict(r='#FF8E4F', ic='#5B3B4E', kulak='sivri', bn='#FFFFFF', ek=('tilki',)),
 'Tavşan': dict(r='#F6EEF7', ic='#FFC2D1', kulak='uzun', bn='#FFFFFF', ek=('dis',)),
 'Aslan': dict(r='#FFC95C', ic='#F2A03D', kulak='yuv', bn='#FFF1D6', ek=('yele',)),
 'Fil': dict(r='#A9BEDB', ic='#F6C6D6', kulak='fil', bn=None, ek=('hortum',)),
 'Maymun': dict(r='#A5714F', ic='#F6D2B3', kulak='yanyuv', bn='#F6D2B3', ek=('maymun',)),
 'Panda': dict(r='#FFFFFF', ic='#4A4354', kulak='yuv', kr='#4A4354', bn=None, ek=('panda',), kol='#4A4354'),
 'Kaplan': dict(r='#FFA94D', ic='#FFE0C2', kulak='yuv', bn='#FFFFFF', ek=('serit', 'biyik')),
 'Koala': dict(r='#B7BBC9', ic='#F2DCE6', kulak='buyukyuv', bn=None, ek=('koala',)),
 'Zebra': dict(r='#FFFFFF', ic='#F7C9D6', kulak='uzunkisa', bn='#5B5466', ek=('serit2', 'percem')),
 'Zürafa': dict(r='#FFD36B', ic='#F2B5A0', kulak='yan', bn='#FFF0CF', ek=('leke', 'cubuk')),
 'Baykuş': dict(r='#A98BC4', ic='#E7D8F2', kulak='tutam', bn=None, ek=('baykus',)),
 'Kirpi': dict(r='#F6DCC0', ic='#8A6552', kulak='yok', bn=None, ek=('diken',)),
 'Sincap': dict(r='#D98A54', ic='#FFE0C2', kulak='sivri', bn='#FFF1E0', ek=('kuyruk', 'dis')),
 'Civciv': dict(r='#FFE066', ic='#FFF3B8', kulak='yok', bn=None, ek=('gaga', 'tepe')),
 'Ördek': dict(r='#FFFFFF', ic='#FFF7D6', kulak='yok', bn=None, ek=('gaga2', 'tepe')),
 'Penguen': dict(r='#4F5B7A', ic='#FFFFFF', kulak='yok', bn=None, ek=('penguen', 'gaga')),
}


def hayvan(g, ad, x, y, k=1., t=0., ag='gul', kirp=None, el=0., bas=0.):
    h = HAY[ad]
    r = h['r']; ic = h['ic']; c = g.c
    if kirp is None:
        p = (t+len(ad)*.7) % 3.4
        kirp = 1. if p < .13 else 0.
    nef = 1+.012*math.sin(t*2.4)
    ko = karis(r, '#6A4A6A', .16)
    c.save(); c.translate(x, y); c.scale(max(k, .001), max(k, .001))
    g.el(0, 172, 92, 14, '#5A3E6B', .13)
    if 'kuyruk' in h['ek']:
        g.el(82, 60, 42, 84, ko, aci=.3); g.el(92, 20, 24, 40, karis(r, '#ffffff', .3), aci=.3)
    gr = h.get('govde', r)
    kol = h.get('kol', karis(gr, '#6A4A6A', .08))
    # gövde
    if 'yun' in h['ek']:
        for i in range(12):
            a = i*PI/6
            g.el(66*math.cos(a), 104+54*math.sin(a), 27, 27, gr)
    g.el(0, 104, 76*nef, 72, gr)
    if ad not in ('Koyun',):
        g.el(0, 112, 48, 50, ic if ad not in ('Tavşan', 'Panda', 'Tilki') else '#FFFFFF', .85 if ad != 'Fil' else .35)
    if 'benek' in h['ek']:
        g.el(-52, 96, 20, 26, h['be'])
    if 'leke' in h['ek']:
        for q in ((-55, 80), (56, 96), (-50, 130)):
            g.el(*q, 13, 11, '#E39A4A')
    for sx in (-1, 1):
        g.el(sx*38, 162, 30, 18, kol)
        s_ = el if sx == 1 else 0
        c.save(); c.translate(sx*62, 78); c.rotate(-sx*(.35+s_*1.9+(.18*math.sin(t*9) if s_ > .5 else 0)))
        g.el(0, 26, 17, 34, kol); c.restore()
    # baş
    c.save(); c.translate(0, -14); c.rotate(bas+.03*math.sin(t*1.7))
    kk = h['kulak']
    kr = h.get('kr', r)
    if 'yele' in h['ek']:
        for i in range(14):
            a = i*2*PI/14+.05*math.sin(t*1.5)
            g.el(88*math.cos(a), -6+82*math.sin(a), 32, 32, '#E8893A')
    if 'diken' in h['ek']:
        for R, cc in ((112, '#7A5747'), (98, '#93705C')):
            p = []
            for i in range(44):
                a = PI*.93+i*(PI*1.14)/43
                q = R if i % 2 == 0 else R*.83
                p.append((q*math.cos(a), 8+q*.95*math.sin(a)))
            g.cok(p+[(60, 60), (-60, 60)], cc, 1, 5)
    if 'yun' in h['ek']:
        for i in range(13):
            a = PI+.0+i*PI/12
            g.el(76*math.cos(a), -18+66*math.sin(a), 26, 26, '#FFFFFF')
    for sx in (-1, 1):
        if kk == 'yuv':
            g.el(sx*62, -64, 30, 30, kr); g.el(sx*62, -62, 17, 17, ic)
        elif kk == 'buyukyuv':
            g.el(sx*84, -40, 46, 44, kr); g.el(sx*84, -38, 28, 27, ic)
        elif kk == 'yanyuv':
            g.el(sx*88, -8, 28, 30, kr); g.el(sx*88, -8, 16, 18, ic)
        elif kk == 'sivri':
            g.cok([(sx*82, -30), (sx*74, -106), (sx*22, -74)], kr, 1, 16); g.cok([(sx*70, -48), (sx*68, -88), (sx*40, -70)], ic, 1, 6)
        elif kk in ('uzun', 'uzunkisa'):
            L = 58 if kk == 'uzun' else 34
            c.save(); c.translate(sx*38, -66); c.rotate(sx*(.2+.05*math.sin(t*2+sx)))
            g.el(0, -L+8, 21, L, kr); g.el(0, -L+10, 11, L*.72, ic); c.restore()
        elif kk == 'sarkik':
            c.save(); c.translate(sx*74, -44); c.rotate(-sx*(.22+.06*math.sin(t*2.2)))
            g.el(0, 40, 24, 52, ic); c.restore()
        elif kk == 'yan':
            c.save(); c.translate(sx*82, -30); c.rotate(sx*(.35+.08*math.sin(t*2.3)))
            g.el(sx*18, 0, 30, 17, kr if ad != 'İnek' else h['be']); g.el(sx*18, 2, 18, 9, ic); c.restore()
        elif kk == 'fil':
            c.save(); c.translate(sx*78, -10); c.rotate(sx*.07*math.sin(t*1.9))
            g.el(sx*34, 0, 58, 66, kr); g.el(sx*34, 2, 40, 48, ic); c.restore()
        elif kk == 'tutam':
            g.cok([(sx*70, -40), (sx*78, -104), (sx*28, -78)], kr, 1, 14)
        if 'boynuz' in h['ek']:
            g.egri([(sx*34, -72), (sx*36, -96), (sx*52, -96), (sx*50, -112)], '#F2D9B0', 15)
        if 'boynuz2' in h['ek']:
            g.egri([(sx*26, -70), (sx*30, -110), (sx*58, -112), (sx*66, -92)], '#B79B7A', 14)
        if 'cubuk' in h['ek']:
            g.cizgi([(sx*24, -70), (sx*28, -106)], '#E39A4A', 9); g.el(sx*28, -110, 11, 11, '#B8733A')
    g.el(0, 0, 92, 82, r)
    if 'leke' in h['ek']:
        for q in ((-62, -34), (60, -38), (4, -64)):
            g.el(*q, 13, 10, '#E39A4A')
    if 'benek' in h['ek']:
        g.el(46, -26, 34, 36, h['be'])
    if 'goz_leke' in h['ek']:
        g.el(-38, -8, 30, 34, ic, .75)
    if 'panda' in h['ek']:
        for sx in (-1, 1):
            g.el(sx*37, 0, 24, 29, '#4A4354', aci=sx*.4)
    if 'maymun' in h['ek']:
        g.el(-28, -8, 40, 40, ic); g.el(28, -8, 40, 40, ic)
    if 'penguen' in h['ek']:
        g.el(-30, 4, 40, 44, '#FFFFFF'); g.el(30, 4, 40, 44, '#FFFFFF'); g.el(0, 34, 50, 36, '#FFFFFF')
    if 'tilki' in h['ek']:
        for sx in (-1, 1):
            g.el(sx*50, 30, 40, 34, '#FFFFFF', aci=sx*-.5)
    if 'baykus' in h['ek']:
        for sx in (-1, 1):
            g.el(sx*35, -4, 37, 37, ic)
    if 'serit' in h['ek'] or 'serit2' in h['ek']:
        sr = '#6B4A3E' if 'serit' in h['ek'] else '#4A4354'
        for dx, L in ((-20, 20), (0, 28), (20, 20)):
            g.cizgi([(dx, -76), (dx*.8, -76+L)], sr, 9)
        for sx in (-1, 1):
            for dy in (-8, 12):
                g.cizgi([(sx*88, dy), (sx*66, dy+3)], sr, 9)
    if h['bn']:
        g.el(0, 34, 44 if ad not in ('İnek', 'Eşek', 'Zebra') else 54, 30 if ad not in ('İnek', 'Eşek', 'Zebra') else 34, h['bn'])
    if 'alin' in h['ek']:
        for dx in (-14, 0, 14):
            g.cizgi([(dx, -72), (dx, -56)], '#E8893A', 7)
    if 'percem' in h['ek']:
        for i in range(4):
            g.el(-16+i*11, -78+abs(i-1.5)*4, 12, 20, '#5B4A5E', aci=.2*(i-1.5))
    if 'tepe' in h['ek']:
        for i in (-1, 0, 1):
            g.el(i*9, -86, 7, 17, karis(r, '#F2B84B', .3), aci=i*.4)
    yuz(g, 0, -4 if ad not in ('Maymun',) else -10, 1, kirp, ag if ag == 'uyku' else 'gul', renk='#3B2A45')
    if ad == 'Panda' and ag != 'uyku' and kirp < .5:
        for sx in (-1, 1):
            g.el(sx*34, -4, 13, 14, '#ffffff'); g.el(sx*34, -3, 9, 10, '#2B2233'); g.el(sx*34+3, -7, 3.3, 3.3, '#ffffff')
    # burun ve ağız
    if 'hortum' in h['ek']:
        s_ = 8*math.sin(t*2.6)
        g.egri([(0, 22), (0, 60), (6+s_, 86), (34+s_, 82)], karis(r, '#6A4A6A', .1), 30)
        g.egri([(0, 20), (0, 58), (6+s_, 84), (34+s_, 80)], r, 24)
    elif 'gaga' in h['ek']:
        ac = 6 if ag == 'acik' else 0
        g.cok([(-15, 20+ac), (15, 20+ac), (0, 38+ac)], '#E8803A', 1, 7); g.cok([(-18, 16), (18, 16), (0, 32)], '#FF9F45', 1, 7)
    elif 'gaga2' in h['ek']:
        ac = 9 if ag == 'acik' else 2
        g.el(0, 32+ac, 30, 10, '#E8803A'); g.el(0, 26, 35, 13, '#FFA64D')
    elif 'koala' in h['ek']:
        g.el(0, 14, 17, 24, '#4A4354'); agiz(g, 0, 40, 1, ag)
    elif 'baykus' in h['ek']:
        g.cok([(-11, 14), (11, 14), (0, 32)], '#FFA64D', 1, 7)
    elif ad in ('İnek', 'Eşek', 'Zebra'):
        nr = '#D9788F' if ad == 'İnek' else ('#8C8499' if ad == 'Eşek' else '#D9D3E2')
        g.el(-18, 27, 6, 8, nr); g.el(18, 27, 6, 8, nr); agiz(g, 0, 42, 1, ag, '#3B2A45' if ad != 'Zebra' else '#ffffff')
    else:
        g.el(0, 20, 12 if ad != 'Kedi' else 9, 8.5 if ad != 'Kedi' else 6.5, '#FF7F98' if ad in ('Kedi', 'Tavşan', 'Koyun') else '#4A3040')
        agiz(g, 0, 32, 1, ag)
        if 'dis' in h['ek'] and ag != 'acik':
            g.kutu(-8, 43, 7.5, 11, 2.5, '#ffffff'); g.kutu(.5, 43, 7.5, 11, 2.5, '#ffffff')
    if 'biyik' in h['ek']:
        for sx in (-1, 1):
            for dy in (0, 11):
                g.cizgi([(sx*52, 26+dy), (sx*84, 21+dy*1.5)], '#8A6552', 2.6, .6)
    if 'sakal' in h['ek']:
        g.cok([(-12, 62), (12, 62), (0, 92)], '#FFF4E6', 1, 9)
    c.restore(); c.restore()


# ------------------------------------------------------------------ insanlar
def insan(g, x, y, k, ten='#FFDCC2', sac='#6B4636', tip='bebek', kiyafet='#8FD3C1', t=0., ag='gul', kirp=None, govde=True):
    c = g.c
    if kirp is None:
        kirp = 1. if (t+x*.01) % 3.7 < .13 else 0.
    c.save(); c.translate(x, y); c.scale(max(k, .001), max(k, .001))
    if govde:
        g.el(0, 128, 78 if tip != 'bebek' else 62, 62, kiyafet)
    if tip == 'anne':
        g.el(0, 6, 96, 98, sac); g.kutu(-96, 0, 192, 92, 46, sac)
    for sx in (-1, 1):
        g.el(sx*78, 8, 15, 18, ten); g.el(sx*78, 8, 8, 10, karis(ten, '#E88A7A', .35))
    g.el(0, 6, 80, 76, ten)
    if tip == 'bebek':
        g.egri([(-6, -66), (-16, -96), (22, -96), (12, -76)], sac, 9)
    elif tip == 'anne':
        g.egri([(-84, 2), (-84, -96), (84, -96), (84, 2), (60, -30), (20, -52), (-8, -56), (-30, -30), (-60, -14), (-84, 2)], None, dol=sac)
        g.el(-50, -62, 13, 13, '#FF8FA8'); g.el(-50, -62, 5, 5, '#FFE27A')
    elif tip == 'baba':
        g.egri([(-84, 0), (-92, -104), (92, -108), (84, 0), (74, -34), (50, -48), (0, -46), (-46, -46), (-72, -34), (-84, 0)], None, dol=sac)
        g.egri([(-79, 8), (-72, 104), (72, 104), (79, 8), (66, 42), (34, 34), (0, 32), (-34, 34), (-66, 42), (-79, 8)], None, dol=sac)
        g.el(0, 48, 24, 13, ten)
    elif tip == 'cocuk':
        g.egri([(-84, 0), (-90, -100), (90, -100), (84, 0), (62, -40), (30, -30), (-10, -52), (-40, -44), (-70, -30), (-84, 0)], None, dol=sac)
    yuz(g, 0, 6, .95, kirp, ag if ag == 'uyku' else 'gul', ara=32)
    if tip != 'bebek' or ag != 'uyku':
        agiz(g, 0, 36 if tip != 'baba' else 40, .95, ag)
    else:
        agiz(g, 0, 34, .8, 'uyku')
    c.restore()


# ------------------------------------------------------------------ deniz canlıları
def deniz(g, ad, x, y, k=1., t=0., ag='gul'):
    c = g.c
    kirp = 1. if (t+len(ad)) % 3.3 < .13 else 0.
    c.save(); c.translate(x, y); c.rotate(.04*math.sin(t*1.6)); c.scale(max(k, .001), max(k, .001))
    if ad == 'Balık':
        w = 14*math.sin(t*6)
        g.cok([(-80, 0), (-146, -52+w), (-128, 0), (-146, 52+w)], '#FF8A5C', 1, 18)
        g.egri([(-30, -62), (-10, -110), (40, -104), (46, -56)], None, dol='#FF8A5C')
        g.el(0, 0, 104, 72, '#FFB257')
        for dx in (-34, 6):
            g.yay(dx, 0, 58, -.9, .9, '#FFFFFF', 13, .85)
        g.el(20, 26, 22, 12, '#FF8A5C', aci=.5+.2*math.sin(t*6)); g.el(64, -14, 13, 15*(1-kirp)+1, '#3B2A45'); g.el(68, -19, 4.5, 4.5, '#fff')
        g.yay(80, 14, 12, .3, 2., '#3B2A45', 4.5); g.el(48, 12, 12, 8, '#FF7F98', .5)
    elif ad == 'Ahtapot':
        for i in range(8):
            dx = -84+i*24
            s_ = 16*math.sin(t*3+i)
            g.egri([(dx*.7, 40), (dx, 90), (dx+s_, 110), (dx*1.35+s_, 128)], '#C58BE0', 25)
        g.el(0, -12, 94, 88, '#D6A2EE'); g.el(-40, -56, 14, 9, '#fff', .5, -.5)
        yuz(g, 0, 0, 1.15, kirp); agiz(g, 0, 30, 1.1, ag)
    elif ad == 'Balina':
        g.cok([(-110, -10), (-168, -58+8*math.sin(t*3)), (-150, -8), (-176, 34+8*math.sin(t*3))], '#5FA9DB', 1, 20)
        g.el(0, 0, 126, 88, '#74BDEB'); c.save(); c.new_path(); c.rectangle(-140, 22, 280, 90); c.clip(); g.el(6, 6, 116, 80, '#E6F6FF'); c.restore()
        g.el(-6, 46, 34, 15, '#5FA9DB', aci=.4+.2*math.sin(t*3)); g.el(70, -8, 11, 13*(1-kirp)+1, '#3B2A45'); g.el(74, -12, 4, 4, '#fff')
        g.yay(86, 12, 16, .4, 1.9, '#3B2A45', 4.5); g.el(52, 14, 13, 8, '#FF9DB5', .6)
        for i in range(-2, 3):
            f = (t*.8+i*.13) % 1
            g.el(10+i*17*f, -90-70*math.sin(PI*f*.9), 7, 9, '#BFE6FF', 1-f*.6)
    elif ad == 'Yengeç':
        for sx in (-1, 1):
            for i in range(3):
                g.egri([(sx*70, 24+i*14), (sx*110, 20+i*18), (sx*120, 34+i*20), (sx*(116-i*6), 62+i*12+4*math.sin(t*7+i))], '#E85D5D', 12)
            a = .25*math.sin(t*4+sx)
            c.save(); c.translate(sx*92, -26); c.rotate(sx*(.3+a)); g.cizgi([(0, 30), (sx*14, -12)], '#E85D5D', 16); g.el(sx*18, -36, 34, 30, '#FF7A6E'); g.cok([(sx*18, -36), (sx*4, -80), (sx*36, -80)], '#FFFFFF', .0); g.cok([(sx*18, -40), (sx*8, -74), (sx*30, -74)], '#8ED3F2', 1, 2); c.restore()
            g.cizgi([(sx*26, -40), (sx*28, -74)], '#FF7A6E', 10)
        g.el(0, 14, 96, 62, '#FF7A6E')
        for sx in (-1, 1):
            g.el(sx*28, -80, 17, 17, '#fff'); g.el(sx*28, -79, 9, 10*(1-kirp)+1, '#3B2A45'); g.el(sx*52, 18, 13, 8, '#FFB3B3', .8)
        agiz(g, 0, 16, 1.3, ag)
    elif ad == 'Denizyıldızı':
        c.save(); c.rotate(.12*math.sin(t*2)); g.yildiz(0, 0, 112, '#FF9F6B', n=5, ic=.56)
        for i in range(5):
            a = -PI/2+i*2*PI/5
            g.el(70*math.cos(a), 70*math.sin(a), 9, 9, '#FFD0A8'); g.el(94*math.cos(a), 94*math.sin(a), 6, 6, '#FFD0A8')
        yuz(g, 0, 0, .9, kirp, ara=26); agiz(g, 0, 22, .9, ag); c.restore()
    elif ad == 'Kaplumbağa':
        a = .3*math.sin(t*2.4)
        for sx, dy in ((-64, 40), (56, 46)):
            g.el(sx, dy, 24, 38, '#8FCB7A', aci=(.7 if sx < 0 else -.5)+a)
        g.el(112, -4, 42, 38, '#9BD886'); g.el(-104, 24, 20, 10, '#8FCB7A', aci=-.4)
        g.el(0, 0, 96, 70, '#5FAE84'); g.el(0, -6, 82, 56, '#7CC79B')
        for q in ((0, -10), (-42, -12), (42, -12), (-22, 22), (22, 22)):
            g.el(*q, 17, 14, '#5FAE84')
        g.el(122, -12, 8, 10*(1-kirp)+1, '#3B2A45'); g.el(125, -15, 3, 3, '#fff'); g.yay(128, 4, 9, .3, 2.2, '#3B2A45', 4); g.el(108, 6, 9, 6, '#FF9DB5', .6)
    elif ad == 'Denizanası':
        for i in range(6):
            dx = -62+i*25
            g.egri([(dx, 20), (dx+14*math.sin(t*3+i), 60), (dx-14*math.sin(t*3+i), 100), (dx+10*math.sin(t*3+i+1), 140)], '#F7B3D6', 10, .85)
        c.save(); c.new_path(); c.rectangle(-150, -150, 300, 182); c.clip(); g.el(0, 26, 96, 104, '#FFC7E3'); c.restore()
        for i in range(5):
            g.el(-76+i*38, 30, 19, 13, '#FFC7E3')
        g.el(-40, -34, 14, 9, '#fff', .7, -.6); yuz(g, 0, -4, 1, kirp); agiz(g, 0, 20, 1, ag)
    elif ad == 'Yunus':
        g.cok([(-108, 14), (-160, -20+10*math.sin(t*4)), (-142, 16), (-160, 56+10*math.sin(t*4))], '#6E9FD6', 1, 16)
        g.cok([(-20, -50), (-34, -104), (34, -48)], '#6E9FD6', 1, 12)
        g.el(0, 0, 118, 60, '#86B7E8'); g.el(112, 14, 40, 15, '#86B7E8', aci=.12); g.el(14, 26, 92, 32, '#EEF8FF')
        g.el(4, 44, 16, 32, '#6E9FD6', aci=.8+.2*math.sin(t*4)); g.el(66, -8, 9, 11*(1-kirp)+1, '#3B2A45'); g.el(69, -12, 3.5, 3.5, '#fff'); g.el(56, 10, 12, 7, '#FF9DB5', .6)
        g.yay(104, 6, 26, .35, 1.4, '#4F6F9E', 4)
    c.restore()


# ------------------------------------------------------------------ meyve, sebze
def _yaprak(g, x, y, r=30, aci=-.6, renk='#6CBF6A'):
    g.el(x, y, r, r*.45, renk, aci=aci)


def _sirin(g, y=6, k=1., t=0., ara=28):
    yuz(g, 0, y, k, 1. if t % 3.1 < .13 else 0., ara=ara); agiz(g, 0, y+24*k, k, 'gul')


def yiyecek(g, ad, x, y, k=1., t=0.):
    c = g.c
    c.save(); c.translate(x, y); c.rotate(.05*math.sin(t*2)); c.scale(max(k, .001), max(k, .001))
    if ad == 'Elma':
        g.el(-34, 6, 66, 78, '#F2545B'); g.el(34, 6, 66, 78, '#F2545B'); g.cizgi([(0, -62), (8, -98)], '#8A5A3B', 11); _yaprak(g, 40, -92); g.el(-58, -26, 12, 22, '#fff', .45, .5); _sirin(g, 4, 1, t)
    elif ad == 'Muz':
        g.egri([(-92, -62), (-70, 40), (20, 96), (104, 44), (110, 34), (104, 22), (92, 26), (30, 40), (-30, 10), (-58, -74), (-66, -88), (-92, -82), (-92, -62)], None, dol='#FFD84D')
        g.el(-76, -80, 13, 11, '#8A6A3B'); g.el(103, 34, 9, 11, '#8A6A3B'); c.save(); c.translate(-6, 30); c.rotate(.5); _sirin(g, 0, .8, t, 24); c.restore()
    elif ad == 'Portakal':
        g.el(0, 6, 88, 86, '#FF9F3F'); _yaprak(g, 26, -84); g.el(0, -80, 8, 6, '#6B8F4A')
        for q in ((-56, 40), (60, 34), (-20, 72), (30, 70), (-66, 0), (68, -10)):
            g.el(*q, 3.5, 3.5, '#E8842A')
        _sirin(g, 4, 1, t)
    elif ad == 'Çilek':
        g.egri([(0, 104), (-60, 80), (-104, -10), (-74, -52), (-50, -84), (50, -84), (74, -52), (104, -10), (60, 80), (0, 104)], None, dol='#FF5470')
        for q in ((-52, -20), (52, -20), (-62, 14), (62, 14), (-34, 58), (34, 58), (0, 74), (0, -36)):
            g.el(*q, 4, 6.5, '#FFE08A')
        for i in range(5):
            g.el(-48+i*24, -66+abs(i-2)*5, 13, 27, '#5DB865', aci=(2-i)*.45)
        _sirin(g, 4, 1, t)
    elif ad == 'Üzüm':
        for j, n in enumerate((4, 4, 3, 2, 1)):
            for i in range(n):
                g.el((i-(n-1)/2)*44, -52+j*36, 27, 27, '#9B6BD1' if (i+j) % 2 else '#AD7FE0')
        g.cizgi([(0, -74), (4, -108)], '#8A5A3B', 10); _yaprak(g, 38, -92, 34); _sirin(g, -10, .95, t)
    elif ad == 'Karpuz':
        c.save(); c.new_path(); c.arc(0, -40, 122, 0, PI); c.close_path(); c.clip(); g.el(0, -40, 122, 122, '#4FAE5F'); g.el(0, -40, 106, 106, '#EAF9D8'); g.el(0, -40, 95, 95, '#FF5F6D'); c.restore()
        for q in ((-66, -18), (66, -18), (-44, 24), (44, 24)):
            g.el(*q, 5, 8, '#3B2A45')
        _sirin(g, -14, .95, t)
    elif ad == 'Armut':
        g.el(0, 34, 80, 70, '#C5DB57'); g.el(0, -36, 48, 56, '#C5DB57'); g.cizgi([(0, -88), (8, -114)], '#8A5A3B', 10); _yaprak(g, 38, -104); _sirin(g, 22, 1, t)
    elif ad == 'Kiraz':
        g.egri([(-46, 20), (-40, -50), (0, -90), (26, -104)], '#6B8F4A', 8); g.egri([(52, 24), (50, -40), (40, -80), (26, -104)], '#6B8F4A', 8); _yaprak(g, 60, -100, 34, .3)
        for sx in (-50, 54):
            g.el(sx, 44, 50, 48, '#E23D57'); c.save(); c.translate(sx, 38); _sirin(g, 0, .6, t+sx, 24); c.restore()
    elif ad == 'Havuç':
        for i in range(3):
            g.el(-22+i*22, -92, 13, 38, '#5DB865', aci=(i-1)*.4)
        g.egri([(0, 122), (-22, 100), (-66, -20), (-58, -52), (-46, -78), (46, -78), (58, -52), (66, -20), (22, 100), (0, 122)], None, dol='#FF9040')
        for a, b, yy in ((-50, -26, 30), (22, 44, 44), (-30, -10, 74)):
            g.cizgi([(a, yy), (b, yy)], '#E87528', 6)
        _sirin(g, -24, .95, t, 24)
    elif ad == 'Domates':
        g.el(0, 8, 94, 80, '#F0503F')
        for i in range(5):
            a = -PI/2+(i-2)*.75
            g.el(28*math.cos(a), -66+14*math.sin(a), 24, 9, '#5DB865', aci=a)
        _sirin(g, 8, 1, t)
    elif ad == 'Patlıcan':
        g.el(0, 34, 70, 78, '#6D4A9E'); g.el(0, -26, 50, 60, '#6D4A9E'); g.el(0, -76, 44, 18, '#5DB865'); g.cizgi([(0, -86), (10, -116)], '#5DB865', 14); g.el(-40, 20, 9, 26, '#fff', .3, .2); _sirin(g, 18, 1, t)
    elif ad == 'Mısır':
        g.el(0, -4, 54, 98, '#FFD84D')
        for j in range(8):
            for i in range(4):
                if not (2 < j < 6):
                    g.el(-33+i*22, -72+j*21, 7.5, 7, '#F2BE2E')
        g.el(-42, 50, 26, 66, '#6CBF6A', aci=-.35); g.el(42, 50, 26, 66, '#5DB865', aci=.35); _sirin(g, -4, .9, t, 23)
    elif ad == 'Brokoli':
        g.kutu(-26, 10, 52, 96, 24, '#A6D88A')
        for dx, dy, r in ((-56, -8, 44), (56, -8, 44), (-26, -52, 46), (28, -52, 46), (0, -10, 54)):
            g.el(dx, dy, r, r, '#4FAE5F')
        _sirin(g, -14, 1, t)
    elif ad == 'Biber':
        g.el(-32, 14, 50, 80, '#E8483F'); g.el(32, 14, 50, 80, '#E8483F'); g.el(0, 16, 46, 82, '#F0605A'); g.cizgi([(0, -62), (0, -84), (14, -102)], '#5DB865', 16); _sirin(g, 6, 1, t)
    elif ad == 'Bezelye':
        g.egri([(-126, 6), (-70, 84), (70, 84), (126, 6), (70, 40), (-70, 40), (-126, 6)], None, dol='#5DB865')
        g.egri([(-126, 6), (-70, -44), (70, -44), (126, 6), (70, 84), (-70, 84), (-126, 6)], None, dol='#7CCB6E')
        for i in (-1, 0, 1):
            g.el(i*56, 14, 34, 34, '#A9E08F'); c.save(); c.translate(i*56, 10); _sirin(g, 0, .55, t+i, 20); c.restore()
    elif ad == 'Limon':
        g.el(-88, 6, 20, 14, '#FFE04D'); g.el(88, 6, 20, 14, '#FFE04D'); g.el(0, 6, 92, 70, '#FFE66B'); _yaprak(g, 20, -74); _sirin(g, 4, 1, t)
    c.restore()


# ------------------------------------------------------------------ taşıtlar (sağa bakar)
def _teker(g, x, y, r, t):
    g.el(x, y, r, r, '#4A4354'); g.el(x, y, r*.52, r*.52, '#E9E4EE')
    for i in range(4):
        a = t*5+i*PI/2
        g.cizgi([(x, y), (x+r*.45*math.cos(a), y+r*.45*math.sin(a))], '#A9A4B5', r*.1)


def tasit(g, ad, x, y, k=1., t=0.):
    c = g.c
    c.save(); c.translate(x, y+2*math.sin(t*9)); c.scale(max(k, .001), max(k, .001))
    if ad == 'Araba':
        g.kutu(-78, -74, 150, 90, 40, '#FF7A8A'); g.kutu(-62, -60, 56, 48, 16, '#CFF0FF'); g.kutu(4, -60, 54, 48, 16, '#CFF0FF'); g.kutu(-134, -20, 268, 72, 32, '#FF7A8A'); g.el(124, 6, 11, 13, '#FFE27A'); g.kutu(-134, 26, 268, 12, 6, '#fff', .5)
        _teker(g, -74, 54, 32, t); _teker(g, 78, 54, 32, t)
    elif ad == 'Otobüs':
        g.kutu(-158, -96, 316, 146, 30, '#FFC24D')
        for i in range(4):
            g.kutu(-142+i*66, -78, 54, 52, 12, '#CFF0FF')
        g.kutu(122, -78, 30, 104, 10, '#EAF9FF'); g.kutu(-158, 6, 280, 12, 6, '#fff', .7); _teker(g, -92, 52, 31, t); _teker(g, 82, 52, 31, t)
    elif ad == 'Tren':
        g.kutu(-150, -86, 112, 130, 18, '#6FA8E8'); g.kutu(-134, -68, 78, 50, 12, '#EAF9FF'); g.kutu(-60, -36, 190, 80, 34, '#FF7A8A'); g.kutu(60, -92, 34, 62, 8, '#5B4A7A'); g.kutu(50, -104, 54, 18, 9, '#5B4A7A'); g.el(118, 4, 14, 14, '#FFE27A'); g.kutu(-158, 34, 306, 16, 8, '#5B4A7A')
        for i, w in enumerate((-116, -52, 14, 80)):
            _teker(g, w, 58, 24 if i else 28, t)
        for i in range(3):
            f = (t*.55+i/3) % 1
            g.el(77-f*90, -118-f*84, 14+22*f, 14+20*f, '#ffffff', .9*(1-f))
    elif ad == 'Uçak':
        g.cok([(-112, -14), (-150, -84), (-108, -84), (-66, -20)], '#6FA8E8', 1, 12); g.el(0, 0, 142, 46, '#F7F9FF'); g.cok([(-20, 10), (-76, 88), (-30, 88), (46, 12)], '#6FA8E8', 1, 14); g.el(104, -12, 24, 15, '#8ED3F2')
        for i in range(5):
            g.el(-66+i*32, -10, 9, 10, '#8ED3F2')
        g.kutu(-130, 14, 220, 9, 4, '#FF7A8A')
    elif ad == 'Gemi':
        g.kutu(-54, -84, 100, 60, 12, '#fff'); g.kutu(-10, -134, 38, 56, 6, '#FF7A8A'); g.kutu(-10, -114, 38, 12, 0, '#fff'); g.kutu(-90, -34, 176, 44, 10, '#EAF2FF')
        for i in range(4):
            g.el(-60+i*40, -12, 10, 10, '#6FA8E8')
        g.cok([(-146, 10), (150, 10), (108, 74), (-108, 74)], '#4F7FC4', 1, 14); g.kutu(-140, 22, 280, 10, 5, '#fff', .8)
    elif ad == 'Roket':
        c.rotate(.25); f = 20+10*math.sin(t*22); g.cok([(-24, 78), (24, 78), (0, 118+f)], '#FFB03A', 1, 12); g.cok([(-12, 78), (12, 78), (0, 98+f*.6)], '#FFF0A8', 1, 6)
        for sx in (-1, 1):
            g.cok([(sx*36, 20), (sx*78, 84), (sx*34, 70)], '#FF7A8A', 1, 12)
        g.egri([(-48, 76), (-60, -40), (-30, -106), (0, -134), (30, -106), (60, -40), (48, 76), (20, 86), (-20, 86), (-48, 76)], None, dol='#F7F9FF')
        g.egri([(-35, -84), (-22, -108), (-10, -124), (0, -134), (10, -124), (22, -108), (35, -84), (14, -76), (-14, -76), (-35, -84)], None, dol='#FF7A8A'); g.el(0, -24, 25, 25, '#6FA8E8'); g.el(0, -24, 17, 17, '#CFF0FF')
    elif ad == 'Traktör':
        g.kutu(-104, -110, 104, 96, 16, '#5DB865'); g.kutu(-90, -96, 76, 58, 10, '#EAF9FF'); g.kutu(-104, -30, 236, 70, 22, '#6CCB74'); g.kutu(84, -78, 14, 56, 6, '#5B4A5E'); g.el(124, -4, 11, 12, '#FFE27A'); _teker(g, -66, 36, 56, t*.6); _teker(g, 90, 56, 34, t)
    elif ad == 'Bisiklet':
        for w in (-82, 86):
            g.el(w, 34, 56, 56, None, hat='#4A4354', kal=11)
            for i in range(6):
                a = t*4+i*PI/3
                g.cizgi([(w, 34), (w+50*math.cos(a), 34+50*math.sin(a))], '#B9B4C5', 3)
        for p in ([(-82, 34), (-30, -48), (56, -48), (-6, 34), (-82, 34)], [(-6, 34), (-38, -66)], [(86, 34), (52, -78), (76, -90)]):
            g.cizgi(p, '#FF7A8A', 11)
        g.kutu(-68, -82, 58, 17, 8, '#5B4A5E')
    elif ad == 'İtfaiye':
        g.kutu(-160, -48, 230, 92, 14, '#F0503F'); g.kutu(76, -78, 84, 122, 20, '#F0503F'); g.kutu(94, -62, 58, 46, 10, '#CFF0FF'); g.kutu(104, -94, 28, 16, 7, '#6FC3FF' if int(t*4) % 2 else '#FFE27A')
        g.kutu(-160, 10, 320, 12, 5, '#fff', .9); c.save(); c.translate(-140, -58); c.rotate(-.12); g.cizgi([(0, 0), (190, 0)], '#E9E4EE', 7); g.cizgi([(0, -22), (190, -22)], '#E9E4EE', 7)
        for i in range(8):
            g.cizgi([(12+i*24, 0), (12+i*24, -22)], '#E9E4EE', 6)
        c.restore(); _teker(g, -98, 50, 32, t); _teker(g, 106, 50, 32, t)
    c.restore()


def balon(g, x, y, k, renk, t=0., ip=True):
    if ip:
        g.egri([(x, y+66*k), (x+10*k*math.sin(t*2), y+100*k), (x-10*k*math.sin(t*2), y+130*k), (x+5*k*math.sin(t*2), y+165*k)], '#8A7A9A', 3*k, .8)
    g.cok([(x-9*k, y+72*k), (x+9*k, y+72*k), (x, y+58*k)], karis(renk, '#6A4A6A', .15), 1, 4*k)
    g.el(x, y, 52*k, 63*k, renk); g.el(x-20*k, y-26*k, 9*k, 16*k, '#fff', .55, .5)


def kelebek(g, x, y, k, renk, t=0., aci=0.):
    c = g.c; f = .35+.65*abs(math.sin(t*5))
    c.save(); c.translate(x, y); c.rotate(aci); c.scale(max(k, .001), max(k, .001))
    for sx in (-1, 1):
        c.save(); c.scale(sx*f, 1)
        g.el(34, -22, 34, 30, renk, aci=-.5); g.el(26, 22, 24, 22, karis(renk, '#ffffff', .35), aci=.5); g.el(38, -24, 13, 12, '#fff', .75); c.restore()
        g.egri([(0, -26), (sx*4, -44), (sx*12, -50), (sx*17, -50)], '#5B4A5E', 3.5)
    g.el(0, 0, 7, 28, '#5B4A5E'); c.restore()


def cicek(g, x, y, k, renk, t=0., sap=90):
    s_ = 7*math.sin(t*1.4+x)*k
    g.egri([(x, y+sap*k), (x, y+sap*.6*k), (x+s_*.5, y+sap*.3*k), (x+s_, y)], '#6CBF6A', 7*k); g.el(x+13*k, y+sap*.6*k, 17*k, 8*k, '#6CBF6A', aci=-.5)
    for i in range(6):
        a = i*PI/3+.15*math.sin(t)
        g.el(x+s_+19*k*math.cos(a), y+19*k*math.sin(a), 14*k, 14*k, renk)
    g.el(x+s_, y, 12*k, 12*k, '#FFD95C')


def ay(g, x, y, r, t=0., uyku=True):
    c = g.c
    c.push_group(); g.el(x, y, r, r, '#FFE9A8'); c.set_operator(cairo.OPERATOR_DEST_OUT); g.el(x+r*.48, y-r*.2, r*.82, r*.82, '#000000'); c.set_operator(cairo.OPERATOR_OVER); c.pop_group_to_source(); c.paint()
    X, Y = x-r*.5, y+r*.12
    g.yay(X-r*.12, Y-r*.06, r*.1, .15*PI, .85*PI, '#8A6A4A', r*.045); g.yay(X+r*.17, Y-r*.02, r*.1, .15*PI, .85*PI, '#8A6A4A', r*.045)
    g.yay(X+r*.04, Y+r*.16, r*.1, .15*PI, .85*PI, '#8A6A4A', r*.04); g.el(X-r*.22, Y+r*.14, r*.09, r*.06, '#FFB59A', .7)


def tepe(g, W, H, y, renk, faz, gen=.0045, yuk=38):
    c = g.c; c.new_path(); c.move_to(0, H)
    for i in range(0, W+17, 16):
        c.line_to(i, y+yuk*math.sin(i*gen+faz)+yuk*.4*math.sin(i*gen*2.3+faz*1.7))
    c.line_to(W, H); c.close_path(); g.renk(renk); c.fill()
