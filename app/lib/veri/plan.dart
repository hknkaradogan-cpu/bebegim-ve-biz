import 'depo.dart';

/// Doğumdan sonra kendiliğinden ilerleyen rehber.
/// Günler doğum gününden sayılır. Kaynaklar 26.12.2026 tarihinde kontrol edildi.
class PlanAdimi {
  final String id, baslik, metin, grup, kaynak, url;
  final int ilk, son;

  /// Son günü olan resmî işlerde ikinci bir hatırlatma gönderilir.
  final bool sonTarih;

  /// Ayrıntıyı anlatan rehberin kimliği (varsa).
  final String? rehber;
  const PlanAdimi(this.id, this.grup, this.ilk, this.son, this.baslik, this.metin, this.kaynak, this.url, {this.sonTarih = false, this.rehber});
}

const _izlem = 'https://tektiklabilgielinde.saglik.gov.tr/bebek-sagligi/bebek-sagligi-i-zlemleri.html';
const _tarama = 'https://istanbulism.saglik.gov.tr/TR-157184';
const _periyodik = 'https://hsgm.saglik.gov.tr/depo/birimler/kronik-hastaliklar-ve-yasli-sagligi-db/Dokumanlar/Kitaplar/Periyodik_Muayene_Rehberi.pdf';
const _lohusa = 'https://tektiklabilgielinde.saglik.gov.tr/kadin-sagligi/lohusalik.html';
const _hsgmBeslenme = 'https://hsgm.saglik.gov.tr/tr/beslenme/bebek-beslenmesi.html';
const _sb = 'Sağlık Bakanlığı';

const planGruplari = {'bebek': 'Bebek', 'anne': 'Anne', 'resmi': 'Resmî işler', 'ev': 'Ev ve bakım'};

