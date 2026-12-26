import 'dart:convert';

/// Uygulamadaki her veri (beslenme, görev, mesaj, anı…) bu tek yapıda tutulur.
/// Böylece çevrimdışı saklama, eşitleme ve çakışma çözümü tek yerde yapılır.
class Kayit {
  final String id;
  final String tur;
  final Map<String, dynamic> veri;
  final int guncel;
  final bool silindi;
  final bool kirli;
  final String yapan;

  const Kayit({
    required this.id,
    required this.tur,
    required this.veri,
    required this.guncel,
    this.silindi = false,
    this.kirli = true,
    this.yapan = '',
  });

  String metin(String k) => (veri[k] ?? '').toString();
  int? sayi(String k) => (veri[k] as num?)?.toInt();
  double? ondalik(String k) => (veri[k] as num?)?.toDouble();
  bool evet(String k) => veri[k] == true;
  DateTime? zaman(String k) {
    final v = sayi(k);
    return v == null ? null : DateTime.fromMillisecondsSinceEpoch(v);
  }

  DateTime get t => zaman('t') ?? DateTime.fromMillisecondsSinceEpoch(guncel);

  Map<String, Object?> satir() => {
        'id': id,
        'tur': tur,
        'veri': jsonEncode(veri),
        'guncel': guncel,
        'silindi': silindi ? 1 : 0,
        'kirli': kirli ? 1 : 0,
        'yapan': yapan,
      };

  static Kayit satirdan(Map<String, Object?> s) => Kayit(
        id: s['id'] as String,
        tur: s['tur'] as String,
        veri: Map<String, dynamic>.from(jsonDecode(s['veri'] as String) as Map),
        guncel: s['guncel'] as int,
        silindi: s['silindi'] == 1,
        kirli: s['kirli'] == 1,
        yapan: (s['yapan'] as String?) ?? '',
      );
}

/// Çakışma kuralı: aynı kaydı iki ebeveyn değiştirdiyse son değişiklik geçerlidir.
/// Zamanlar eşitse uzaktaki sürüm alınır, böylece iki telefon da aynı sonuca varır.
bool uzakKazanir(Kayit? yerel, Kayit uzak) {
  if (yerel == null) return true;
  if (uzak.guncel != yerel.guncel) return uzak.guncel > yerel.guncel;
  return true;
}
