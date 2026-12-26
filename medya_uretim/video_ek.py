"""İkinci video paketi: 38 yeni kısa bölüm, 4 resimli masal, 6 kesintisiz uyku sahnesi. video.py tarafından yüklenir."""
import video as V_
from video import *
from cizim_ek import *

K_, A_, Y_, M_, S_, T_, P_ = '#F0606E', '#4A90E2', '#4FB866', '#9B6BD1', '#F7C52E', '#FF8E3C', '#FF7FA8'
RK = (P_, A_, Y_, T_, M_)
n4 = O(401, 60, 'major', ('C G Am F', 'F G C C'), 108, 4, ['kalimba', 'gitar'], eslik='gitar')
n5 = O(409, 65, 'major', ('F Dm Bb C', 'Bb C F F'), 100, 4, ['celesta', 'kalimba'])
n6 = O(419, 62, 'major', ('D Bm G A', 'G A D D'), 116, 4, ['gitar', 'kalimba'], eslik='gitar')
n7 = O(421, 57, 'major', ('A E F#m D', 'D E A A'), 96, 4, ['kutu', 'kalimba'])
s3 = O(431, 60, 'major', ('C Em F G', 'Am F G C'), 60, 4, ['kutu', 'koro'])
s4 = O(433, 58, 'major', ('Bb Gm Eb F', 'Eb F Bb Bb'), 54, 3, ['celesta', 'arp'], islak=.4)
uy = 'uyku'
eb = lambda L: (lambda g, i, x, y, k, t: esya(g, L[i], x, y, k, t))
uz = lambda L: hl(L)


def uzay(g, t, a='#23244F', b='#5B4A8F'):
    def f(q):
        dogrusal(q.c, W, H, a, b)
    sabit(g, 'uzay'+a, f); r = R_(31)
    for _ in range(60): x, y, s, p = r.uniform(0, W), r.uniform(0, H), r.uniform(2, 7), r.uniform(0, 6.28); g.el(x, y, s*.5, s*.5, '#FFF3C4', .4+.4*math.sin(t*1.3+p))


def olcek(g, x, y, z, fn, aci=0):
    if z <= .01: return
    g.c.save(); g.c.translate(x, y); g.c.rotate(aci); g.c.scale(z, z); fn(); g.c.restore()