const dogumPlani = <PlanAdimi>[
  PlanAdimi('isitme', 'bebek', 0, 30, 'İşitme testini yaptırın', 'Test genellikle hastaneden çıkmadan, ilk 72 saatte yapılır. Yapılmadıysa ilk ay dolmadan hastanenize ya da aile hekiminize sorun.', _sb, _tarama),
  PlanAdimi('uyku', 'ev', 0, 14, 'Güvenli uyku yerini hazırlayın', 'Sırtüstü, sert ve düz zemin, boş yatak. Aynı odada ama ayrı yatakta.', 'CDC', 'https://www.cdc.gov/sudden-infant-death/sleep-safely/index.html', rehber: 'r01'),
  PlanAdimi('dvit', 'bebek', 1, 14, 'D vitamini desteğini aile hekiminize sorun', 'Sağlık Bakanlığı doğumdan 1 yaşa kadar D vitamini desteği önerir. Kaç damla verileceğini aile hekiminiz ya da doktorunuz söyler.', _sb, _periyodik),
  PlanAdimi('hafta1', 'bebek', 1, 10, 'İlk hafta kontrolüne gidin', 'Aile hekimi kilo, sarılık ve beslenmeye bakar. Emzirmeyle ilgili sorularınızı yazıp götürün.', _sb, _izlem),
  PlanAdimi('nufus', 'resmi', 1, 30, 'Nüfus kaydını yaptırın', 'Doğum 30 gün içinde bildirilir. Herhangi bir nüfus müdürlüğünde, hastane doğumlarında e-Devlet üzerinden de yapılabilir.', 'Nüfus ve Vatandaşlık İşleri', 'https://www.nvi.gov.tr/bolu/dogum-bildirimi', sonTarih: true),
  PlanAdimi('anne1', 'anne', 2, 5, 'Annenin ilk kontrolü', 'Evde ya da sağlık kuruluşunda yapılır. Kanama, ateş, tansiyon ve ruh hâli konuşulur. Mümkünse eşinizle birlikte gidin.', _sb, _lohusa),
  PlanAdimi('topuk', 'bebek', 3, 10, 'Topuk kanı verildi mi?', 'En uygun zaman 3–5. günlerdir. Hastanede alındıysa bile aile hekiminiz ikinci örnek isteyebilir.', _sb, _tarama),
  PlanAdimi('gobek', 'ev', 1, 15, 'Göbeği temiz ve kuru tutun', 'Kendiliğinden düşmesini bekleyin, çekmeyin.', 'MedlinePlus', 'https://medlineplus.gov/ency/article/001926.htm', rehber: 'r02'),
  PlanAdimi('yardim', 'resmi', 7, 364, 'Doğum yardımına başvurun', 'Nüfus kaydından sonra e-Devlet üzerinden başvurulur. İlk çocukta başvuru, çocuk 1 yaşını doldurana kadar yapılmalıdır. Güncel koşulları resmî sayfadan kontrol edin.', 'Aile ve Sosyal Hizmetler Bakanlığı', 'https://www.aile.gov.tr/sss/sosyal-yardimlar-genel-mudurlugu/yeni-dogum-yardimi/', sonTarih: true),
  PlanAdimi('gun15', 'bebek', 11, 29, '15. gün kontrolü', 'Kilo alımı, göbek ve beslenme değerlendirilir.', _sb, _izlem),
  PlanAdimi('anne2', 'anne', 13, 17, 'Annenin ikinci kontrolü', 'Kendinizi nasıl hissettiğinizi de anlatın: uyku, iştah, ağlama isteği, kaygı.', _sb, _lohusa),
  PlanAdimi('ruh', 'anne', 14, 60, 'Kendin nasılsın?', 'Üzüntü, umutsuzluk ya da kaygı iki haftadan uzun sürüyorsa bu bir zayıflık değildir ve tedavisi vardır. Aile hekiminizle konuşun.', 'CDC', 'https://www.cdc.gov/hearher/maternal-warning-signs/index.html'),
  PlanAdimi('kalca', 'bebek', 21, 42, 'Kalça taraması için sorun', 'Bebek 3–4 haftalıkken aile hekimi kalçaya bakar; gerekirse ultrason için hastaneye yönlendirir.', _sb, 'https://tektiklabilgielinde.saglik.gov.tr/bebek-sagligi/gelisimsel-kalca-displazisi-dogumsal-kalca-cikigi-nedir.html'),
  PlanAdimi('gun41', 'bebek', 30, 59, '41. gün kontrolü', 'Büyüme, göz teması ve hareketler değerlendirilir.', _sb, _izlem),
  PlanAdimi('anne3', 'anne', 30, 42, 'Annenin son lohusalık kontrolü', '6 hafta dolmadan yapılır. İyileşme, kansızlık ve aile planlaması konuşulur.', _sb, _lohusa),
  PlanAdimi('goz', 'bebek', 30, 90, 'Göz muayenesini sorun', '0–3 aylık bebeklere aile hekiminde kırmızı refle testi yapılır. Acı vermez.', _sb, 'https://hsgm.saglik.gov.tr/tr/tarama-programlari/yenidogan-gorme-taramasi.html'),
  PlanAdimi('ay2', 'bebek', 60, 89, '2. ay kontrolü ve aşıları', 'Kontrol ve aşı aynı gün yapılabilir. Aşı ayrıntısı Aşı takvimi ekranında.', _sb, _izlem),
  PlanAdimi('ay3', 'bebek', 90, 115, '3. ay kontrolü', 'Boy, kilo ve baş çevresini Gelişim sekmesine yazın.', _sb, _izlem),
  PlanAdimi('demir', 'bebek', 120, 180, 'Demir desteğini aile hekiminize sorun', 'Sağlık Bakanlığı 4–12 ay arasında demir desteği önerir. Miktarını hekiminiz belirler.', _sb, _periyodik),
  PlanAdimi('ay4', 'bebek', 120, 150, '4. ay kontrolü ve aşıları', 'Baş kontrolü, gülümseme ve ses çıkarma konuşulur.', _sb, _izlem),
  PlanAdimi('gida', 'ev', 180, 215, 'Ek gıdaya hazırlanın', '6. ayını dolduran bebeğe, anne sütünün yanında başlanır. Bal ve inek sütü 1 yaşından önce verilmez.', _sb, _hsgmBeslenme, rehber: 'r07'),
  PlanAdimi('ay6', 'bebek', 180, 210, '6. ay kontrolü ve aşıları', 'Ek gıda sorularınızı bu kontrole saklayın.', _sb, _izlem),
  PlanAdimi('dis', 'ev', 182, 300, 'İlk dişlerin bakımı', 'İlk dişler çıkınca her beslenmeden sonra temiz gazlı bezle silin.', _sb, 'https://tektiklabilgielinde.saglik.gov.tr/bebek-sagligi/yenidogan-agiz-bakimi.html'),
  PlanAdimi('evguven', 'ev', 200, 300, 'Evi emekleyen bebeğe göre düzenleyin', 'İlaç ve temizlik ürünlerini kilitleyin. Zehirlenme şüphesinde 114’ü arayın.', 'CDC', 'https://www.cdc.gov/act-early/milestones/9-months.html', rehber: 'r10'),
  PlanAdimi('ay9', 'bebek', 250, 290, '9. ay kontrolü, aşısı ve kan sayımı', '9. ayda kansızlık için hemoglobin ölçümü önerilir.', _sb, _periyodik),
  PlanAdimi('ay12', 'bebek', 365, 394, '1 yaş kontrolü ve aşıları', 'İyi ki doğdun! Yürüme, sözcükler ve beslenme konuşulur.', _sb, 'https://www.saglik.gov.tr/TR,20988/her-cocugu-izleyen-tek-sistem-saglik-sistemidir.html'),
  PlanAdimi('ay18', 'bebek', 530, 575, '18. ay kontrolü ve aşıları', 'Konuşma, oyun ve göz teması hakkında gözlemlerinizi anlatın.', _sb, 'https://www.saglik.gov.tr/TR,20988/her-cocugu-izleyen-tek-sistem-saglik-sistemidir.html'),
  PlanAdimi('dishekimi', 'bebek', 547, 730, 'İlk diş hekimi muayenesi', '2 yaşına kadar bir kez diş hekimine gösterin.', _sb, 'https://tektiklabilgielinde.saglik.gov.tr/ruh-sagligi/357-saglikli-hayat2/a%C4%9F%C4%B1z-ve-di%C5%9F-sa%C4%9Fl%C4%B1%C4%9F%C4%B1.html'),
  PlanAdimi('ay24', 'bebek', 690, 750, '2 yaş kontrolü ve aşısı', 'Kısa cümleler, koşma ve oyun konuşulur.', _sb, 'https://www.saglik.gov.tr/TR,20988/her-cocugu-izleyen-tek-sistem-saglik-sistemidir.html'),
];

