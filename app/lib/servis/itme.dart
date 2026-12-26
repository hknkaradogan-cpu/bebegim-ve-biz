import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' show Hmac, sha256;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:pointycastle/export.dart';

import '../veri/depo.dart';
import '../veri/kayit.dart';
import 'bildirim.dart';
import 'io.dart';

/// Ana ekrana eklenmiş web uygulamasına (iPhone) bildirim gönderir.
///
/// Sunucu yoktur: bildirimi eşin telefonu, uçtan uca şifreleyip doğrudan Apple'ın
/// bildirim hizmetine verir (RFC 8291 şifreleme, RFC 8292 kimlik). Anahtarı uygulama
/// üretir ve yalnızca iki ebeveynin okuyabildiği aile kayıtlarında tutar.
final itmeProvider = Provider<Itme>(Itme.new);

final _egri = ECCurve_secp256r1();
final _rast = Random.secure();
Uint8List _rastgele(int n) => Uint8List.fromList([for (var i = 0; i < n; i++) _rast.nextInt(256)]);

String b64(List<int> b) => base64Url.encode(b).replaceAll('=', '');
Uint8List b64Oku(String s) => base64Url.decode(base64Url.normalize(s.replaceAll('+', '-').replaceAll('/', '_')));

BigInt _sayi(List<int> b) => b.fold(BigInt.zero, (a, x) => (a << 8) | BigInt.from(x));
Uint8List _bayt(BigInt v) {
  final o = Uint8List(32);
  for (var i = 31; i >= 0; i--) {
    o[i] = (v & BigInt.from(255)).toInt();
    v >>= 8;
  }
  return o;
}

Uint8List _acikAnahtar(BigInt d) => (_egri.G * d)!.getEncoded(false);
BigInt _gizliUret() {
  while (true) {
    final d = _sayi(_rastgele(32));
    if (d > BigInt.zero && d < _egri.n) return d;
  }
}

/// Yeni bildirim anahtarı: (gizli, açık).
(String, String) anahtarUret() {
  final d = _gizliUret();
  return (b64(_bayt(d)), b64(_acikAnahtar(d)));
}

List<int> _hmac(List<int> k, List<int> v) => Hmac(sha256, k).convert(v).bytes;

/// RFC 8291: içeriği yalnızca abone olan telefon açabilir.
Uint8List itmeSifrele(List<int> veri, String p256dh, String auth, {Uint8List? tuz, String? gecici}) {
  final ua = b64Oku(p256dh), s = tuz ?? _rastgele(16);
  final d = gecici == null ? _gizliUret() : _sayi(b64Oku(gecici));
  final as = _acikAnahtar(d);
  final ortak = _bayt((_egri.curve.decodePoint(ua)! * d)!.x!.toBigInteger()!);
  final ikm = _hmac(_hmac(b64Oku(auth), ortak), [...utf8.encode('WebPush: info'), 0, ...ua, ...as, 1]);
  final prk = _hmac(s, ikm);
  final cek = _hmac(prk, [...utf8.encode('Content-Encoding: aes128gcm'), 0, 1]).sublist(0, 16);
  final nonce = _hmac(prk, [...utf8.encode('Content-Encoding: nonce'), 0, 1]).sublist(0, 12);
  final g = GCMBlockCipher(AESEngine())..init(true, AEADParameters(KeyParameter(Uint8List.fromList(cek)), 128, Uint8List.fromList(nonce), Uint8List(0)));
  final c = g.process(Uint8List.fromList([...veri, 2]));
  return Uint8List.fromList([...s, 0, 0, 16, 0, as.length, ...as, ...c]);
}

const itmeSahibi = 'https://hknkaradogan-cpu.github.io/bebegim-ve-biz/';

/// RFC 8292 kimlik belgesi (ES256).
String kimlikBelgesi(Uri adres, String gizli, DateTime an) {
  final govde = '${b64(utf8.encode('{"typ":"JWT","alg":"ES256"}'))}.${b64(utf8.encode(jsonEncode({'aud': adres.origin, 'exp': an.millisecondsSinceEpoch ~/ 1000 + 12 * 3600, 'sub': itmeSahibi})))}';
  final i = ECDSASigner(SHA256Digest(), HMac(SHA256Digest(), 64))..init(true, PrivateKeyParameter<ECPrivateKey>(ECPrivateKey(_sayi(b64Oku(gizli)), _egri)));
  final r = i.generateSignature(utf8.encode(govde)) as ECSignature;
  return '$govde.${b64([..._bayt(r.r), ..._bayt(r.s)])}';
}