def bolumlu(ad, n, per, ciz, arka, son=1.):
    """ciz(g, i, v, t, cik) her bölüm için çağrılır"""
    D = BASLIK+per*n+son

    def kare(g, t):
        arka(g, t); u = t-BASLIK
        if 0 <= u < per*n: i = int(u//per); v = u-i*per; ciz(g, i, v, t, 1-yum((v-per+.35)/.3))
        giris(g, t, ad)
    return D, kare


# ---------------- kelime kartları
kr = lambda id, ad, ac, L, arka, muz, per=5.4, z=None: vid(id, ad, og, 18, ac, lambda: kartlar(ad, z or hl(L), eb(L), arka, per), muz)
kr('v37', 'Evdeki Eşyalar', 'Kaşıktan anahtara sekiz eşya. Evde aynısını birlikte bulun.', EV, desen('#FFF1E0', '#E9F4FF', '#ffffff'), n4)
kr('v38', 'Giysilerim', 'Şapka, kazak, çorap ve arkadaşları. Giyinirken tekrar edin.', GIYSI, desen('#EAF0FF', '#FFEFF5', '#ffffff'), n5)
kr('v39', 'Oyuncaklarım', 'Top, küpler, uçurtma ve daha fazlası.', OYUNCAK, desen('#FFF6D9', '#EAFBF0', '#ffffff'), n6)
kr('v40', 'Çalgılar', 'Yedi çalgı ve adları. Nasıl çalındığını elinizle gösterin.', CALGI, desen('#F1E9FF', '#FFF3E4', '#ffffff'), nese3)
kr('v41', 'Hava Bugün Nasıl?', 'Güneşli, yağmurlu, karlı… Sonra pencereden birlikte bakın.', HAVA, lambda g, t: zemin(g, '#9ED4F7', '#E8F6FF'), n7)
kr('v42', 'Minik Böcekler', 'Uğur böceği, arı, salyangoz ve dostları.', BOCEK, lambda g, t: cayir(g, t, gunes=False), n4)
kr('v43', 'Gezegenler', 'Güneş’e yakından uzağa sekiz gezegen.', GEZ, uzay, s3, 6, [(x, '#6A5AC0') for x in GEZ])
kr('v44', 'Sevimli Dinozorlar', 'Beş dinozor arkadaş tanışmaya geldi.', DINO, lambda g, t: cayir(g, t, '#FFE3C2', '#FFFBEF', '#B7D77E', '#9CC565'), n6, 7)
ENG = [('Kedi', 'Cat'), ('Köpek', 'Dog'), ('Kuş', 'Bird'), ('Balık', 'Fish'), ('Fil', 'Elephant'), ('Aslan', 'Lion'), ('Tavşan', 'Rabbit'), ('Ayı', 'Bear')]


def ingilizce():
    def ciz(g, i, x, y, k, t):
        a = ENG[i][0]; nesne(g, 'Civciv' if a == 'Kuş' else a, 1.35, t, 'acik' if t % 1.2 < .5 else 'gul')
    return kartlar('İngilizce Hayvanlar', [(f'{a}  ·  {b}', '#4A6FC0') for a, b in ENG], ciz, desen('#E4F1FF', '#FFF4E2', '#ffffff'), 5.6)


vid('v45', 'İngilizce Hayvanlar', og, 30, 'Sekiz hayvanın Türkçe ve İngilizce adı.', ingilizce, n5)
ENR = [('Kırmızı', 'Red', K_), ('Mavi', 'Blue', A_), ('Sarı', 'Yellow', '#E8B51E'), ('Yeşil', 'Green', Y_), ('Turuncu', 'Orange', T_), ('Mor', 'Purple', M_), ('Pembe', 'Pink', P_)]


def ingrenk():
    def ciz(g, i, x, y, k, t): [balon(g, dx, dy+10*math.sin(t*2+dx), z, ENR[i][2], t+dx) for dx, dy, z in ((-120, 10, 1.1), (120, 10, 1.1), (0, -36, 1.5))]
    return kartlar('İngilizce Renkler', [(f'{a}  ·  {b}', r) for a, b, r in ENR], ciz, lambda g, t: zemin(g, '#EAF6FF', '#FFFDF5'), 5.4)


vid('v46', 'İngilizce Renkler', og, 30, 'Yedi rengin Türkçe ve İngilizce adı.', ingrenk, n6)

# ---------------- sayılar ve düşünme
SAY = 'On Bir|On İki|On Üç|On Dört|On Beş|On Altı|On Yedi|On Sekiz|On Dokuz|Yirmi'.split('|')


def onbir():
    per = 5.6; ef = [(BASLIK+i*per+.5+.12*j, j % 10) for i in range(10) for j in range(11+i) if j % 2 == 0]

    def ciz(g, i, v, t, cik):
        n = 11+i; r = RK[i % 5]; olcek(g, 250, 290, zip_(v/.7)*cik, lambda: g.yazi(str(n), 0, 0, 270, r, dis='#ffffff')); etiket(g, SAY[i], 250, 560, 66, r, zip_((v-.4)/.7)*cik)
        for j in range(n): olcek(g, 590+j % 5*140, 110+j//5*146-6*abs(math.sin(t*3+j)), zip_((v-.5-j*.12)/.5)*cik, lambda: (g.el(0, 0, 50, 50, ('#FF8FA8', '#FFC95C', '#8FD3F2', '#8FD9B6')[j//5]), yuz(g, 0, -4, .52, 1. if (t+j*.3) % 3 < .13 else 0), agiz(g, 0, 14, .52)))
    D, k = bolumlu('11’den 20’ye Sayalım', 10, per, ciz, desen('#EDF6FF', '#FFF0F5', '#ffffff')); return D, k, ef


vid('v47', '11’den 20’ye Sayalım', og, 36, 'Gülümseyen toplarla on birden yirmiye.', onbir, nese2, 12, 'say')


def gerisayim():
    per = 3.4; D = BASLIK+per*11+16

    def kare(g, t):
        u = t-BASLIK; f = max(0, u-per*11); h = f*f*26; z = min(1, h/900)
        sabit(g, 'gs', lambda q: dogrusal(q.c, W, H, '#8FD0F5', '#EAF8FF'))
        if z > 0: g.kutu(0, 0, W, H, 0, '#23244F', yum(z))
        if z > .3: r = R_(3); [g.yildiz(r.uniform(0, W), (r.uniform(0, H)+f*60) % H, r.uniform(3, 9), '#FFF3C4', a=(z-.3)/.7) for _ in range(50)]
        dy = min(h, 760)
        if dy < 740: g.c.save(); g.c.translate(0, dy); tepe(g, W, H, 590, '#A9DE8E', .4); g.kutu(790, 560, 260, 40, 14, '#8C879B'); g.kutu(1010, 300, 22, 270, 8, '#C9553F'); [hayvan(g, n, x, 520, .62, t+i, 'acik', el=1) for i, (n, x) in enumerate((('Kedi', 130), ('Panda', 280)))]; g.c.restore()
        s = 3*math.sin(t*40) if u > per*9 else 0; Y = 430 if f == 0 else 430-min(120, f*40)+14*math.sin(t*1.5)
        if u > per*10: [g.el(920+R_(int(t*12)+i).uniform(-50, 50), Y+150+R_(int(t*12)+i+50).uniform(0, 90), 34, 30, '#fff', .55) for i in range(8) if f < 5]
        g.c.save(); g.c.translate(920+s, Y); g.c.rotate(-.25); tasit(g, 'Roket', 0, 0, 1.25, t); g.c.restore()
        if 0 <= u < per*11: i = int(u//per); v = u-i*per; n = 10-i; olcek(g, 470, 300, zip_(v/.6)*(1-yum((v-per+.3)/.28)), lambda: g.yazi(str(n), 0, 0, 380, RK[n % 5], dis='#ffffff'))
        if f > 0: etiket(g, 'Kalkış!' if f < 4 else 'Uzaydayız!', 470, 330, 92, '#D9527A', zip_(f/.6) if f < 4 else zip_((f-4)/.6))
        giris(g, t, 'Geri Sayım')
    return D, kare, [(BASLIK+i*per+.05, 9-i if i < 10 else 0) for i in range(11)]


vid('v48', 'Geri Sayım', og, 30, 'Ondan sıfıra sayıp roketi uzaya gönderiyoruz.', gerisayim, n6, 21)


def farkli():
    L = [('Elma', 'Muz'), ('Kedi', 'Balık'), ('Araba', 'Uçak'), ('Ördek', 'Fil'), ('Çilek', 'Havuç'), ('Panda', 'Kirpi'), ('Şapka', 'Çorap')]; Y = (2, 0, 3, 1, 2, 0, 3); per = 8.4

    def n(g, a, k, t):
        esya(g, a, 0, 0, k*.86, t) if a in GIYSI else nesne(g, a, k*.82, t)

    def ciz(g, i, v, t, cik):
        a, b = L[i]; ac = v > 5
        for j in range(4):
            x = 190+j*300; F = j == Y[i]; z = zip_((v-.2-j*.15)/.7)*cik*(1+.18*yum((v-5)/.4)*(1 if F else -1.2))
            if F and ac: g.el(x, 320, 150, 150, '#FFE9A8', cik)
            olcek(g, x, 320, z, lambda: n(g, b if F else a, 1, t+j))
        konfeti(g, v-5, i, 190+Y[i]*300, 320, 1.4, 24); etiket(g, 'Hangisi farklı?' if not ac else f'{b}!', W/2, 636, 72, MUR if not ac else '#D9527A', zip_((v-.6)/.6)*cik if not ac else zip_((v-5)/.6)*cik)
    D, k = bolumlu('Hangisi Farklı?', 7, per, ciz, desen('#FFF5E3', '#EAF3FF', '#ffffff')); return D, k, [BASLIK+i*per+5 for i in range(7)]


vid('v49', 'Hangisi Farklı?', og, 30, 'Dört resimden farklı olanı bulun. Önce çocuğunuz göstersin.', farkli, n7, 6)


def eksik():
    L = [('Kedi', 'Elma', 'Top'), ('Araba', 'Ayı', 'Muz'), ('Balık', 'Şapka', 'Çilek'), ('Davul', 'Tavşan', 'Roket'), ('Ördek', 'Bardak', 'Üzüm')]; Y = (1, 0, 2, 1, 0); per = 13

    def n(g, a, t): esya(g, a, 0, 0, 1, t) if a in OYUNCAK+GIYSI+CALGI+EV else nesne(g, a, 1, t)

    def ciz(g, i, v, t, cik):
        p = yum((v-4.4)/.5)*(1-yum((v-6)/.5))
        for j in range(3):
            if j == Y[i] and 5 < v < 9.6: olcek(g, 250+j*390, 320, zip_((v-6.4)/.6)*cik, lambda: g.yazi('?', 0, 0, 220, '#D9527A', dis='#ffffff')); continue
            olcek(g, 250+j*390, 320, zip_((v-.2-j*.2)/.7 if v < 9 or j != Y[i] else (v-9.6)/.7)*cik*1.05, lambda: n(g, L[i][j], t+j))
        if p > 0: g.kutu(-20, -760+780*p, W+40, 560, 40, '#B79BE8'); [g.el(80+q*160, -760+780*p+500, 34, 34, '#fff', .4) for q in range(8)]
        s, z = ('İyi bak!', (v-.6)/.6) if v < 4.4 else ('Ne eksildi?', (v-6.6)/.6) if v < 9.6 else (L[i][Y[i]]+'!', (v-9.7)/.6)
        konfeti(g, v-9.6, i, 250+Y[i]*390, 320, 1.4, 24); etiket(g, s, W/2, 640, 72, MUR if v < 9.6 else '#D9527A', zip_(z)*cik)
    D, k = bolumlu('Ne Eksildi?', 5, per, ciz, desen('#F3ECFF', '#EAFBF3', '#ffffff')); return D, k, [BASLIK+i*per+9.6 for i in range(5)]


vid('v50', 'Ne Eksildi?', og, 36, 'Üç resme bakın, perde kapanınca hangisi kayboldu?', eksik, n5, 6)


def siradaki():
    L = [('Elma', 'Muz', 'Elma', 'Muz', 'Elma', 'Muz'), ('Kedi', 'Kedi', 'Ayı', 'Kedi', 'Kedi', 'Ayı'), ('Çilek', 'Limon', 'Üzüm', 'Çilek', 'Limon', 'Üzüm'), ('Araba', 'Otobüs', 'Otobüs', 'Araba', 'Otobüs', 'Otobüs'), ('Panda', 'Civciv', 'Panda', 'Civciv', 'Panda', 'Civciv')]; per = 11

    def ciz(g, i, v, t, cik):
        ac = v > 7.4
        for j in range(6):
            x = 130+j*204; g.kutu(x-92, 220, 184, 210, 30, '#ffffff', .85*cik)
            if j < 5: olcek(g, x, 326, zip_((v-.4-j*.55)/.5)*cik*.74, lambda: nesne(g, L[i][j], 1, t+j))
            elif not ac: olcek(g, x, 326, zip_((v-3.6)/.6)*cik, lambda: g.yazi('?', 0, 0, 150, '#D9527A'))
            else: olcek(g, x, 326, zip_((v-7.4)/.6)*cik*.82, lambda: nesne(g, L[i][5], 1, t, 'acik'))
        konfeti(g, v-7.4, i, 1150, 320, 1.4, 24); etiket(g, 'Sırada ne var?' if not ac else L[i][5]+'!', W/2, 600, 74, MUR if not ac else '#D9527A', zip_((v-3.6)/.6 if not ac else (v-7.4)/.6)*cik)
    D, k = bolumlu('Sırada Ne Var?', 5, per, ciz, desen('#E6F8E3', '#FFF3E6', '#ffffff')); return D, k, [(BASLIK+i*per+.4+j*.55, j) for i in range(5) for j in range(5)]+[BASLIK+i*per+7.4 for i in range(5)]


vid('v51', 'Sırada Ne Var?', og, 36, 'Örüntüyü izleyin ve sıradakini tahmin edin.', siradaki, n4, 6.5)


def kactane():
    L = [('Civciv', 2), ('Elma', 3), ('Balık', 4), ('Çilek', 5), ('Kedi', 3), ('Limon', 6)]; per = 10; AD = 'Sıfır Bir İki Üç Dört Beş Altı'.split()

    def ciz(g, i, v, t, cik):
        a, n = L[i]; sut = 3
        for j in range(n):
            sat = (n+2)//3; so = min(3, n-j//3*3); x = W/2+(j % 3-(so-1)/2)*250; y = 300+(j//3-(sat-1)/2)*230; s = v > 4+j*.6
            olcek(g, x, y-(20*max(0, math.sin((v-4-j*.6)*5)) if 0 < v-4-j*.6 < .63 else 0), zip_((v-.2)/.7)*cik*.78, lambda: nesne(g, a, 1, t+j, 'acik' if s else 'gul'))
            if s: olcek(g, x+86, y-80, zip_((v-4-j*.6)/.4)*cik, lambda: (g.el(0, 0, 36, 36, '#D9527A'), g.yazi(str(j+1), 0, 0, 48, '#ffffff')))
        so = 4+n*.6; etiket(g, 'Kaç tane?' if v < so else f'{AD[n]} tane!', W/2, 640, 74, MUR if v < so else '#D9527A', zip_((v-.7)/.6 if v < so else (v-so)/.5)*cik); konfeti(g, v-so, i, W/2, 300, 1.4, 22)
    D, k = bolumlu('Kaç Tane?', 6, per, ciz, desen('#FFF0F4', '#EAF6FF', '#ffffff')); return D, k, [(BASLIK+i*per+4+j*.6, j) for i, (_, n) in enumerate(L) for j in range(n)]


vid('v52', 'Kaç Tane?', og, 30, 'Önce tahmin edin, sonra birlikte sayın.', kactane, nese1, 8, 'say')


def boylar():
    L = [('Fil', 'Kedi', 'Civciv'), ('Karpuz', 'Elma', 'Kiraz'), ('Balina', 'Kaplumbağa', 'Balık')]; per = 12

    def ciz(g, i, v, t, cik):
        for j, (kk, x) in enumerate(((1.75, 290), (1.1, 710), (.58, 1040))): olcek(g, x, 520-150*kk, zip_((v-.4-j*2.6)/.8)*cik*kk, lambda: nesne(g, L[i][j], 1, t+j, 'acik'))
        for j, (s, x) in enumerate((('Büyük', 290), ('Orta', 710), ('Küçük', 1040))): etiket(g, s, x, 636, 60, RK[j], zip_((v-.9-j*2.6)/.7)*cik)
    D, k = bolumlu('Büyük, Orta, Küçük', 3, per, ciz, lambda g, t: cayir(g, t, gunes=False)); return D, k, [BASLIK+i*per+.4+j*2.6 for i in range(3) for j in range(3)]


vid('v53', 'Büyük, Orta, Küçük', og, 24, 'Üç boy arkadaş yan yana. Evdeki kaşıkları da sıralayın.', boylar, n7, 11)


def sekilyerlestir():
    L = [('Daire', P_), ('Kare', A_), ('Üçgen', Y_), ('Yıldız', '#F2B21E'), ('Kalp', K_)]; per = 8.4

    def sk(g, i, r, a=1.):
        [lambda: g.el(0, 0, 92, 92, r, a), lambda: g.kutu(-84, -84, 168, 168, 20, r, a), lambda: g.cok([(0, -84), (94, 76), (-94, 76)], r, a, 20), lambda: g.yildiz(0, 6, 104, r, a=a), lambda: g.kalp(0, 0, 100, r, a)][i]()

    def ciz(g, i, v, t, cik):
        g.kutu(60, 330, W-120, 230, 44, '#C99A6B'); g.kutu(60, 540, W-120, 40, 20, '#A5714F')
        for j in range(5): olcek(g, 190+j*225, 440, .92, lambda: (sk(g, j, '#8A5A3B'), sk(g, j, L[j][1]) if j < i or (j == i and v > 5) else None))
        x = 190+i*225
        if v < 5.02:
            f = yum((v-1.4)/2.6); X = W/2+(x-W/2)*f; Y = 150+290*yum((v-4)/.8); olcek(g, X, Y, zip_(v/.7)*.92, lambda: (sk(g, i, L[i][1]), yuz(g, 0, 0 if i != 2 else 20, .9), agiz(g, 0, 32 if i != 2 else 46, .9)), .5*math.sin(t*3)*(1-f))
        konfeti(g, v-5, i, x, 420, 1.4, 24); etiket(g, L[i][0], W/2, 650, 70, L[i][1], zip_((v-.6)/.6)*cik)
    D, k = bolumlu('Şekilleri Yerleştir', 5, per, ciz, desen('#EAF3FF', '#FFF6E6', '#ffffff')); return D, k, [BASLIK+i*per+5 for i in range(5)]


vid('v54', 'Şekilleri Yerleştir', og, 24, 'Her şekil kendi yuvasına. Nereye gideceğini tahmin edin.', sekilyerlestir, n4, 22)


def kutudan():
    L = ['Kedi', 'Top', 'Civciv', 'Uçurtma', 'Penguen', 'Roket', 'Çilek']; per = 7.6

    def ciz(g, i, v, t, cik):
        r = RK[i % 5]; ac = yum((v-2.8)/.35); s = .09*math.sin(t*28)*(1 if 1.2 < v < 2.8 else 0); h = zip_((v-2.9)/.8)
        g.c.save(); g.c.translate(W/2, 520); g.c.rotate(s)
        if ac > 0: olcek(g, 0, -90-190*min(1, h), max(.02, h)*1.12, lambda: esya(g, L[i], 0, 0, 1, t) if L[i] in OYUNCAK else nesne(g, L[i], 1, t, 'acik'))
        g.kutu(-160, -110, 320, 210, 26, r); g.kutu(-24, -110, 48, 210, 4, '#fff', .8); g.c.save(); g.c.translate(-176, -120); g.c.rotate(-1.7*ac); g.kutu(0, -40, 352, 58, 18, karis(r, KO, .14)); g.kutu(150, -40, 52, 58, 4, '#fff', .8); g.c.restore(); g.c.restore()
        konfeti(g, v-2.9, i, W/2, 300, 1.5, 34); etiket(g, 'Kutuda ne var?' if v < 2.8 else L[i]+'!', W/2, 664, 66, MUR if v < 2.8 else '#D9527A', zip_((v-.3)/.6 if v < 2.8 else (v-3)/.6)*cik)
    D, k = bolumlu('Kutuda Ne Var?', 7, per, ciz, desen('#FFF0E3', '#F0EAFF', '#ffffff')); return D, k, [BASLIK+i*per+2.9 for i in range(7)]


vid('v55', 'Kutuda Ne Var?', oy, 18, 'Titreyen kutudan her seferinde bir sürpriz çıkıyor.', kutudan, n6, 7)


def agacarkasi():
    L = [('Sincap', 0), ('Ayı', 2), ('Tilki', 1), ('Tavşan', 0), ('Baykuş', 2), ('Kirpi', 1)]; per = 8.6

    def ciz(g, i, v, t, cik):
        a, yer = L[i]; cikis = yum((v-4.6)/.6)*cik; bak = max(0, math.sin((v-1.4)*2.4))*.32 if 1.4 < v < 4 else 0
        for j in range(3):
            x = 240+j*400
            if j == yer: hayvan(g, a, x+150*max(cikis, bak), 430-40*abs(math.sin(t*5))*cikis, 1.05, t, 'acik' if cikis > .5 else 'gul', el=cikis)
            g.kutu(x-62, 260, 124, 330, 30, '#9A6A48'); [g.el(x+dx, 210+dy, rr, rr, '#6DB57A' if (dx+j) % 2 else '#7CC486') for dx, dy, rr in ((-90, 10, 92), (90, 10, 92), (0, -60, 110), (0, 30, 90))]
        konfeti(g, v-4.7, i, 240+yer*400+150, 400, 1.4, 24); etiket(g, 'Kim saklandı?' if v < 4.6 else a+'!', W/2, 652, 72, MUR if v < 4.6 else '#D9527A', zip_((v-.4)/.6 if v < 4.6 else (v-4.7)/.6)*cik)
    D, k = bolumlu('Ağacın Arkasında Kim Var?', 6, per, ciz, orman); return D, k, [BASLIK+i*per+4.7 for i in range(6)]


vid('v56', 'Ağacın Arkasında Kim Var?', oy, 18, 'Ormanda saklambaç. Kulağını görünce tahmin edin.', agacarkasi, n5, 8.6)

# ---------------- doğa ve hayat
BOY = ['Bir yumurta', 'Minik tırtıl', 'Yaprak yiyor', 'Kozaya giriyor', 'Bekliyoruz', 'Kelebek oldu!']


def kelebekoyku():
    per = 9.4

    def ciz(g, i, v, t, cik):
        g.egri([(120, 520), (420, 440), (820, 470), (1180, 400)], '#9A6A48', 26); g.el(900, 505, 190, 74, '#6CBF6A', aci=.12); g.cizgi([(740, 486), (1070, 526)], '#58A857', 6)
        if i == 0: g.el(880, 450, 34, 42, '#FFF6DE'); yuz(g, 880, 448, .42, 1., ara=26); g.el(880, 450, 60+8*math.sin(t*3), 66+8*math.sin(t*3), None, .6, hat='#FFE27A', kal=5)
        if i == 1: esya(g, 'Tırtıl', 860-60+v*10, 440, .5, t)
        if i == 2: esya(g, 'Tırtıl', 800+20*math.sin(t), 410, .8+.05*v, t); [g.el(980+q*46, 470+q*14, 26, 24, '#A5D8FF' if False else '#DDF3D2') for q in range(min(4, int(v/1.7)))]
        if i in (3, 4): s = .05*math.sin(t*2) if i == 3 else .1*math.sin(t*9)*yum((v-5)/2); olcek(g, 640, 456, 1, lambda: (g.cizgi([(0, 0), (0, 30)], '#C9B28A', 8), g.el(0, 110, 56, 88, '#D9C79A'), [g.yay(0, 60+q*34, 44, .15*PI, .85*PI, '#B9A270', 6) for q in range(4)], yuz(g, 0, 100, .6, 1., 'uyku', ara=28)), s)
        if i == 5: kelebek(g, 640+300*math.sin(v*.8), 300-80*math.sin(v*1.1), 2.1, P_, t, .15*math.sin(v)); [cicek(g, 150+q*200, 610, 1.2, RK[q % 5], t+q) for q in range(6)]; konfeti(g, v-.2, 5, 640, 300, 1.6, 30)
        etiket(g, BOY[i], W/2, 654, 72, RK[i % 5], zip_((v-.5)/.7)*cik)
    D, k = bolumlu('Tırtıldan Kelebeğe', 6, per, ciz, lambda g, t: cayir(g, t)); return D, k, [BASLIK+i*per+.05 for i in range(6)]


vid('v57', 'Tırtıldan Kelebeğe', og, 30, 'Küçük bir tırtılın büyük değişimi.', kelebekoyku, s3, 27)
TOH = ['Tohum toprağa', 'Yağmur yağıyor', 'Güneş ısıtıyor', 'Minik bir filiz', 'Büyüyor, büyüyor', 'Kocaman bir çiçek!']


def tohum():
    per = 9

    def ciz(g, i, v, t, cik):
        b = [0, 0, .06, .06+.2*yum(v/5), .26+.5*yum(v/6), .76+.24*yum(v/3)][i]
        g.kutu(-10, 520, W+20, 220, 0, '#A5714F'); g.kutu(-10, 508, W+20, 26, 12, '#8FD07C'); r = R_(2); [g.el(r.uniform(0, W), r.uniform(560, 700), 8, 6, '#8A5A3B') for _ in range(30)]
        if i == 2: gunes(g, 980, 170, 84, t)
        if i == 1: g.bulut(640, 130, 1.8, '#B8C9DE'); yuz(g, 640, 126, 1.); agiz(g, 640, 158, 1.); [g.cizgi([(X, (Y := 210+((t*330+q*73) % 300))), (X-3, Y+20)], '#6FB6F2', 6) for q in range(14) for X in (440+q*31,)]
        ty = 590 if i else 200+390*yum((v-1)/2.4)
        if b < .3: g.el(640, ty, 20, 28, '#E8C27A'); yuz(g, 640, ty-2, .26, 0, ara=26)
        if b > .02:
            ust = 520-330*b; g.egri([(640, 575), (630, 540), (650+10*math.sin(t), (520+ust)/2), (640+8*math.sin(t*1.4), ust)], '#6CBF6A', 10+12*b)
            for q in range(int(b*6)): y = 500-q*58; g.el(640+(46 if q % 2 else -46), y, 46, 19, '#6CBF6A', aci=-.4 if q % 2 else .4)
            if b > .74: z = yum((b-.74)/.24); X = 640+8*math.sin(t*1.4); [g.el(X+92*z*math.cos(q*PI/4+.1*math.sin(t)), ust+92*z*math.sin(q*PI/4+.1*math.sin(t)), 54*z, 44*z, P_, aci=q*PI/4) for q in range(8)]; g.el(X, ust, 64*z, 64*z, '#FFD95C'); yuz(g, X, ust-6, .66*z); agiz(g, X, ust+18, .7*z, 'acik')
        if i == 5: [kelebek(g, 640+330*math.sin(t*.6+q*3), 230+80*math.sin(t+q), .9, (A_, S_)[q], t) for q in range(2)]
        etiket(g, TOH[i], W/2, 662, 66, RK[i % 5], zip_((v-.5)/.7)*cik)
    D, k = bolumlu('Tohumdan Çiçeğe', 6, per, ciz, lambda g, t: zemin(g, '#BDE8FF', '#F3FCFF')); return D, k, [BASLIK+i*per+.05 for i in range(6)]


vid('v58', 'Tohumdan Çiçeğe', og, 30, 'Bir tohum su ve güneşle nasıl büyür?', tohum, n7, 53)
GUN = [('Günaydın!', '#F2A92E'), ('Kahvaltı', T_), ('Oyun zamanı', Y_), ('Öğle uykusu', A_), ('Park', P_), ('İyi geceler', M_)]


def gunum():
    per = 9.4

    def ciz(g, i, v, t, cik):
        if i == 5: gece_g(g, t); ay(g, 1080, 160, 92)
        elif i == 3: zemin(g, '#C9D8F2', '#EEF3FF')
        elif i == 4: cayir(g, t)
        elif i == 0: zemin(g, '#FFD9A8', '#FFF6E4'); gunes(g, 980, 520-280*yum(v/4), 100, t); tepe(g, W, H, 590, '#A9DE8E', .4)
        else: desen('#FFF1E0', '#EAF6FF', '#ffffff')(g, t)
        if i == 0: hayvan(g, 'Ayı', 430, 390, 1.35, t, 'acik', el=.5+.5*math.sin(t*3))
        if i == 1: hayvan(g, 'Ayı', 640, 300, 1.25, t, 'acik' if t % .8 < .4 else 'gul'); g.kutu(200, 440, 880, 60, 26, '#C99A6B'); [yiyecek(g, a, x, 400, .5, t) for a, x in (('Elma', 330), ('Muz', 960))]; esya(g, 'Bardak', 830, 400, .45, t); g.el(640, 440, 100, 22, '#fff'); g.kutu(260, 490, 34, 130, 10, '#A5714F'); g.kutu(986, 490, 34, 130, 10, '#A5714F')
        if i == 2: hayvan(g, 'Ayı', 640, 330, 1.3, t, 'acik', el=1); esya(g, 'Küpler', 280, 420, .9, t); esya(g, 'Top', 1000, 440-90*abs(math.sin(t*3)), .8, t)
        if i in (3, 5): hayvan(g, 'Ayı', 640, 360, 1.15, t*.6, 'uyku'); g.kutu(380, 440, 520, 170, 60, M_ if i == 5 else '#8FB8F2'); [g.el(450+q*95, 520, 18, 18, '#fff', .5) for q in range(5)]; [g.yazi('z', 800+q*38, 260-q*44+6*math.sin(t*2+q), 42+q*16, '#ffffff' if i == 5 else '#7A8FC0') for q in range(3)]
        if i == 4:
            a = .5*math.sin(t*1.8); g.cizgi([(420, 560), (520, 130), (760, 130), (860, 560)], '#A5714F', 20); g.c.save(); g.c.translate(640, 130); g.c.rotate(a); g.cizgi([(-60, 0), (-60, 320)], '#8A7A9A', 6); g.cizgi([(60, 0), (60, 320)], '#8A7A9A', 6); hayvan(g, 'Ayı', 0, 235, .85, t, 'acik'); g.kutu(-84, 312, 168, 22, 8, K_); g.c.restore()
        etiket(g, GUN[i][0], W/2, 660, 70, GUN[i][1], zip_((v-.6)/.7)*cik)
    D, k = bolumlu('Minik Ayı’nın Günü', 6, per, ciz, lambda g, t: zemin(g, '#FFF1E0', '#EAF6FF')); return D, k, [BASLIK+i*per+.05 for i in range(6)]


vid('v59', 'Minik Ayı’nın Günü', og, 24, 'Sabahtan geceye bir günün sırası.', gunum, n4, 24)
ELY = [('Suyu aç', A_), ('Sabunu al', P_), ('Köpürt', M_), ('Parmak araları', Y_), ('Durula', A_), ('Kurula', T_)]


def elyika():
    per = 8.4

    def ciz(g, i, v, t, cik):
        g.kutu(300, 470, 680, 110, 50, '#ffffff'); g.kutu(560, 90, 30, 150, 12, '#B9C3D6'); g.kutu(560, 90, 130, 32, 14, '#B9C3D6'); g.kutu(664, 100, 30, 60, 10, '#B9C3D6')
        if i in (0, 4): [g.cizgi([(670+q*9, 164), (670+q*9+2*math.sin(t*20+q), 480)], '#8FD3F2', 7, .8) for q in range(3)]
        d = 26*math.sin(t*6) if i in (2, 3, 4) else 0
        for q in (-1, 1):
            olcek(g, 640+q*(72 if i else 150)+q*8+d*q*.6, 380+d*(.4 if q > 0 else -.4), .95, lambda: (g.kutu(-46, -10, 92, 110, 36, '#FFDCC2'), [g.kutu(-44+z*23, -74+(8 if z in (0, 3) else 0), 20, 84, 10, '#FFDCC2') for z in range(4)], g.kutu((-72 if q > 0 else 46), 6, 28, 62, 13, '#FFDCC2'), g.kutu(-52, 78, 104, 40, 14, '#8FD3C1')), -q*.28)
        if i == 1: g.kutu(590, 250+90*yum((v-1)/2), 110, 66, 24, P_); g.kutu(606, 262+90*yum((v-1)/2), 78, 14, 7, '#fff', .6)
        if i in (2, 3): r = R_(4); [g.el(640+r.uniform(-170, 170), 380+r.uniform(-90, 70)+8*math.sin(t*3+q), r.uniform(12, 34), None, '#ffffff', .85) for q in range(20)]
        if i in (2, 3, 4): [g.el(260+q*110, H-((t*70+q*97) % 760), 16, 16, None, .9, hat='#8FD3F2', kal=3) for q in range(8)]
        if i == 5: g.kutu(500+20*math.sin(t*5), 330, 280, 150, 24, '#FFE3EB'); [g.kutu(500+20*math.sin(t*5), 350+q*40, 280, 12, 4, P_, .6) for q in range(3)]
        hayvan(g, 'Tavşan', 130, 470, .85, t, 'acik'); etiket(g, f'{i+1}. {ELY[i][0]}', W/2, 654, 70, ELY[i][1], zip_((v-.5)/.7)*cik)
    D, k = bolumlu('Ellerimizi Yıkayalım', 6, per, ciz, lambda g, t: zemin(g, '#D9F3FF', '#F6FFFB')); return D, k, [BASLIK+i*per+.05 for i in range(6)]


vid('v60', 'Ellerimizi Yıkayalım', og, 24, 'Altı adımda el yıkama. Lavaboda birlikte yapın.', elyika, n6, 22)


def trafik():
    per = 9

    def ciz(g, i, v, t, cik):
        r = i % 3; g.kutu(-10, 470, W+20, 150, 2, '#8C879B'); [g.kutu(j*170+20, 540, 90, 10, 5, '#fff', .9) for j in range(8)]; [g.kutu(560+q*44, 474, 26, 142, 4, '#fff') for q in range(5)]
        g.kutu(1086, 330, 20, 170, 8, '#5B4A5E'); g.kutu(1036, 60, 120, 290, 40, '#5B4A5E')
        for q, rk in enumerate((K_, S_, Y_)): a = 1 if q == r else .22; g.el(1096, 112+q*92, 38, 38, rk, a); (yuz(g, 1096, 106+q*92, .44), agiz(g, 1096, 122+q*92, .46)) if q == r else None
        X = -260+((v*330) % 1800) if r == 0 else 270; tasit(g, 'Araba' if i < 3 else 'Otobüs', X, 500, 1., t if r == 0 else 0)
        yy = 640-330*yum((v-1.4)/5) if r == 2 else 640; hayvan(g, 'Ördek' if i < 3 else 'Kedi', 660, yy-(8*abs(math.sin(t*6)) if r == 2 else 0), .62, t, 'acik' if r == 2 else 'gul')
        etiket(g, ('Kırmızı: Dur, bekle', 'Sarı: Hazırlan', 'Yeşil: Şimdi geç')[r], W/2-60, 180, 78, (K_, '#E0A81C', Y_)[r], zip_((v-.4)/.7)*cik)
    D, k = bolumlu('Trafik Işıkları', 6, per, ciz, lambda g, t: cayir(g, t, gunes=False)); return D, k, [BASLIK+i*per+.05 for i in range(6)]


vid('v61', 'Trafik Işıkları', og, 30, 'Kırmızıda bekle, yeşilde geç. Yolda her zaman el ele.', trafik, nese1, 5)
SES = [('İnek', 'Möö!'), ('Kedi', 'Miyav!'), ('Köpek', 'Hav hav!'), ('Koyun', 'Mee!'), ('Ördek', 'Vak vak!'), ('Civciv', 'Cik cik!'), ('Aslan', 'Hırrr!'), ('Eşek', 'Aii aii!')]


def neder():
    per = 7

    def ciz(g, i, v, t, cik):
        a, s = SES[i]; ac = v > 2.8; hayvan(g, a, 430, 340, 1.45*max(.01, zip_(v/.8)*cik), t, 'acik' if ac and t % .6 < .35 else 'gul', el=1 if ac else 0)
        if ac: z = zip_((v-2.8)/.5)*cik; olcek(g, 900, 250, z, lambda: (g.cok([(-190, 60), (-250, 110), (-120, 84)], '#ffffff', 1, 10), g.el(0, 0, 250, 120, '#ffffff'), g.yazi(s, 0, 0, 92, '#D9527A'))); [g.yay(560+q*36, 330, 40+q*20, -.6, .6, '#D9527A', 8, .7*cik) for q in range(3) if (t*3) % 3 > q]
        etiket(g, f'{a} ne der?', W/2, 652, 72, MUR, zip_((v-.5)/.6)*cik)
    D, k = bolumlu('Hangi Hayvan Ne Der?', 8, per, ciz, cayir); return D, k, [BASLIK+i*per+2.8 for i in range(8)]


vid('v62', 'Hangi Hayvan Ne Der?', og, 18, 'Yazıyı siz okuyun, sesi birlikte çıkarın.', neder, M('ciftlik', 'gitar', oct_=0, eslik='kalimba'), 6.6)

# ---------------- eğlence


def kopuk():
    D = 60; r = R_(41); B = [(r.uniform(0, 56), r.uniform(80, 1200), r.uniform(30, 84), r.uniform(60, 120), r.uniform(0, 6)) for _ in range(46)]

    def kare(g, t):
        zemin(g, '#C9F0FF', '#FFF0F8'); hayvan(g, 'Kedi', 220, 520, 1.05, t, 'acik' if t % 2 < 1 else 'gul', el=.5+.5*math.sin(t*2)); hayvan(g, 'Penguen', 1060, 520, 1.05, t+1, 'acik', el=.5+.5*math.sin(t*2+1))
        for a, x, s, v, p in B:
            y = 790-(t-a)*v
            if a < t and y > 120+p*30: X = x+30*math.sin(t+p); g.el(X, y, s, s, '#ffffff', .22); g.el(X, y, s, s, None, .75, hat=('#8FD3F2', '#F7A8D8', '#B79BE8')[int(p) % 3], kal=4); g.el(X-s*.4, y-s*.4, s*.2, s*.13, '#fff', .9, -.7)
            elif a < t and y > 60+p*30: [g.el(x+30*math.sin(t+p)+s*1.2*math.cos(q), y+s*1.2*math.sin(q), 7, 7, '#8FD3F2', .8) for q in range(7)]
        giris(g, t, 'Köpük Baloncuklar')
    return D, kare, []


vid('v63', 'Köpük Baloncuklar', oy, 12, 'Şeffaf baloncuklar süzülüyor. Elinizle yakalamaya çalışın.', kopuk, nese3, 14)


def havaifisek():
    D = 60; r = R_(43); F = [(2.6+i*1.5, r.uniform(180, 1100), r.uniform(130, 330), r.randrange(5), r.randrange(3)) for i in range(36)]

    def kare(g, t):
        gece_g(g, t, '#23244F', '#6A4F92')
        for a, x, y, rk, tp in F:
            u = t-a
            if 0 < u < .8: g.el(x, H-(H-y)*yum(u/.8), 6, 14, '#FFE9A8')
            elif .8 <= u < 2.8:
                f = (u-.8)/2; R = 190*(1-(1-f)**3); al = 1-f**2; c_ = ('#FF8FA8', '#FFD66B', '#8FD3F2', '#8FD9B6', '#CDB3F5')[rk]
                for q in range(16): A = q*PI/8+tp*.2; X = x+R*math.cos(A); Y = y+R*math.sin(A)+60*f*f; g.yildiz(X, Y, 12, c_, t, al) if tp == 0 else g.kalp(X, Y, 11, c_, al) if tp == 1 else g.el(X, Y, 9, 9, c_, al); g.el(x+R*.55*math.cos(A), y+R*.55*math.sin(A)+60*f*f, 5, 5, '#fff', al*.8)
        [hayvan(g, n, 260+i*380, 580, .72, t+i, 'acik', el=.5+.5*math.sin(t*3+i)) for i, n in enumerate(('Tavşan', 'Ayı', 'Kedi'))]; giris(g, t, 'Işık Gösterisi')
    return D, kare, []


vid('v64', 'Işık Gösterisi', oy, 18, 'Gökyüzünde kalpler ve yıldızlar açıyor. Patlama sesi yok.', havaifisek, n7, 12)


def zipla():
    D = 60; ef = []; T = [(0, .92, 0), (1, 1.1, 2), (2, 1.3, 4), (3, 1.55, 7), (4, 1.8, 9)]
    for i, p, n in T:
        k = 3+i*1.2
        while k < D-2: ef.append((k, n)); k += p

    def kare(g, t):
        desen('#FFF5E8', '#EDF4FF', '#ffffff')(g, t); g.kutu(-10, 580, W+20, 150, 0, '#FFDDE7')
        for i, p, n in T:
            x = 160+i*240; r = RK[i]; u = t-3-i*1.2; f = (u/p) % 1 if u > 0 else 0; h = 4*f*(1-f)*(150+i*62) if u > 0 else 0; ez = 1-.24*max(0, 1-min(f, 1-f)/.09) if u > 0 else 1; b = max(0, 1-min(f, 1-f)/.12) if u > 0 else 0
            g.kutu(x-92, 580, 184, 40, 16, karis(r, '#ffffff', .55*(1-b))); g.el(x, 574, 60*(1-h/900), 10, '#6A4A6A', .15); g.c.save(); g.c.translate(x, 574-62*ez-h); g.c.scale(1/ez**.5, ez); g.el(0, 0, 62, 62, r); yuz(g, 0, -6, .66, 1. if ez < .9 else 0, ara=30); agiz(g, 0, 18, .7, 'acik' if h > 60 else 'gul'); g.c.restore()
        giris(g, t, 'Zıp Zıp Toplar')
    return D, kare, sorted(ef)


vid('v65', 'Zıp Zıp Toplar', oy, 12, 'Her top yere değince kendi notasını çalıyor.', zipla, O(443, 60, 'major', ('C F C G', 'F C G C'), 60, 4, ['ped']), 20)


def sicakhava():
    D = 62

    def kare(g, t):
        zemin(g, '#9EDBFF', '#FFF3E4'); [g.bulut((j*290-t*(16+j*4)) % (W+300)-150, 90+j*110 % 460, .7+.2*(j % 3), a=.9) for j in range(7)]; tepe(g, W, H, 620, '#B7E3A0', .4+t*.05); tepe(g, W, H, 660, '#9AD487', 2+t*.09)
        for i, (n, x, k) in enumerate((('Tavşan', 250, .82), ('Panda', 640, 1.05), ('Tilki', 1030, .82))):
            y = 330+40*math.sin(t*.7+i*2); r = (P_, S_, A_)[i]; g.c.save(); g.c.translate(x, y); g.c.scale(k, k); g.el(0, -130, 150, 160, r); [g.el(0, -130, w, 160, '#fff', .3) for w in (100, 40)]; g.cizgi([(-70, 8), (-52, 90)], '#8A7A9A', 6); g.cizgi([(70, 8), (52, 90)], '#8A7A9A', 6); hayvan(g, n, 0, 74, .52, t+i, 'acik', el=.5+.5*math.sin(t*2+i)); g.kutu(-66, 104, 132, 74, 16, '#C99A6B'); [g.kutu(-66, 118+q*22, 132, 7, 3, '#A5714F') for q in range(2)]; g.c.restore()
        giris(g, t, 'Balonla Gezinti')
    return D, kare, []


vid('v66', 'Balonla Gezinti', oy, 12, 'Üç arkadaş bulutların arasında süzülüyor.', sicakhava, s3, 9)


def uzaygez():
    D = 66

    def kare(g, t):
        uzay(g, t)
        for i, n in enumerate(GEZ): x = 1500+i*560-t*78; (esya(g, n, x, 250+130*math.sin(i*2.1), 1.05, t) if -260 < x < W+260 else None)
        g.c.save(); g.c.translate(300, 380+50*math.sin(t*1.1)); g.c.rotate(1.2+.1*math.sin(t*1.1)); tasit(g, 'Roket', 0, 0, 1.05, t); g.c.restore()
        for i in range(3): f = ((t+i*7) % 21)/2; (g.cizgi([(W-f*760, 60+i*70+f*220), (W-f*760+120, 60+i*70+f*220-36)], '#FFF3C4', 6, .8) if f < 2 else None)
        giris(g, t, 'Uzay Yolculuğu')
    return D, kare, []


vid('v67', 'Uzay Yolculuğu', oy, 18, 'Roketimiz gezegenlerin yanından geçiyor.', uzaygez, s4, 20)


def gokkusagi():
    L = [('Kırmızı', K_), ('Turuncu', T_), ('Sarı', '#E8B51E'), ('Yeşil', Y_), ('Mavi', A_), ('Mor', M_)]; per = 7; D = BASLIK+per*6+10

    def kare(g, t):
        zemin(g, '#BDE8FF', '#F6FCFF'); u = t-BASLIK; i = int(u//per) if u >= 0 else -1
        for j, (n, r) in enumerate(L): f = yum((u-j*per-.8)/3); (g.yay(W/2, 560, 440-j*52, PI, PI+PI*f, r if n != 'Sarı' else S_, 50) if f > 0 else None)
        [g.bulut(W/2+q*330, 560, 1.5) for q in (-1, 1)]; hayvan(g, 'Fil', W/2, 520, .72, t, 'acik', el=1 if i > 5 else 0)
        if 0 <= i < 6: v = u-i*per; f = yum((v-.8)/3); a = PI+PI*f; g.el(W/2+(440-i*52)*math.cos(a), 560+(440-i*52)*math.sin(a), 38, 38, '#fff', .9 if v < 4.4 else 0); etiket(g, L[i][0], W/2, 660, 70, L[i][1], zip_((v-.5)/.6)*(1-yum((v-per+.35)/.3)))
        if i >= 6: etiket(g, 'Gökkuşağı!', W/2, 660, 78, '#D9527A', zip_((u-6*per)/.7)); konfeti(g, u-6*per, 4, W/2, 260, 1.6, 40)
        giris(g, t, 'Gökkuşağı Yapalım')
    return D, kare, [(BASLIK+j*per+.8, j) for j in range(6)]


vid('v68', 'Gökkuşağı Yapalım', oy, 18, 'Altı renk sırayla gökyüzüne çiziliyor.', gokkusagi, n5, 50)


def orkestra():
    P = [('Ayı', 'Davul'), ('Kedi', 'Gitar'), ('Tavşan', 'Ksilofon'), ('Panda', 'Piyano')]; D = 64

    def kare(g, t):
        sabit(g, 'sahne', lambda q: (dogrusal(q.c, W, H, '#8A4F7E', '#F2A7B8'), q.el(W/2, 660, 800, 120, '#C99A6B'))); [g.kutu(q*68-10, -10, 72, 90+12*math.sin(t+q), 34, K_ if q % 2 else '#D94A5C') for q in range(20)]
        for i, (h, c_) in enumerate(P):
            v = yum((t-2.6-i*5)/1.2)
            if v <= 0: continue
            x = 170+i*313; z = 12*abs(math.sin(t*4.2+i)); hayvan(g, h, x, 330-z+(1-v)*500, .98, t+i, 'acik' if t % 1 < .5 else 'gul', el=.5+.5*math.sin(t*8+i)); esya(g, c_, x, 520+(1-v)*500, .72, t+i); f = (t*.5+i*.3) % 1; g.yazi('♪', x+70+20*math.sin(t+i), 210-f*110, 54, '#FFF3C4', a=1-f, font='DejaVu Sans')
        giris(g, t, 'Hayvan Orkestrası')
    return D, kare, [2.7, 7.7, 12.7, 17.7]


vid('v69', 'Hayvan Orkestrası', oy, 12, 'Müzisyenler sahneye tek tek geliyor. Siz de tempo tutun.', orkestra, M('nese', ('gitar', 'kalimba'), 0, 104, oct_=0, eslik='gitar'), 30)


def yagmurluk():
    D = 60

    def kare(g, t):
        cayir(g, t, '#C2E6F5', '#F6FCFF'); g.el(640, 610, 420, 60, '#7CC4EE'); 
        for i in range(5): f = (t*.6+i*.2) % 1; g.el(420+i*110, 610, 80*f, 14*f, None, 1-f, hat='#fff', kal=4)
        for i, n in enumerate(('Civciv', 'Ördek', 'Civciv')):
            a = t*3.2+i*.8; z = 120*abs(math.sin(a)); x = 440+i*200; hayvan(g, n, x, 510-z-(40 if n == 'Ördek' else 0), .6 if n == 'Civciv' else .95, t+i, 'acik', el=1)
            if abs(math.sin(a)) < .35: [g.el(x+q*36, 580-60*(.35-abs(math.sin(a)))/.35*(1-abs(q)/4)-10, 9, 13, '#6FB6F2') for q in (-2, -1, 1, 2)]
        giris(g, t, 'Su Birikintisi')
    return D, kare, []


vid('v70', 'Su Birikintisi', oy, 12, 'Ördekler suda zıplıyor: şıp şap!', yagmurluk, nese2, 10)
YZ = 'Küçük balık|Kocaman balina|Renkli yengeç|Yavaş kaplumbağa|Zıplayan yunus'.split('|')


def denizyarisi():
    D = 60

    def kare(g, t):
        su(g, t)
        for i, (n, k) in enumerate((('Balık', .62), ('Kaplumbağa', .7), ('Yunus', .82), ('Ahtapot', .6))): x = 170+(t/D)*860+70*math.sin(t*.5+i*1.7); g.kutu(0, 176+i*130, W, 4, 2, '#fff', .25); deniz(g, n, x, 120+i*130+10*math.sin(t*2+i), k, t+i)
        x = 1220-(t-46)*0; g.kutu(x-6, 60, 12, 520, 5, '#fff', .8); [g.kutu(x+(q % 2)*20-20, 60+q*20, 20, 20, 0, '#2B2233' if q % 2 else '#fff') for q in range(26)]
        if t > D-7: etiket(g, 'Hepsi kazandı!', W/2, 640, 80, '#D9527A', zip_((t-D+7)/.7)); konfeti(g, t-D+7, 3, W/2, 300, 1.8, 40)
        giris(g, t, 'Deniz Yarışı')
    return D, kare, [53]


vid('v71', 'Deniz Yarışı', oy, 18, 'Dört arkadaş bitişe doğru yüzüyor. Sizce kim önde?', denizyarisi, n6, 26)

# ---------------- uyku öncesi


def atesbocegi():
    D = 76; r = R_(51); B = [(r.uniform(80, 1200), r.uniform(150, 560), r.uniform(.15, .5), r.uniform(0, 6)) for _ in range(26)]

    def kare(g, t):
        gece_g(g, t, '#1F2A4F', '#3F6A72'); [g.kutu(60+i*250, 260+i % 2*50, 34, 380, 12, '#2B3A4F') or g.el(77+i*250, 260+i % 2*50, 120, 110, '#2F4A55') for i in range(5)]
        for x, y, s, p in B: a = .5+.5*math.sin(t*1.3+p); X = x+70*math.sin(t*s+p); Y = y+46*math.sin(t*s*1.4+p); g.el(X, Y, 34, 34, '#FFF08A', .16*a); g.el(X, Y, 16, 16, '#FFF08A', .3*a); g.el(X, Y, 6, 6, '#FFFBD6', .4+.6*a)
        hayvan(g, 'Kirpi', 640, 560, .8, t*.6, 'uyku' if t > 30 else 'gul'); g.kutu(0, 0, W, H, 0, '#141A33', .65*yum((t-D+9)/9)); giris(g, t, 'Ateşböcekleri')
    return D, kare, []


vid('v72', 'Ateşböcekleri', uy, 12, 'Karanlık ormanda yavaşça yanıp sönen ışıklar.', atesbocegi, s4, 12)


def uyuyangemi():
    D = 76

    def kare(g, t):
        gece_g(g, t, '#27306B', '#7A6AB8'); ay(g, 1040, 160, 96); [tepe(g, W, H, 470+j*50, ('#4F6FB8', '#43609F', '#375088')[j], t*(.4+j*.12)+j*2, .008, 16) for j in range(1)]
        g.c.save(); g.c.translate(560+40*math.sin(t*.16), 430+12*math.sin(t*.8)); g.c.rotate(.05*math.sin(t*.8)); tasit(g, 'Gemi', 0, 0, 1.3, 0); hayvan(g, 'Koala', -20, -190, .55, t*.5, 'uyku'); g.c.restore(); [g.yazi('z', 660+q*36, 170-q*36+6*math.sin(t+q), 40+q*14, '#fff', a=.7) for q in range(3)]
        [tepe(g, W, H, 470+j*50, ('', '#43609F', '#375088')[j], t*(.4+j*.12)+j*2, .008, 16) for j in (1, 2)]; g.kutu(0, 0, W, H, 0, '#141A33', .65*yum((t-D+9)/9)); giris(g, t, 'Uyuyan Gemi')
    return D, kare, []


vid('v73', 'Uyuyan Gemi', uy, 12, 'Dalgalarla sallanan geminin yolcusu uykuya dalıyor.', uyuyangemi, M('kayik', ('cam', 'koro'), 0, 52), 12)


def iyigeceler():
    L = [('Kapı', 'kapı'), ('Lamba', 'lamba'), ('Oyuncak Ayı', 'ayıcık'), ('Saat', 'saat'), ('Çorap', 'çoraplar'), ('Yatak', 'yatak')]; L[0] = ('Top', 'top'); per = 11; D = BASLIK+per*6+3

    def kare(g, t):
        zemin(g, '#4A4788', '#8A76B8'); g.kutu(960, 80, 230, 260, 24, '#2E3068'); r = R_(9); [g.yildiz(r.uniform(980, 1170), r.uniform(100, 320), r.uniform(4, 9), '#FFF3C4', a=.5+.4*math.sin(t+q)) for q in range(12)]; g.kutu(960, 200, 230, 10, 0, '#C9B3F2'); g.kutu(1070, 80, 10, 260, 0, '#C9B3F2'); g.kutu(-10, 580, W+20, 160, 0, '#5B4A8F')
        u = t-BASLIK
        if 0 <= u < per*6: i = int(u//per); v = u-i*per; a = yum(v/1.2)*(1-yum((v-per+1.2)/1.2)); g.c.push_group(); g.el(560, 340, 260, 250, '#FFF3C4', .12); esya(g, L[i][0], 560, 340, 1.35, t*.4); g.yazi('İyi geceler '+L[i][1], 560, 650, 66, '#FFF3E0'); g.c.pop_group_to_source(); g.c.paint_with_alpha(a)
        g.kutu(0, 0, W, H, 0, '#141A33', .5*yum((t-D+6)/6)); giris(g, t, 'İyi Geceler Odam')
    return D, kare, []


vid('v74', 'İyi Geceler Odam', uy, 18, 'Odadaki eşyalara tek tek iyi geceler diyelim.', iyigeceler, s3, 8)

# ---------------------------------------------------------------- MASALLAR (yazıyı anne ya da baba okur)
ms = 'masal'


def hikaye(ad, S, per=15.):
    D = BASLIK+per*len(S)+4

    def kare(g, t):
        u = max(0, t-BASLIK); i = min(len(S)-1, int(u//per)); v = u-i*per; a, b, fn = S[i]; fn(g, t, v)
        if t >= BASLIK: z = yum((v-.5)/.6); g.kutu(50, 566, W-100, 136, 40, '#ffffff', .94*z); g.yazi(a, W/2, 610 if b else 634, 43, MUR, a=z); b and g.yazi(b, W/2, 662, 43, MUR, a=yum((v-1.4)/.6))
        [g.el(W/2+(j-(len(S)-1)/2)*20, 24, 5, 5, '#fff' if j != i else '#FF7F9E', .9) for j in range(len(S))]
        if v < .4 and i: g.kutu(0, 0, W, H, 0, '#FFF6F8', 1-v/.4)
        if i == len(S)-1 and t > D-4: etiket(g, 'Son', W/2, 300, 120, '#D9527A', zip_((t-D+4)/.7))
        giris(g, t, ad)
    return D, kare, []


def oda(g, t, gece=False):
    zemin(g, *(('#4A4788', '#8A76B8') if gece else ('#FFEBD6', '#FFF6EE'))); g.kutu(-10, 500, W+20, 230, 0, '#5B4A8F' if gece else '#E8C9A0'); g.kutu(900, 90, 240, 240, 22, '#2E3068' if gece else '#BDE8FF')
    (ay(g, 1020, 200, 60) if gece else g.el(1080, 150, 34, 34, '#FFE08A')); g.kutu(900, 204, 240, 10, 0, '#fff'); g.kutu(1015, 90, 10, 240, 0, '#fff')


hv = hayvan
tv = lambda g, x, y, k, t, ag='gul', el=0.: hv(g, 'Tavşan', x, y, k, t, ag, el=el)


def kirmizibalon():
    bl = lambda g, x, y, t, k=1.1: balon(g, x, y, k, '#F0505A', t)
    S = [
     ('Bir sabah minik tavşan Pamuk', 'bahçede kırmızı bir balon buldu.', lambda g, t, v: (cayir(g, t), tv(g, 420, 380, 1.2, t, 'acik'), bl(g, 720, 260+10*math.sin(t*2), t))),
     ('“Merhaba balon!” dedi Pamuk.', 'Balon da başını salladı.', lambda g, t, v: (cayir(g, t), tv(g, 470, 380, 1.25, t, 'acik' if t % 1 < .5 else 'gul', 1), bl(g, 740+30*math.sin(t*2.4), 260, t, 1.3))),
     ('Derken bir rüzgâr esti: Fuuu!', 'Balon gökyüzüne doğru uçtu.', lambda g, t, v: (cayir(g, t), [g.egri([(X := 100+i*300+(t*160 % 300), 160+i*70), (X+60, 140+i*70), (X+110, 180+i*70), (X+170, 160+i*70)], '#fff', 8, .8) for i in range(4)], tv(g, 380, 400, 1.15, t, 'saskin', 1), bl(g, 640+v*34, 300-v*24, t))),
     ('Pamuk çok üzüldü.', 'Sincap geldi: “Birlikte arayalım!”', lambda g, t, v: (cayir(g, t), tv(g, 440, 390, 1.15, t, 'uzgun'), hv(g, 'Sincap', 1300-yum(v/3)*480, 400, 1.05, t, 'acik'))),
     ('Önce ormana baktılar.', 'Ağaçların arasında balon yoktu.', lambda g, t, v: (orman(g, t), [g.kutu(150+i*270, 250, 54, 340, 18, '#9A6A48') or g.el(177+i*270, 200, 130, 120, '#6DB57A') for i in range(4)], tv(g, 350, 440, .9, t), hv(g, 'Sincap', 900, 450, .85, t))),
     ('Baykuş dalında oturuyordu.', '“Balonu göl kenarında gördüm,” dedi.', lambda g, t, v: (orman(g, t), g.egri([(500, 420), (800, 380), (1000, 390), (1300, 340)], '#9A6A48', 32), hv(g, 'Baykuş', 860, 280, 1.15, t, el=.4+.4*math.sin(t*3)), tv(g, 260, 440, .85, t, 'saskin'), hv(g, 'Sincap', 470, 460, .75, t))),
     ('Göle koştular, koştular…', 'Ayakları pıtı pıtı ses çıkardı.', lambda g, t, v: (cayir(g, t), [cicek(g, (j*190-t*190) % (W+190)-95, 560, 1, RK[j % 5], t+j) for j in range(8)], tv(g, 520, 400-50*abs(math.sin(t*6)), 1., t, 'acik'), hv(g, 'Sincap', 780, 410-46*abs(math.sin(t*6+1)), .9, t, 'acik'))),
     ('Balon suyun ortasındaydı!', 'Ama oraya nasıl gideceklerdi?', lambda g, t, v: (cayir(g, t), g.el(780, 520, 480, 110, '#7CC4EE'), bl(g, 860, 330+8*math.sin(t*2), t), tv(g, 170, 400, .95, t, 'saskin'), hv(g, 'Sincap', 340, 440, .75, t, 'saskin'))),
     ('Ördek yüzerek geldi:', '“Ben yardım ederim. Vak!”', lambda g, t, v: (cayir(g, t), g.el(740, 520, 520, 110, '#7CC4EE'), bl(g, 1080, 330, t), hv(g, 'Ördek', 640, 420+6*math.sin(t*2), 1.1, t, 'acik'), tv(g, 170, 400, .9, t))),
     ('Ördek ipi gagasıyla tuttu', 've balonu kıyıya getirdi.', lambda g, t, v: (cayir(g, t), g.el(740, 520, 520, 110, '#7CC4EE'), hv(g, 'Ördek', 900-yum(v/8)*340, 430+6*math.sin(t*2), 1.05, t), bl(g, 1000-yum(v/8)*340, 220, t), tv(g, 170, 400, .95, t, 'acik', 1))),
     ('“Teşekkür ederim!” dedi Pamuk.', 'Hepsi birbirine sarıldı.', lambda g, t, v: (cayir(g, t), hv(g, 'Ördek', 860, 400, 1., t, 'acik'), tv(g, 640, 380, 1.1, t, 'acik', 1), hv(g, 'Sincap', 420, 400, 1., t, 'acik'), bl(g, 1040, 230, t), [g.kalp(300+i*180, 150+20*math.sin(t*2+i), 22, '#FF8FA8') for i in range(5)])),
     ('O gün balonla hep birlikte oynadılar.', 'Paylaşınca oyun daha da güzeldi.', lambda g, t, v: (cayir(g, t), [hv(g, n, 260+i*380, 420-60*abs(math.sin(t*3+i)), 1., t+i, 'acik', el=1) for i, n in enumerate(('Sincap', 'Tavşan', 'Ördek'))], bl(g, 640+380*math.sin(t*1.5), 170, t))),
     ('Akşam oldu, yıldızlar çıktı.', 'Balon Pamuk’un yatağında uyudu.', lambda g, t, v: (oda(g, t, True), tv(g, 440, 360, 1.05, t*.5, 'uyku'), g.kutu(230, 430, 440, 130, 50, '#8FB8F2'), bl(g, 730, 250, t*.5), [g.yazi('z', 560+q*34, 220-q*36, 40+q*12, '#fff', a=.7) for q in range(3)])),
     ('İyi geceler Pamuk,', 'iyi geceler kırmızı balon.', lambda g, t, v: (gece_g(g, t), ay(g, 640, 250, 130))),
    ]
    return hikaye('Pamuk ve Kırmızı Balon', S)


vid('m-01', 'Pamuk ve Kırmızı Balon', ms, 30, 'Kaybolan balonun peşinde bir dostluk masalı. Yazıları siz okuyun.', kirmizibalon, n7, 6)


def trendeniz():
    def yol(g, t, hiz=190, arka=None):
        (arka or cayir)(g, t); g.kutu(-10, 520, W+20, 14, 2, '#8A7A9A'); [g.kutu((j*70-t*hiz) % (W+70)-70, 530, 40, 16, 4, '#B08A6A') for j in range(20)]
    tr = lambda g, x, t, k=1.1: tasit(g, 'Tren', x, 432, k, t)

    def yolcu(g, x, t, L):
        for i, n in enumerate(L): X = x-260-i*190; hv(g, n, X, 368, .52, t+i, 'acik'); g.kutu(X-82, 418, 164, 74, 18, RK[i % 5]); g.kutu(X+78, 470, 34, 8, 3, '#5B4A7A'); [g.el(X+q, 498, 20, 20, '#4A4354') or g.el(X+q, 498, 10, 10, '#E9E4EE') for q in (-46, 46)]
    ku = lambda g, t: (su_kiyi(g, t))

    def su_kiyi(g, t):
        zemin(g, '#9EDBFF', '#FFF6DE'); g.kutu(-10, 330, W+20, 240, 0, '#5FAEE0'); [tepe(g, W, H, 360+j*40, ('#6FB9E8', '#5FAEE0')[j], t*(.8+j*.3), .01, 9) for j in range(2)]; tepe(g, W, H, 470, '#F6E2B0', .8); gunes(g, 1080, 130, 62, t)
    S = [
     ('Çufçuf küçük, mavi kırmızı bir trendi.', 'En büyük hayali denizi görmekti.', lambda g, t, v: (yol(g, t, 0), tr(g, 640, 0, 1.4), g.bulut(980, 180, 1.2), deniz(g, 'Balık', 980, 176, .35, t))),
     ('Bir sabah düdüğünü çaldı:', '“Düüüt! Denize gidiyorum!”', lambda g, t, v: (yol(g, t, 60), tr(g, 640, t, 1.35), [g.yay(860+q*34, 300, 40+q*20, -.6, .6, '#fff', 9, .9) for q in range(3) if (t*3) % 3 > q])),
     ('İlk durakta Kedi bekliyordu.', '“Ben de gelebilir miyim?”', lambda g, t, v: (yol(g, t, 0), tr(g, 460, 0), g.kutu(860, 440, 380, 90, 14, '#C99A6B'), hv(g, 'Kedi', 1040, 330, .95, t, 'acik', el=.5+.5*math.sin(t*3)))),
     ('“Elbette! Yer çok,” dedi Çufçuf.', 'Çuf çuf, yola devam ettiler.', lambda g, t, v: (yol(g, t), tr(g, 800, t), yolcu(g, 800, t, ['Kedi']))),
     ('İkinci durakta Ayı vardı.', 'Elinde kocaman bir sepet elma.', lambda g, t, v: (yol(g, t, 0), tr(g, 460, 0), g.kutu(860, 440, 380, 90, 14, '#C99A6B'), hv(g, 'Ayı', 980, 320, 1., t, 'acik'), g.kutu(1090, 390, 120, 60, 18, '#A5714F'), [yiyecek(g, 'Elma', 1115+q*34, 380, .26, t) for q in range(3)])),
     ('Üçü birlikte tünele girdiler.', 'Ay, ne kadar karanlık!', lambda g, t, v: (zemin(g, '#2B2744', '#3F3A63'), g.kutu(-10, 520, W+20, 14, 2, '#8A7A9A'), g.cok([(860, 430), (1300, 260), (1300, 560)], '#FFF3B8', .5), tr(g, 760, t), yolcu(g, 760, t, ['Kedi', 'Ayı']))),
     ('“Korkmayın,” dedi Çufçuf,', '“Işığım yanıyor, birlikteyiz.”', lambda g, t, v: (zemin(g, '#2B2744', '#3F3A63'), g.el(640, 340, 420, 260, '#FFF3B8', .14), tr(g, 800, t, 1.15), yolcu(g, 800, t, ['Kedi', 'Ayı']), [g.kalp(300+q*200, 170+14*math.sin(t*2+q), 18, '#FF8FA8') for q in range(4)])),
     ('Tünelin ucunda gün ışığı göründü!', 'Herkes sevinçle bağırdı.', lambda g, t, v: (yol(g, t), tr(g, 820, t), yolcu(g, 820, t, ['Kedi', 'Ayı']), konfeti(g, v-.5, 3, 640, 220, 1.8, 34))),
     ('Sonra yokuş geldi. Çufçuf yoruldu.', '“Biraz yardıma ihtiyacım var,” dedi.', lambda g, t, v: (cayir(g, t), g.cok([(-20, 560), (1300, 330), (1300, 760), (-20, 760)], '#8FD07C'), g.c.save(), g.c.translate(420+v*26, 400-v*4.6), g.c.rotate(-.172), tasit(g, 'Tren', 0, 0, 1.05, t*.5), g.c.restore())),
     ('Kedi ve Ayı inip arkadan itti.', 'Bir, iki, üç… Hop!', lambda g, t, v: (cayir(g, t), g.cok([(-20, 560), (1300, 330), (1300, 760), (-20, 760)], '#8FD07C'), g.c.save(), g.c.translate(600+v*26, 370-v*4.6), g.c.rotate(-.172), tasit(g, 'Tren', 0, 0, 1.05, t), hv(g, 'Kedi', -250, -14, .6, t, 'acik', el=1), hv(g, 'Ayı', -370, -20, .66, t, 'acik', el=1), g.c.restore())),
     ('Tepeye varınca nefesleri kesildi.', 'İşte, masmavi deniz oradaydı!', lambda g, t, v: (ku(g, t), tr(g, 430, 0, 1.0), hv(g, 'Kedi', 760, 380, .8, t, 'acik', el=1), hv(g, 'Ayı', 950, 370, .85, t, 'acik', el=1))),
     ('Kumdan kaleler yaptılar,', 'dalgalarla kovalamaca oynadılar.', lambda g, t, v: (ku(g, t), esya(g, 'Kova', 260, 430, .7, t), [g.cok([(560+q*70, 500), (620+q*70, 500), (590+q*70, 390)], '#E8C27A', 1, 14) for q in range(3)], hv(g, 'Kedi', 840, 400, .85, t, 'acik'), hv(g, 'Ayı', 1050, 400, .9, t, 'acik'))),
     ('Güneş batarken Çufçuf gülümsedi:', '“Hayaller birlikte daha kolay.”', lambda g, t, v: (zemin(g, '#FFB38A', '#FFE9C9'), g.el(640, 360, 120, 120, '#FF8F6B'), g.kutu(-10, 360, W+20, 200, 0, '#6A7FC0'), g.kutu(520, 380, 240, 10, 5, '#FFD9A8', .7), tepe(g, W, H, 480, '#D9B98A', .8), tr(g, 330, 0, 1.), hv(g, 'Kedi', 740, 410, .75, t), hv(g, 'Ayı', 920, 400, .8, t))),
     ('Gece olunca yıldızların altında uyudular.', 'İyi geceler Çufçuf.', lambda g, t, v: (gece_g(g, t), ay(g, 1040, 160, 90), tr(g, 640, 0, 1.2), [g.yazi('z', 830+q*36, 260-q*38, 44+q*12, '#fff', a=.7) for q in range(3)])),
    ]
    return hikaye('Çufçuf Denize Gidiyor', S)


vid('m-02', 'Çufçuf Denize Gidiyor', ms, 30, 'Küçük bir trenin büyük hayali. Yazıları siz okuyun.', trendeniz, n4, 51)


def aykirpi():
    kp = lambda g, x, y, k, t, ag='gul', el=0.: hv(g, 'Kirpi', x, y, k, t, ag, el=el)
    S = [
     ('Kirpi Fındık her gece Ay’a bakardı.', '“Acaba orada kim yaşıyor?” derdi.', lambda g, t, v: (gece_g(g, t), ay(g, 900, 200, 120), kp(g, 380, 430, 1.1, t))),
     ('Bir gün kocaman bir karton kutu buldu.', '“İşte benim roketim!”', lambda g, t, v: (cayir(g, t), g.kutu(620, 300, 300, 230, 16, '#D9B07A'), g.kutu(750, 300, 40, 230, 2, '#C2955C'), kp(g, 380, 420, 1.1, t, 'acik', 1))),
     ('Kutuyu boyadı, kanat taktı.', 'Biraz kırmızı, biraz beyaz.', lambda g, t, v: (cayir(g, t), tasit(g, 'Roket', 800, 360, 1.3, 0), kp(g, 400, 420, 1.05, t, 'acik'), [g.el(560+q*50, 520, 22, 16, RK[q]) for q in range(4)])),
     ('Annesi ona sıcak bir çorba verdi.', '“Yolculuktan önce karnını doyur.”', lambda g, t, v: (oda(g, t), kp(g, 380, 340, .95, t, 'acik' if t % .8 < .4 else 'gul'), kp(g, 760, 310, 1.2, t), g.kutu(200, 440, 740, 60, 20, '#A5714F'), g.el(470, 432, 62, 22, '#fff'), g.el(470, 426, 46, 12, '#FFB26B'), [g.egri([(450+q*20, 400), (440+q*20, 380), (462+q*20, 366), (450+q*20, 346)], '#fff', 5, .8) for q in range(3)])),
     ('Üç, iki, bir… Kalkış!', 'Fındık gökyüzüne yükseldi.', lambda g, t, v: (zemin(g, '#8FD0F5', '#EAF8FF'), [g.bulut(200+j*300, 200+(v*90+j*160) % 700-100, .9) for j in range(4)], g.c.save(), g.c.translate(640, 460-v*18), g.c.rotate(-.25), tasit(g, 'Roket', 0, 0, 1.4, t), g.c.restore())),
     ('Yolda bir yıldızla tanıştı.', '“Ay’a mı gidiyorsun? Şu taraftan!”', lambda g, t, v: (uzay(g, t), tasit(g, 'Roket', 380, 340, 1.1, t), g.yildiz(880, 290, 130, '#FFD66B', .1*math.sin(t*2)), yuz(g, 880, 286, 1.1), agiz(g, 880, 320, 1.1, 'acik' if t % 1 < .5 else 'gul'))),
     ('Bir kuyruklu yıldız hızla geçti: Vınnn!', 'Fındık el salladı.', lambda g, t, v: (uzay(g, t), tasit(g, 'Roket', 340, 400, 1.1, t), [g.el(1300-v*130+q*36, 160+v*12-q*7, 40-q*4, 40-q*4, '#BFE9FF', .8-q*.08) for q in range(9)])),
     ('Sonunda Ay’a yumuşacık indi.', 'Yerler pamuk gibiydi.', lambda g, t, v: (uzay(g, t), tepe(g, W, H, 430, '#FFE9A8', .5, .004, 26), [g.el(x, y, r_, r_*.35, '#EBCF85') for x, y, r_ in ((250, 500, 60), (1010, 520, 80), (640, 540, 40))], tasit(g, 'Roket', 840, 310+min(0, (v-3)*30), 1.2, 0), kp(g, 420, 390, .95, t, 'acik'))),
     ('Orada minik bir Ay tavşanı vardı.', 'Tek başına biraz sıkılıyordu.', lambda g, t, v: (uzay(g, t), tepe(g, W, H, 430, '#FFE9A8', .5, .004, 26), tv(g, 860, 370, .95, t, 'uzgun'), kp(g, 400, 390, .95, t, 'saskin'))),
     ('“Benimle oynar mısın?” dedi Fındık.', 'Ay tavşanının kulakları dikildi.', lambda g, t, v: (uzay(g, t), tepe(g, W, H, 430, '#FFE9A8', .5, .004, 26), tv(g, 820, 370, 1., t, 'acik', 1), kp(g, 460, 390, .95, t, 'acik', 1))),
     ('Ay’da çok yükseğe zıpladılar.', 'Hop… ve yavaşça aşağı.', lambda g, t, v: (uzay(g, t), tepe(g, W, H, 440, '#FFE9A8', .5, .004, 26), tv(g, 820, 390-200*math.sin(t*1.2)**2, .9, t, 'acik', 1), kp(g, 440, 400-200*math.sin(t*1.2+1)**2, .85, t, 'acik', 1), esya(g, 'Dünya', 1120, 130, .7, t))),
     ('Eve dönme vakti gelince', 'Ay tavşanı ona ışıklı bir taş verdi.', lambda g, t, v: (uzay(g, t), tepe(g, W, H, 430, '#FFE9A8', .5, .004, 26), tv(g, 800, 370, 1., t), kp(g, 440, 390, .95, t, 'acik'), g.el(620, 400, 60+8*math.sin(t*3), None, '#FFF08A', .3), g.el(620, 400, 26, 22, '#FFF3B8'))),
     ('Fındık yatağına yattı.', 'Taş, odasını usulca aydınlattı.', lambda g, t, v: (oda(g, t, True), kp(g, 440, 370, 1., t*.5, 'uyku'), g.kutu(240, 430, 420, 130, 50, M_), g.el(780, 440, 110+8*math.sin(t*2), None, '#FFF08A', .22), g.el(780, 450, 30, 26, '#FFF3B8'))),
     ('O gece Ay ona göz kırptı.', 'İyi geceler Fındık.', lambda g, t, v: (gece_g(g, t), ay(g, 640, 260, 150))),
    ]
    return hikaye('Ay’a Giden Kirpi', S)


vid('m-03', 'Ay’a Giden Kirpi', ms, 30, 'Karton kutudan roketle Ay’a yolculuk. Yazıları siz okuyun.', aykirpi, s3, 6)


def kayipcorap():
    fl = lambda g, x, y, k, t, ag='gul', el=0.: hv(g, 'Fil', x, y, k, t, ag, el=el)
    cr = lambda g, x, y, k, t: olcek(g, x, y, k, lambda: (g.kutu(-38, -110, 76, 160, 26, S_), g.kutu(-38, 14, 128, 74, 36, S_), g.kutu(-42, -114, 84, 32, 12, '#fff'), [g.kutu(-38, -60+i*34, 76, 13, 4, '#fff', .65) for i in range(3)]))
    kar = lambda g, t: (cayir(g, t, '#C9DDF2', '#F4F9FF', '#FFFFFF', '#EAF2FB', False), [g.el((j*61+30*math.sin(t+j)) % W, (j*97+t*70) % H, 6, 6, '#fff') for j in range(46)])
    S = [
     ('Dışarıda lapa lapa kar yağıyordu.', 'Fil Tombi çıkmak için sabırsızdı.', lambda g, t, v: (oda(g, t), fl(g, 460, 340, 1.2, t, 'acik'), [g.el(920+(j*37) % 200, 100+(j*53+t*50) % 220, 5, 5, '#fff') for j in range(16)])),
     ('Şapkasını taktı, atkısını sardı.', 'Ama sarı çorabının teki yoktu!', lambda g, t, v: (oda(g, t), fl(g, 640, 340, 1.2, t, 'saskin'), esya(g, 'Şapka', 300, 260, .7, t), esya(g, 'Atkı', 1000, 420, .7, t), cr(g, 330, 430, .6, t))),
     ('Yatağın altına baktı.', 'Orada yalnızca bir top vardı.', lambda g, t, v: (oda(g, t), esya(g, 'Yatak', 760, 340, 1.4, t), esya(g, 'Top', 860, 500, .42, t), fl(g, 300, 380, 1., t))),
     ('Oyuncak sepetine baktı.', 'Davul, küpler… ama çorap yok.', lambda g, t, v: (oda(g, t), esya(g, 'Davul', 640, 340, .75, t), esya(g, 'Küpler', 850, 350, .7, t), g.kutu(520, 400, 460, 130, 30, '#C99A6B'), fl(g, 280, 370, 1.05, t, 'uzgun'))),
     ('Annesi sordu: “En son nerede giydin?”', 'Tombi düşündü, düşündü…', lambda g, t, v: (oda(g, t), fl(g, 780, 310, 1.35, t), fl(g, 390, 380, .9, t), g.el(470, 200, 60, 44, '#fff'), g.yazi('?', 470, 200, 60, '#D9527A'), g.el(430, 262, 12, 10, '#fff'))),
     ('“Bahçede! Dün bahçedeydim!”', 'Hemen dışarı koştu.', lambda g, t, v: (kar(g, t), fl(g, 300+v*40, 390-26*abs(math.sin(t*5)), 1.05, t, 'acik', 1))),
     ('Karda minik ayak izleri vardı.', 'Pıt, pıt, pıt… Kimin izleri bunlar?', lambda g, t, v: (kar(g, t), [g.el(420+q*90, 520-(q % 2)*24, 14, 9, '#A9C4E0', yum((v-q*.7)/.4)) for q in range(9)], fl(g, 230, 380, 1., t, 'saskin'))),
     ('İzler çalının yanında bitti.', 'İçeriden “cik cik” diye bir ses geldi.', lambda g, t, v: (kar(g, t), [g.el(780+dx, 430+dy, 80, 70, '#7CC486') for dx, dy in ((-80, 20), (80, 20), (0, -30), (0, 30))], fl(g, 340, 380, 1., t), g.yazi('cik cik', 800, 270+8*math.sin(t*4), 62, '#D9527A'))),
     ('Bir de ne görsün!', 'Minik civciv çorabın içinde ısınıyordu.', lambda g, t, v: (kar(g, t), cr(g, 690, 420, 1.1, t), hv(g, 'Civciv', 690, 250, .62, t, 'acik'), fl(g, 300, 380, .95, t, 'saskin'))),
     ('“Çok üşüdüm,” dedi civciv.', '“Çorabın çok sıcaktı.”', lambda g, t, v: (kar(g, t), cr(g, 700, 420, 1.1, t), hv(g, 'Civciv', 700, 250, .62, t, 'uzgun'), fl(g, 330, 380, .95, t))),
     ('Tombi gülümsedi:', '“Sende kalsın. Gel, bizde ısınalım.”', lambda g, t, v: (kar(g, t), fl(g, 440, 370, 1.1, t, 'acik'), hv(g, 'Civciv', 760, 430, .62, t, 'acik'), [g.kalp(560+q*70, 210+12*math.sin(t*2+q), 18, '#FF8FA8') for q in range(4)])),
     ('Evde sıcak süt içtiler.', 'Dışarıda kar yağmaya devam etti.', lambda g, t, v: (oda(g, t), fl(g, 420, 320, 1.05, t, 'acik'), hv(g, 'Civciv', 760, 370, .62, t, 'acik'), g.kutu(220, 440, 740, 60, 20, '#A5714F'), esya(g, 'Bardak', 600, 400, .4, t), esya(g, 'Bardak', 880, 410, .3, t))),
     ('Artık Tombi’nin bir teki eksikti', 'ama yeni bir arkadaşı vardı.', lambda g, t, v: (oda(g, t, True), fl(g, 430, 350, 1., t*.5, 'uyku'), g.kutu(210, 430, 460, 130, 50, '#8FD9B6'), cr(g, 820, 420, .8, t), hv(g, 'Civciv', 820, 300, .45, t*.5, 'uyku'))),
     ('İyi geceler Tombi,', 'iyi geceler minik civciv.', lambda g, t, v: (gece_g(g, t), ay(g, 640, 260, 140))),
    ]
    return hikaye('Tombi’nin Sarı Çorabı', S)


vid('m-04', 'Tombi’nin Sarı Çorabı', ms, 30, 'Kaybolan bir çorap ve üşüyen bir arkadaş. Yazıları siz okuyun.', kayipcorap, n5, 6)

# ---------------------------------------------------------------- KESİNTİSİZ SAHNELER: 60 saniyede tam döngü
P = 60.
fz = lambda t, n, f=0.: 2*PI*n*t/P+f  # n tam sayı: P saniyede n tur


def l_akvaryum(g, t):
    sabit(g, 'lsu', lambda q: (dogrusal(q.c, W, H, '#2F7FB8', '#123F70'), tepe(q, W, H, 650, '#8FA9A0', .6, .006, 18)))
    for i in range(4): a = 60*math.sin(fz(t, 2, i)); g.cok([(170+i*270, -10), (300+i*270, -10), (180+i*270+a, 660), (i*270+a, 660)], '#ffffff', .05+.02*math.sin(fz(t, 4, i)))
    for x, h_, r in ((80, 190, '#2F8A78'), (150, 130, '#3A9C86'), (1110, 160, '#2F8A78'), (1200, 220, '#3A9C86')): s = 26*math.sin(fz(t, 8, x)); g.egri([(x, 700), (x-24, 700-h_*.4), (x+26+s*.5, 700-h_*.7), (x+s, 700-h_)], r, 20)
    r = R_(5)
    for i in range(20): x = r.uniform(0, W); s = r.uniform(4, 11); n = r.choice((3, 4, 5)); y = H+20-(((n*t/P+r.random()) % 1)*(H+40)); g.el(x+9*math.sin(fz(t, 20, i)), y, s, s, None, .5, hat='#CFEFFF', kal=2.4)
    for i, (n, y, v, k) in enumerate((('Balık', 200, 1, .62), ('Kaplumbağa', 470, 1, .7), ('Balina', 330, 1, .95), ('Balık', 540, 2, .45), ('Yunus', 140, 1, .75))): x = ((v*t/P+i*.21) % 1)*(W+560)-280; deniz(g, n, x, y+22*math.sin(fz(t, 6, i)), k, PI2_(t, n))
    deniz(g, 'Denizanası', 1000, 280+60*math.sin(fz(t, 3)), .7, PI2_(t, 'D')); g.kutu(0, 0, W, H, 0, '#0B2747', .18)


def PI2_(t, n=''):  # deniz() içindeki sin(t*1.6), sin(t*6) hareketlerini döngüye uydurur
    return (t % P) if t % P < P-.6 else (t % P)+(0-(t % P))*yum((t % P-(P-.6))/.6)


def l_yildiz(g, t):
    sabit(g, 'lyl', lambda q: (dogrusal(q.c, W, H, '#1B1F47', '#4A4380'), tepe(q, W, H, 590, '#2B2C5E', .5), tepe(q, W, H, 640, '#23244F', 2)))
    r = R_(61)
    for i in range(90): x, y, s, n, f = r.uniform(0, W), r.uniform(0, 560), r.uniform(2, 8), r.choice((8, 10, 12, 15)), r.uniform(0, 6.28); g.yildiz(x, y, s, '#FFF3C4', a=.42+.4*math.sin(fz(t, n, f)))
    ay(g, 900, 220, 120); [g.bulut(((t/P+j*.33) % 1)*(W+420)-210, 330+j*70, 1.1+j*.2, '#6A64A8', .5) for j in range(3)]
    for b, x0, y0 in ((9, 300, 60), (31, 700, 40), (48, 180, 130)): u = t-b; (g.cizgi([(x0+u*420, y0+u*150), (x0+u*420-90*min(1, u*2), y0+u*150-32*min(1, u*2))], '#FFF9DE', 5, math.sin(PI*u/1.4)) if 0 < u < 1.4 else None)
    hv(g, 'Baykuş', 300, 520, .55, 1.+.6*math.sin(fz(t, 6)), 'uyku')


def l_pencere(g, t):
    sabit(g, 'lpe', lambda q: (dogrusal(q.c, W, H, '#2A3350', '#4F5B80'), [q.el(x, y, s, s, r_, .28) for x, y, s, r_ in ((180, 520, 60, '#FFD66B'), (420, 560, 44, '#FF9F6B'), (700, 500, 70, '#FFE9A8'), (930, 570, 40, '#8FD3F2'), (1120, 510, 56, '#FFB3CC'), (560, 420, 30, '#FFD66B'), (300, 400, 26, '#FFF3C4'))]))
    r = R_(71)
    for i in range(70): x = r.uniform(0, W); n = r.choice((55, 60, 66)); y = ((n*t/P+r.random()) % 1)*(H+60)-30; g.cizgi([(x, y), (x-3, y+26)], '#A9C4E8', 2.4, .35)
    for i in range(34):
        x = r.uniform(30, W-30); n = r.choice((3, 4, 5, 6)); f = (n*t/P+r.random()) % 1; y = f*f*(H+80)-40; s = r.uniform(5, 11); g.cizgi([(x+3*math.sin(f*20), y-60*f), (x, y)], '#DCEBFF', s*.7, .22); g.el(x, y, s*.8, s, '#EAF4FF', .75); g.el(x-s*.25, y-s*.3, s*.22, s*.3, '#fff', .9)
    g.kutu(0, 0, W, 26, 0, '#6B4A3E'); g.kutu(0, 600, W, 130, 0, '#8A5F4E'); g.kutu(0, 592, W, 18, 6, '#A5745F'); g.kutu(W/2-13, 0, 26, 600, 0, '#6B4A3E'); g.kutu(0, 0, 26, 600, 0, '#6B4A3E'); g.kutu(W-26, 0, 26, 600, 0, '#6B4A3E')
    hv(g, 'Kedi', 960, 520, .85, 1.+.6*math.sin(fz(t, 8)), 'uyku'); esya(g, 'Bardak', 250, 560, .5, 1.); [g.egri([(230+q*18+5*math.sin(fz(t, 10, q)), 500), (222+q*18, 480), (240+q*18, 466), (230+q*18+7*math.sin(fz(t, 10, q+1)), 440)], '#fff', 5, .35) for q in range(3)]


def l_somine(g, t):
    sabit(g, 'lso', lambda q: (dogrusal(q.c, W, H, '#5B3A3A', '#3A2630'), [q.kutu(230+(j % 2)*-46+i*92, 60+j*46, 84, 38, 8, '#8A5346' if (i+j) % 3 else '#7A4A40') for j in range(13) for i in range(10)], q.kutu(330, 190, 620, 430, 40, '#241720'), q.kutu(190, 40, 900, 46, 16, '#A5745F'), q.kutu(0, 620, W, 110, 0, '#4A3038')))
    g.el(640, 520, 380+14*math.sin(fz(t, 40)), 260+10*math.sin(fz(t, 33)), '#FF8A3C', .16)
    for a, c1, k in ((0, '#F0603A', 1.), (1, '#FF9A3C', .74), (2, '#FFD66B', .46)):
        for i in range(7): x = 640+(i-3)*62*k; h = (190+60*math.sin(fz(t, 70+i*7, i*1.7+a))+34*math.sin(fz(t, 130+i*11, i)))*k*(1-abs(i-3)*.13); s = 16*math.sin(fz(t, 60+i*5, i)); g.egri([(x-52*k, 560), (x-66*k, 560-h*.45), (x-14*k+s, 560-h*.6), (x+s, 560-h), (x+18*k+s, 560-h*.6), (x+66*k, 560-h*.45), (x+52*k, 560)], None, dol=c1, a=.9)
    g.kutu(440, 545, 400, 44, 20, '#6B4636'); g.kutu(490, 515, 300, 40, 18, '#7A5140'); r = R_(81)
    for i in range(22): n = r.choice((12, 15, 20)); f = (n*t/P+r.random()) % 1; g.el(640+r.uniform(-170, 170)+20*math.sin(f*9), 540-f*320, 4*(1-f)+1, None, '#FFE08A', (1-f)*.9)
    hv(g, 'Köpek', 1080, 560, .8, 1.+.6*math.sin(fz(t, 7)), 'uyku'); g.kutu(960, 640, 250, 34, 17, '#B79BE8')


def l_kar(g, t):
    sabit(g, 'lka', lambda q: (dogrusal(q.c, W, H, '#27305E', '#6F7FB0'), tepe(q, W, H, 520, '#C9D6EC', .5), tepe(q, W, H, 580, '#E4ECF8', 2), [q.cok([(x, 300+d), (x-90, 560), (x+90, 560)], '#3E5A6E', 1, 18) or q.cok([(x, 280+d), (x-46, 400+d), (x+46, 400+d)], '#EAF2FB', 1, 14) for x, d in ((130, 0), (290, 50), (1160, 10))], q.kutu(700, 400, 230, 160, 12, '#A5714F'), q.cok([(680, 410), (950, 410), (815, 290)], '#F4F8FE', 1, 24)))
    a = .8+.12*math.sin(fz(t, 30)); [g.kutu(x, 440, 54, 54, 8, '#FFE08A', a) for x in (735, 840)]; f = lambda q: (6*t/P+q/4) % 1; [g.el(880+f(q)*60, 300-f(q)*130, 16+22*f(q), None, '#fff', .3*(1-f(q))) for q in range(4)]; g.kutu(866, 290, 30, 50, 4, '#8A5A48')
    r = R_(91)
    for i in range(130): x = r.uniform(0, W); n = r.choice((3, 4, 5, 6)); y = ((n*t/P+r.random()) % 1)*(H+30)-15; s = r.uniform(2, 6.5); g.el(x+26*math.sin(fz(t, 6, i)), y, s, s, '#ffffff', .85)
    hv(g, 'Penguen', 470, 540, .62, 1.+.6*math.sin(fz(t, 7)), 'uyku')


def l_bulut(g, t):
    sabit(g, 'lbu', lambda q: dogrusal(q.c, W, H, '#6A5AA0', '#F7B9A8')); g.el(1000, 470, 110, 110, '#FFE0B0', .9); g.el(1000, 470, 170, 170, '#FFE0B0', .25)
    for j in range(9): z = j % 3; g.bulut(((( 1+z)*t/P+j*.37) % 1)*(W+520)-260, 90+j*68 % 560, .7+z*.42, ('#C9A3C8', '#E8BFCB', '#FBE3DC')[z], .8)
    g.c.save(); g.c.translate(430, 330+26*math.sin(fz(t, 5))); g.el(0, -120, 130, 140, '#B79BE8'); [g.el(0, -120, w, 140, '#fff', .25) for w in (86, 34)]; g.cizgi([(-60, 0), (-44, 80)], '#6A5A7A', 5); g.cizgi([(60, 0), (44, 80)], '#6A5A7A', 5); hv(g, 'Koala', 0, 62, .44, 1.+.6*math.sin(fz(t, 7)), 'uyku'); g.kutu(-58, 90, 116, 62, 14, '#A5745F'); g.c.restore()


# id, ad, açıklama, sahne, ses katmanları (ninni id'leri ve/veya doğa sesi)
DONGU = [
 ('u01', 'Uyuyan Akvaryum', 'Loş denizde ağır ağır yüzen balıklar ve sakin melodiler.', l_akvaryum, ['n38', 'n43', 'm21'], ('d03', .10)),
 ('u02', 'Yıldızlı Gece', 'Parlayan yıldızlar, kayan ışıklar ve ninniler.', l_yildiz, ['n26', 'n48', 'n35'], ('d05', .07)),
 ('u03', 'Yağmurlu Pencere', 'Cama süzülen damlalar ve uyuyan bir kedi.', l_pencere, ['n47', 'n42'], ('d01', .30)),
 ('u04', 'Sıcak Şömine', 'Çıtırdayan ateşin başında uyuyan bir köpek.', l_somine, ['n28', 'n37'], ('d07', .30)),
 ('u05', 'Sessiz Kar', 'Işıkları yanan bir evin üstüne lapa lapa kar.', l_kar, ['n39', 'n19', 'n46'], ('d04', .08)),
 ('u06', 'Bulutların Üstünde', 'Gün batımında süzülen balon ve pamuk bulutlar.', l_bulut, ['n36', 'n18', 'n45'], ('d04', .06)),
]
# id, ad, açıklama, bölümler
DERLEME = [
 ('u11', 'Hayvanlar Dünyası', 'Çiftlikten denize, ormandan dinozorlara on bölüm art arda.', ['v01', 'v62', 'v02', 'v56', 'v03', 'v04', 'v42', 'v44', 'v35', 'v20'], '#5DB865'),
 ('u12', 'Kelime Hazinem', 'Meyveler, eşyalar, giysiler, taşıtlar ve çalgılar.', ['v05', 'v06', 'v37', 'v38', 'v39', 'v40', 'v07', 'v41', 'v34', 'v16', 'v13'], '#4A90E2'),
 ('u13', 'Sayılar, Renkler, Şekiller', 'Sayma, renkler ve şekillerle uzun bir öğrenme bölümü.', ['v10', 'v11', 'v08', 'v68', 'v09', 'v54', 'v53', 'v14', 'v52', 'v47', 'v48'], '#9B6BD1'),
 ('u14', 'Bilmece ve Oyun Saati', 'Tahmin oyunları peş peşe. Cevabı önce çocuğunuz söylesin.', ['v17', 'v55', 'v33', 'v49', 'v50', 'v51', 'v35', 'v56', 'v52', 'v54'], '#FF8E3C'),
 ('u15', 'Dans, Müzik ve Balonlar', 'Hareketli bölümler: dans, orkestra, balonlar ve zıplayan toplar.', ['v18', 'v69', 'v19', 'v65', 'v22', 'v63', 'v32', 'v70', 'v71', 'v64'], '#FF7FA8'),
 ('u16', 'Doğa ve Yolculuk', 'Tohum, kelebek, mevsimler, uzay ve bulutlar.', ['v57', 'v58', 'v15', 'v25', 'v30', 'v66', 'v67', 'v43', 'v59', 'v21'], '#3FA7A0'),
 ('u17', 'Masal Kuşağı', 'Dört resimli masal art arda. Yazıları siz okuyun.', ['m-01', 'm-02', 'm-03', 'm-04'], '#C0608A'),
]