enum PlanDurum { simdi, ileride, gecti, yapildi }

DateTime planGunu(DateTime dogum, int gun) => DateTime(dogum.year, dogum.month, dogum.day + gun);

bool planYapildi(Depo d, PlanAdimi p) => d.bul('plan', 'plan_${p.id}')?.evet('yapildi') == true;

PlanDurum planDurumu(PlanAdimi p, int gun, bool yapildi) => yapildi
    ? PlanDurum.yapildi
    : gun < p.ilk
        ? PlanDurum.ileride
        : gun > p.son
            ? PlanDurum.gecti
            : PlanDurum.simdi;

/// Bugün yapılabilecek, henüz işaretlenmemiş adımlar; süresi en yakın dolan başta.
List<PlanAdimi> bugunkuPlan(Depo d, int gun) => [for (final p in dogumPlani) if (planDurumu(p, gun, planYapildi(d, p)) == PlanDurum.simdi) p]..sort((a, b) => a.son.compareTo(b.son));

/// Yaşa uygun kısa oyun ve bakım önerileri (CDC “Learn the Signs. Act Early.” yayınlarından uyarlanmıştır).
const _oneri = <(int, int, List<String>)>[
  (0, 2, ['Yüzünüzü 20–30 cm yaklaştırıp yavaşça konuşun; sizi izlemesini bekleyin.', 'Bez değiştirirken ne yaptığınızı anlatın.', 'Uyanıkken ve siz yanındayken kısa süre karnüstü yatırın.', 'Çıkardığı sese aynı sesle karşılık verin.', 'Kucağınızda hafifçe sallanarak bir ninni söyleyin.', 'Parmağınızı avucuna koyun, tutmasını bekleyin.', 'Açık bir kitaba birlikte bakın; resimleri siz anlatın.']),
  (2, 4, ['Gülümseyin ve onun gülümsemesini bekleyin.', 'Renkli bir oyuncağı yavaşça sağa sola gezdirin.', '“Aaa, ooo” deyin; sıra ona gelince susup bekleyin.', 'Karnüstüyken önüne bir oyuncak koyun.', 'Güvenli bir ayna gösterin.', 'Her gün aynı ninniyle uykuya hazırlanın.', 'Farklı kumaşlara dokunmasını sağlayın.']),
  (4, 6, ['Uzanabileceği yere bir oyuncak koyun.', 'Adıyla seslenip size dönmesini bekleyin.', 'Karnından sırtına dönerken yanında olup onu yüreklendirin.', 'Birlikte müzik dinleyin, elini tutup ritim tutun.', 'Kitaptaki resmi gösterip adını söyleyin.', 'Sesinizi kalın ve ince yaparak konuşun.', 'Yerde, battaniye üstünde birlikte oynayın.']),
  (6, 9, ['Ce-ee oynayın.', 'Bir kabı küplerle doldurup birlikte boşaltın.', 'Oyuncağı kısmen örtüyle saklayın, bulmasını izleyin.', '“Bay bay” derken el sallayın.', 'Yemekte yumuşak parçaları kendisinin tutmasına izin verin; yanından ayrılmayın.', '“Mama, baba, dede” gibi sesleri tekrarlayın.', 'Oturduğu yerde topu ona doğru yuvarlayın.']),
  (9, 12, ['“Top nerede?” diye sorun, birlikte arayın.', 'Alkış ve el sallama oyunları oynayın.', 'Güvenli mobilyaların yanında sıralamasına fırsat verin.', 'Kalın sayfalı kitabı kendisinin çevirmesine izin verin.', 'Şarkılara el hareketleri ekleyin.', 'Kaşığı ona da verin, denesin.', 'İşaret ettiği şeyin adını söyleyin.']),
  (12, 18, ['İki seçenek sunun: “Elma mı, muz mu?”', 'Küplerden kule yapın, birlikte yıkın.', 'Vücut bölümlerini sorun: “Burnun nerede?”', 'Boş kâğıt ve kalın boya kalemi verin.', 'Dışarıda kuş, ağaç ve arabaları adlandırın.', 'Basit işlerde yardım isteyin: “Bezi bana verir misin?”', 'İttiği ya da çektiği bir oyuncakla yürüyün.']),
  (18, 36, ['Oyuncak ayıyı birlikte besleyip uyutun.', 'Renkleri günlük eşyalar üzerinde söyleyin.', 'Kısa bir masal okuyun ve “sonra ne oldu?” diye sorun.', 'Top atıp yakalama oynayın.', 'Duyguları adlandırın: “Üzüldün, değil mi?”', 'Birlikte dans edin ve donun!', 'Çorapları eşleştirme oyunu oynayın.']),
];

