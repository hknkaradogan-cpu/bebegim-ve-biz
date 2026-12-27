import 'package:flutter/material.dart';

const depoAdresi = 'hknkaradogan-cpu/bebegim-ve-biz';
/// iPhone’da ana ekrana eklenen web sürümü.
const webAdresi = 'https://hknkaradogan-cpu.github.io/bebegim-ve-biz/';
const icerikAdresi = 'https://raw.githubusercontent.com/$depoAdresi/main/icerik';

class Tip {
  final String id, ad, ikon;
  final Color zemin, renk;
  const Tip(this.id, this.ad, this.ikon, this.zemin, this.renk);
}

const tipler = <String, Tip>{
  'anne_sutu': Tip('anne_sutu', 'Anne sütü', 'anne_sutu', Color(0xFFFFE3EB), Color(0xFFD9527A)),
  'mama': Tip('mama', 'Mama', 'biberon', Color(0xFFFFE9DD), Color(0xFFD9703F)),
  'ek_gida': Tip('ek_gida', 'Ek gıda', 'ek_gida', Color(0xFFFFEEDB), Color(0xFFC77A2E)),
  'uyku': Tip('uyku', 'Uyku', 'uyku', Color(0xFFE4E9FF), Color(0xFF5B6FC9)),
  'bez': Tip('bez', 'Bez', 'bez', Color(0xFFDFF5EA), Color(0xFF3E9A6E)),
  'bakim': Tip('bakim', 'Bakım', 'bakim', Color(0xFFFFEBD6), Color(0xFFC77A2E)),
  'banyo': Tip('banyo', 'Banyo', 'banyo', Color(0xFFDDF0FF), Color(0xFF3F84BF)),
  'ilac': Tip('ilac', 'Doktor önerisi', 'ilac', Color(0xFFE3EDFF), Color(0xFF4B79C4)),
};

class AsiAdimi {
  final String id, donem;
  final int ay;
  final List<String> asilar;
  const AsiAdimi(this.id, this.ay, this.donem, this.asilar);
}

/// T.C. Sağlık Bakanlığı Ulusal Çocukluk Dönemi Aşılama Takvimi, 1 Eylül 2026 güncellemesi.
const asiTakvimi = <AsiAdimi>[
  AsiAdimi('a0', 0, 'Doğumda', ['Hepatit B (1. doz)']),
  AsiAdimi('a2', 2, '2. ayın sonu', ['BCG (verem)', 'KPA (1. doz)', 'Altılı karma: DaBT-İPA-Hib-HepB (1. doz)']),
  AsiAdimi('a4', 4, '4. ayın sonu', ['KPA (2. doz)', 'Altılı karma (2. doz)']),
  AsiAdimi('a6', 6, '6. ayın sonu', ['Altılı karma (3. doz)', 'OPA – ağızdan çocuk felci (1. doz)']),
  AsiAdimi('a9', 9, '9. ayın sonu', ['KKK – kızamık, kızamıkçık, kabakulak (ek doz)']),
  AsiAdimi('a12', 12, '12. ayın sonu', ['KPA (pekiştirme)', 'KKK (1. doz)', 'Suçiçeği (1. doz)']),
  AsiAdimi('a18', 18, '18. ayın sonu', ['Altılı karma (pekiştirme)', 'OPA (2. doz)', 'Hepatit A (1. doz)']),
  AsiAdimi('a24', 24, '24. ayın sonu', ['Hepatit A (2. doz)']),
  AsiAdimi('a48', 48, '48. ay', ['KKK (2. doz)', 'DaBT-İPA – dörtlü karma (pekiştirme)', 'Suçiçeği (2. doz)']),
  AsiAdimi('a156', 156, '13 yaş', ['Td – tetanos, difteri (pekiştirme)']),
];
const asiKaynak = 'https://asi.saglik.gov.tr/bagisiklama-programi-ve-asi-takvimi/asi-takvimi.html';

/// CDC "Learn the Signs. Act Early." listelerinden kısaltılmıştır (kontrol: 26.12.2026).
const kilometreTaslari = <int, List<String>>{
  2: ['Yüzünüze bakıyor', 'Konuşunca gülümsüyor', 'Ağlamadan başka sesler çıkarıyor', 'Yüksek sese tepki veriyor', 'Hareketinizi gözüyle izliyor', 'Karnüstü başını kaldırıyor', 'Ellerini kısa süre açıyor'],
  4: ['Dikkat çekmek için gülümsüyor', '“Aaa”, “ooo” sesleri çıkarıyor', 'Sesinize doğru başını çeviriyor', 'Başını desteksiz dik tutuyor', 'Eline verilen oyuncağı tutuyor', 'Ellerini ağzına götürüyor', 'Karnüstü dirseklerine yükseliyor'],
  6: ['Tanıdık kişileri biliyor', 'Gülüyor', 'Sizinle sırayla ses çıkarıyor', 'İstediği oyuncağa uzanıyor', 'Karnından sırtına dönüyor', 'Otururken ellerine yaslanıyor'],
  9: ['Adını söyleyince bakıyor', 'Ce-ee oyununda gülüyor', '“Mamama”, “bababa” gibi sesler çıkarıyor', 'Kucağa alınmak için kollarını kaldırıyor', 'Düşen nesneyi arıyor', 'Desteksiz oturuyor', 'Nesneyi elden ele geçiriyor'],
  12: ['Sizinle oyun oynuyor', 'El sallıyor', 'Anne ya da babaya özel sözcükle sesleniyor', '“Hayır”ı anlıyor', 'Sakladığınız oyuncağı arıyor', 'Tutunup ayağa kalkıyor', 'Mobilyaya tutunarak yürüyor', 'Küçük şeyleri iki parmağıyla alıyor'],
};

const ilkler = <String, String>{
  'gulus': 'İlk gülüş',
  'banyo': 'İlk banyo',
  'dis': 'İlk diş',
  'kelime': 'İlk kelime',
  'adim': 'İlk adım',
  'ozel': 'Özel gün',
  'genel': 'Günlük anı',
};

const hazirCanta = ['Kimlik ve sağlık belgeleri', 'Doktor raporları ve tahlil sonuçları', 'Gecelik ve sabahlık', 'Terlik ve çorap', 'Kişisel bakım çantası', 'Emzirme sütyeni ve göğüs pedi', 'Lohusa pedi', 'Telefon şarj aleti', 'Bebek için 2–3 takım zıbın ve tulum', 'Yenidoğan bezi ve ıslak pamuk', 'Battaniye ve şapka', 'Oto koltuğu (eve dönüş için)'];
const hazirAlisveris = ['Beşik ve sert yatak', 'Çarşaf', 'Uyku tulumu', 'Oto koltuğu', 'Yenidoğan bezi', 'Bebek küveti', 'Yumuşak havlu', 'Derece', 'Zıbın ve tulum'];
const hazirGorevler = ['Doğum yapılacak hastaneyi kesinleştir', 'Hastane yolunu ve süresini dene', 'Oto koltuğunu araca tak', 'Bebeğin yatağını hazırla', 'Aile hekimini öğren'];