/// Bir abonelik: adres, açık anahtar ve kimlik doğrulama sırrı.
class Abone {
  final Uri adres;
  final String p256dh, auth;
  const Abone(this.adres, this.p256dh, this.auth);

  static Abone? oku(Kayit k) {
    if (k.evet('kapali')) return null;
    try {
      final j = jsonDecode(k.metin('sub')) as Map;
      final u = Uri.parse(j['endpoint'] as String);
      if (u.scheme != 'https' && !kDebugMode) return null;
      return Abone(u, j['keys']['p256dh'] as String, j['keys']['auth'] as String);
    } catch (_) {
      return null;
    }
  }
}

List<int> _icerik(String baslik, String govde, String hedef, String no) {
  final g = govde.length > 600 ? '${govde.substring(0, 600)}…' : govde;
  return utf8.encode(jsonEncode({'b': baslik, 'g': g, 'h': hedef, 'i': no}));
}

/// Hatırlatmaları arka planda şifreler; ekran takılmaz.
List<Map<String, Object>> _plani((String, String, List<(int, List<int>, String)>) p) => [
      for (final (t, v, no) in p.$3) {'t': t, 'i': no, 'g': base64.encode(itmeSifrele(v, p.$1, p.$2))},
    ];

class Itme {
  final Ref ref;
  Itme(this.ref);
  static const _kanal = MethodChannel('bebegim/itme');
  static const anahtarNo = 'push_anahtar';
  Depo get _d => ref.read(depoProvider.notifier);
  Kayit? get _anahtar => _d.bul('push_anahtar', anahtarNo);
  String get _subNo => 'push_sub_${_d.benId}';

  // ---------------------------------------------------------------- alan taraf (iPhone, web)
  bool _yenilendi = false;

  /// Bildirim anahtarı yoksa üretir, izin zaten verilmişse aboneliği tazeler.
  Future<void> webHazirla() async {
    if (!kIsWeb || !_d.kurulu) return;
    if (_anahtar == null) {
      final (g, a) = anahtarUret();
      await _d.kaydet('push_anahtar', {'d': g, 'k': a}, id: anahtarNo);
    }
    if (_yenilendi || webBildirimDurumu() != 'acik') return;
    _yenilendi = true;
    await webAc();
  }

  bool get webHazir => _anahtar != null;
  bool get webAbone => _d.bul('push_sub', _subNo)?.evet('kapali') == false;

  /// Dokunma anında, beklemeden çağrılmalıdır: iPhone izni yalnızca o zaman sorar.
  Future<bool> webAc() async {
    final a = _anahtar;
    if (a == null) return false;
    final s = await webBildirimAc(a.metin('k'));
    if (s == null) return false;
    final k = _d.bul('push_sub', _subNo);
    final kapaliPlan = _d.ayar.getBool('planKapali') == true;
    if (k == null || k.evet('kapali') || k.metin('sub') != s || k.evet('planKapali') != kapaliPlan) {
      await _d.kaydet('push_sub', {'sub': s, 'ben': _d.benId, 'kapali': false, 'planKapali': kapaliPlan}, id: _subNo);
    }
    return true;
  }

  /// Çıkış yapılırken: bu telefona artık bildirim gelmesin.
  Future<void> webKapat() async {
    final k = _d.bul('push_sub', _subNo);
    if (kIsWeb && k != null && !k.evet('kapali')) await _d.guncelle(k, {'kapali': true});
    _yenilendi = false;
  }

  // ---------------------------------------------------------------- gönderen taraf (eşin telefonu)
  Iterable<(Kayit, Abone)> get _aboneler sync* {
    if ((_d.ayar.getString('aileId') ?? '').isEmpty) return;
    for (final k in _d.liste('push_sub')) {
      if (k.metin('ben') == _d.benId) continue;
      final a = Abone.oku(k);
      if (a != null) yield (k, a);
    }
  }

  /// Buluta yeni giden mesaj ve görevleri eşe hemen haber verir.
  Future<void> kayitlardan(List<Kayit> giden) async {
    if (kIsWeb || _anahtar == null) return;
    final l = _d.ayar.getStringList('itilen') ?? [];
    for (final k in giden) {
      final h = haberMetni(_d, k);
      if (h == null || l.contains(h.$1)) continue;
      l.insert(0, h.$1);
      await _d.ayar.setStringList('itilen', l.take(200).toList());
      for (final (s, a) in _aboneler.toList()) {
        await _gonder(s, a, _icerik(h.$2, h.$3, h.$4, h.$1));
      }
    }
  }