String gununOnerisi(int ay, int gun) {
  for (final (a, b, l) in _oneri) {
    if (ay >= a && ay < b) return l[gun % l.length];
  }
  return _oneri.last.$3[gun % 7];
}

const oneriKaynak = 'https://www.cdc.gov/act-early/milestones/index.html';

// ---------------------------------------------------------------- acil durum
/// NHS (5 yaş altı acil belirtiler) ve MedlinePlus; Türkiye’deki numaralarla.
const bebekAcil = [
  'Nefes almakta zorlanıyor, inliyor ya da nefesinde duraklama var',
  'Dudakları, dili ya da cildi mavi, gri veya çok soluk',
  'Uyandırılamıyor, çok zor uyanıyor ya da bayıldı',
  'Havale (nöbet) geçiriyor',
  '3 aydan küçük ve ateşi 38 °C ya da üzerinde',
  '3–6 aylık ve ateşi 39 °C ya da üzerinde',
  'Vücut ısısı 36 °C’nin altında',
  'Bastırınca solmayan döküntü var',
  'Dudak, dil ya da boğazda şişme ve yutma güçlüğü',
  'Emmiyor ya da 12 saattir hiç çiş yapmadı',
  'Zayıf, çok tiz ya da hiç durmayan ağlama',
];
const bebekAcilKaynak = [('NHS – 5 yaş altında acil belirtiler', 'https://www.nhs.uk/baby/health/when-to-get-urgent-medical-help-for-babies-and-children-under-5/'), ('MedlinePlus – Bebekte ateş', 'https://medlineplus.gov/ency/patientinstructions/000319.htm')];

