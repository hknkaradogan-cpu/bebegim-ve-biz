/// Türkçe konuşmayı kayda çevirir. Örnek: "yarım saat önce 120 ml mama içti".
class Komut {
  final String tip;
  final DateTime t;
  final Map<String, dynamic> ek;
  final bool uyandi;
  const Komut(this.tip, this.t, {this.ek = const {}, this.uyandi = false});
}

const _birler = {'bir': 1, 'iki': 2, 'üç': 3, 'dört': 4, 'beş': 5, 'altı': 6, 'yedi': 7, 'sekiz': 8, 'dokuz': 9};
const _onlar = {'on': 10, 'yirmi': 20, 'otuz': 30, 'kırk': 40, 'elli': 50, 'altmış': 60, 'yetmiş': 70, 'seksen': 80, 'doksan': 90};

String kucuk(String s) => s.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();

/// "yüz yirmi" -> 120, "on beş" -> 15
String sayilariCevir(String s) {
  final cikti = <String>[];
  int? toplam;
  void bosalt() {
    if (toplam != null) cikti.add('$toplam');
    toplam = null;
  }

  for (final k in s.split(RegExp(r'\s+'))) {
    if (_birler.containsKey(k)) {
      if (toplam != null && toplam! % 10 != 0) bosalt();
      toplam = (toplam ?? 0) + _birler[k]!;
    } else if (_onlar.containsKey(k)) {
      if (toplam != null && toplam! % 100 != 0) bosalt();
      toplam = (toplam ?? 0) + _onlar[k]!;
    } else if (k == 'yüz') {
      toplam = (toplam == null || toplam == 0) ? 100 : toplam! * 100;
    } else {
      bosalt();
      cikti.add(k);
    }
  }
  bosalt();
  return cikti.join(' ');
}

Komut? komutCoz(String ham, {DateTime? simdi}) {
  final an = simdi ?? DateTime.now();
  var s = sayilariCevir(kucuk(ham).replaceAll(RegExp(r'[!?;]'), ' ').replaceAll(RegExp(r'(?<!\d)[.,]|[.,](?!\d)'), ' ').trim());
  bool v(String p) => RegExp(p).hasMatch(s);

  // ---- zaman
  var t = an;
  final once = RegExp(r'önce');
  if (once.hasMatch(s)) {
    if (RegExp(r'yarım saat önce').hasMatch(s)) {
      t = an.subtract(const Duration(minutes: 30));
    } else {
      final bucuk = RegExp(r'(\d+) buçuk saat önce').firstMatch(s);
      final sd = RegExp(r'(\d+) saat (\d+) dakika önce').firstMatch(s);
      final m = RegExp(r'(\d+) (saat|dakika|dk) önce').firstMatch(s);
      if (bucuk != null) {
        t = an.subtract(Duration(minutes: int.parse(bucuk[1]!) * 60 + 30));
      } else if (sd != null) {
        t = an.subtract(Duration(hours: int.parse(sd[1]!), minutes: int.parse(sd[2]!)));
      } else if (m != null) {
        final n = int.parse(m[1]!);
        t = an.subtract(m[2] == 'saat' ? Duration(hours: n) : Duration(minutes: n));
      }
    }
    s = s.replaceAll(RegExp(r'((\d+) saat )?(\d+|yarım)( buçuk)? (saat|dakika|dk) önce'), ' ');
  } else {
    final m = RegExp(r"saat (\d{1,2})(?:[.:](\d{2})| (\d{2}))?( buçuk)?").firstMatch(s);
    if (m != null) {
      final h = int.parse(m[1]!);
      final dk = m[4] != null ? 30 : int.parse(m[2] ?? m[3] ?? '0');
      if (h < 24 && dk < 60) {
        t = DateTime(an.year, an.month, an.day, h, dk);
        // "saat 3" gündüz söylendiyse ve 12 saat eklenince hâlâ geçmişteyse yakın olanı seç.
        if (h < 12) {
          final aksam = t.add(const Duration(hours: 12));
          if (!aksam.isAfter(an)) t = aksam;
        }
        if (t.isAfter(an)) t = t.subtract(const Duration(days: 1));
      }
      s = s.replaceFirst(m[0]!, ' ');
    }
  }

  // ---- ayrıntı
  final ek = <String, dynamic>{};
  final ml = RegExp(r'(\d+)\s*(ml|mililitre|mil|cc)').firstMatch(s);
  if (ml != null) ek['miktar'] = int.parse(ml[1]!);
  final sure = RegExp(r'(\d+) (dakika|dk)').firstMatch(s);
  if (sure != null) ek['sure'] = int.parse(sure[1]!);
  final sol = v(r'\bsol'), sag = v(r'\bsağ');
  if (sol && sag) {
    ek['taraf'] = 'iki';
  } else if (sol) {
    ek['taraf'] = 'sol';
  } else if (sag) {
    ek['taraf'] = 'sag';
  }

  // ---- tür
  if (v(r'uyandı|uyanmış|uykudan kalktı')) return Komut('uyku', t, uyandi: true);
  if (v(r'uyudu|uyuyor|uykuya|uyuya|\buyku')) return Komut('uyku', t);
  if (v(r'\bbez|kaka|çiş|altını|alt değiş')) {
    final kaka = v(r'kaka'), cis = v(r'çiş');
    return Komut('bez', t, ek: {if (kaka || cis) 'alt': kaka && cis ? 'ikisi' : (kaka ? 'kaka' : 'cis')});
  }
  if (v(r'banyo|yıkadı|yıkandı')) return Komut('banyo', t);
  if (v(r'vitamin|damla|ilaç|ilac|doktorun')) return Komut('ilac', t, ek: {'not': ham.trim()});
  if (v(r'ek gıda|püre|çorba|yoğurt|kahvaltı|meyve|sebze')) return Komut('ek_gida', t, ek: {'not': ham.trim()});
  if (v(r'\bmama|biberon|formül')) return Komut('mama', t, ek: ek);
  if (v(r'anne sütü|emzir|emdi|meme|süt')) return Komut('anne_sutu', t, ek: ek);
  if (v(r'krem|bakım|tırnak|göbek|masaj')) return Komut('bakim', t, ek: {'not': ham.trim()});
  if (ek.containsKey('miktar')) return Komut('mama', t, ek: ek);
  return null;
}