  Future<void> _gonder(Kayit s, Abone a, List<int> v) async {
    try {
      final r = await http.post(a.adres,
          headers: {'TTL': '86400', 'Urgency': 'high', 'Content-Encoding': 'aes128gcm', 'Content-Type': 'application/octet-stream', 'Authorization': 'vapid t=${kimlikBelgesi(a.adres, _anahtar!.metin('d'), DateTime.now())}, k=${_anahtar!.metin('k')}'},
          body: itmeSifrele(v, a.p256dh, a.auth)).timeout(const Duration(seconds: 20));
      // Uygulama telefondan kaldırılmış ya da izin geri alınmış.
      if (r.statusCode == 404 || r.statusCode == 410) await _d.guncelle(s, {'kapali': true});
      if (r.statusCode >= 400) debugPrint('Bildirim gönderilemedi: ${r.statusCode} ${r.body}');
    } catch (e) {
      debugPrint('Bildirim gönderilemedi: $e');
    }
  }

  String? _sonImza;

  /// Yaklaşan randevu, aşı ve hatırlatmaları zamanı gelince gönderilmek üzere telefona bırakır.
  Future<void> planla() async {
    if (kIsWeb || !Platform.isAndroid) return;
    final an = DateTime.now(), a = _anahtar;
    final ab = a == null ? const <(Kayit, Abone)>[] : _aboneler.toList();
    final isler = [for (final (s, x) in ab) (x, itilecekler(_d, an, planKapali: s.evet('planKapali')))];
    final imza = jsonEncode([a?.metin('k'), for (final (x, l) in isler) [x.adres.toString(), for (final h in l) [h.anahtar, h.t.millisecondsSinceEpoch, h.baslik, h.govde]]]);
    if (imza == _sonImza || (_sonImza == null && ab.isEmpty && _d.ayar.getBool('itmePlani') != true)) return;
    try {
      final l = <Map<String, Object>>[];
      for (final (x, hl) in isler) {
        final s = await compute(_plani, (x.p256dh, x.auth, [for (final h in hl) (h.t.millisecondsSinceEpoch, _icerik(h.baslik, h.govde, h.anahtar.startsWith('plan') ? 'plan' : 'hatirlatma', h.anahtar), h.anahtar)]));
        l.addAll([for (final m in s) {...m, 'u': x.adres.toString(), 'a': x.adres.origin}]);
      }
      await _kanal.invokeMethod('planla', jsonEncode({'d': a?.metin('d') ?? '', 'k': a?.metin('k') ?? '', 's': itmeSahibi, 'l': l}));
      _sonImza = imza;
      await _d.ayar.setBool('itmePlani', l.isNotEmpty);
    } catch (e) {
      debugPrint('Eş hatırlatmaları planlanamadı: $e');
    }
  }
}

/// Eşe gidecek haber: (kimlik, başlık, metin, açılacak sayfa). Haber değeri yoksa null.
(String, String, String, String)? haberMetni(Depo d, Kayit k, {DateTime? an}) {
  if (k.silindi || (an ?? DateTime.now()).millisecondsSinceEpoch - k.guncel > 12 * 3600000) return null;
  if (k.tur == 'mesaj' && k.yapan == d.benId) {
    final m = k.metin('metin');
    return (k.id, d.kimAdi(d.benId), m.isEmpty ? 'Fotoğraf gönderdi' : m, 'mesaj');
  }
  if (k.tur == 'gorev') {
    if (k.evet('bitti')) return k.metin('bitiren') == d.benId ? ('${k.id}-b', 'Görev tamamlandı', '${d.kimAdi(d.benId)}: ${k.metin('ad')}', 'aile') : null;
    if (k.yapan == d.benId && d.yeniler.contains(k.id)) return (k.id, 'Yeni görev', k.metin('ad'), 'aile');
  }
  return null;
}

/// Eşin telefonuna gidecek hatırlatmalar. Beslenme saati eşin kendi kayıtlarına bağlı
/// olduğundan buradan gönderilmez; günlük olanlar bir haftalık açılır.
List<Hatirlatma> itilecekler(Depo d, DateTime an, {bool planKapali = false}) {
  final l = <Hatirlatma>[];
  for (final h in yaklasanlar(d, an, beslenmeSaat: 0, planKapali: planKapali)) {
    for (var g = 0; g < (h.gunluk ? 7 : 1); g++) {
      l.add(Hatirlatma(g == 0 ? h.anahtar : '${h.anahtar}-$g', DateTime(h.t.year, h.t.month, h.t.day + g, h.t.hour, h.t.minute), h.baslik, h.govde));
    }
  }
  return (l..sort((a, b) => a.t.compareTo(b.t))).take(40).toList();
}