/// Sağlık Bakanlığı Doğum Sonu Bakım Yönetim Rehberi ve CDC “Hear Her”.
const anneAcil = [
  'Yarım saatte 2–3’ten fazla ped dolduran kanama, pıhtı ya da azalmayıp artan kanama',
  '38 °C ve üzeri ateş ya da kötü kokulu akıntı',
  'Nefes darlığı, göğüs ağrısı ya da çarpıntı',
  'Geçmeyen şiddetli baş ağrısı, görmede bulanıklık ya da ışık çakması',
  'Bayılma, havale ya da bilinç bulanıklığı',
  'Şiddetli karın ağrısı',
  'Bacakta tek taraflı ağrı, şişlik ya da kızarıklık',
  'Yüzde ve ellerde aşırı şişme',
  'Kendine ya da bebeğe zarar verme düşüncesi',
];
const anneAcilKaynak = [('Sağlık Bakanlığı – Lohusalık', _lohusa), ('CDC – Doğum sonrası acil belirtiler', 'https://www.cdc.gov/hearher/maternal-warning-signs/index.html')];

enum AtesDurum { acil, dikkat, normal }

/// Yalnızca “ne zaman yardım istenir” bilgisini verir; tanı koymaz, ilaç önermez.
(AtesDurum, String) atesYorumu(double derece, int? ay) {
  if (derece < 36) return (AtesDurum.acil, 'Vücut ısısı düşük. Bebeğin üstünü örtüp yeniden ölçün; yine 36 °C’nin altındaysa hemen sağlık kuruluşuna başvurun.');
  if (ay != null && ay < 3 && derece >= 38) return (AtesDurum.acil, '3 aydan küçük bebekte 38 °C ve üzeri ateş acildir. Beklemeden en yakın acile gidin ya da 112’yi arayın. Doktora sormadan ilaç vermeyin.');
  if (ay != null && ay < 6 && derece >= 39) return (AtesDurum.acil, '3–6 aylık bebekte 39 °C ve üzeri ateş için beklemeden sağlık kuruluşuna başvurun.');
  if (derece >= 38) return (AtesDurum.dikkat, 'Ateşi var. Sık sık emzirin ya da su verin, uyanıklığını ve çişini izleyin. Halsizlik, nefes darlığı, döküntü, sıvı almama ya da 5 günü geçen ateşte doktora başvurun.');
  return (AtesDurum.normal, 'Ateş sınırının (38 °C) altında. Bebeğiniz iyi görünmüyorsa ölçüm normal olsa da doktorunuzu arayın.');
}

/// CDC anne sütü saklama süreleri.
const sutYeri = {'oda': ('Oda', Duration(hours: 4)), 'dolap': ('Buzdolabı', Duration(days: 4)), 'buzluk': ('Buzluk', Duration(days: 182))};

const hazirGidalar = ['Yoğurt', 'Elma', 'Armut', 'Muz', 'Kabak', 'Havuç', 'Patates', 'Brokoli', 'Avokado', 'Pirinç', 'Yulaf', 'Mercimek', 'Yumurta', 'Et', 'Tavuk', 'Balık', 'Peynir', 'Ispanak'];
const gidaTepki = {'sevdi': 'Sevdi', 'notr': 'Kararsız', 'sevmedi': 'Sevmedi', 'dokundu': 'Dokundu'};
