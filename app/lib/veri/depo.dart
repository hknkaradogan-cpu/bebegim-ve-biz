import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import 'kayit.dart';
import 'vt.dart';

/// main() içinde gerçek nesnelerle değiştirilir.
final vtProvider = Provider<Vt>((_) => throw UnimplementedError());
final ayarProvider = Provider<SharedPreferences>((_) => throw UnimplementedError());
final baslangicProvider = Provider<List<Kayit>>((_) => const []);

final depoProvider = NotifierProvider<Depo, int>(Depo.new);

/// Bellekteki kayıtlar. Durum bir sürüm sayacıdır; her değişiklikte artar.
class Depo extends Notifier<int> {
  final Map<String, Map<String, Kayit>> _b = {};
  void Function()? degisti;

  /// Bu oturumda burada oluşturulan kayıtlar (düzenlenenler değil).
  final Set<String> yeniler = {};

  /// Aile değiştirilirken kurulum ekranına dönülmesini engeller.
  bool geciste = false;

  Vt get _vt => ref.read(vtProvider);
  SharedPreferences get ayar => ref.read(ayarProvider);

  @override
  int build() {
    _b.clear();
    for (final k in ref.read(baslangicProvider)) {
      _koy(k);
    }
    return 0;
  }

  void _koy(Kayit k) {
    if (k.silindi) {
      _b[k.tur]?.remove(k.id);
    } else {
      (_b[k.tur] ??= {})[k.id] = k;
    }
  }

  /// Bu telefondaki ebeveynin kalıcı kimliği.
  String get benId {
    var id = ayar.getString('benId');
    if (id == null) {
      id = const Uuid().v4();
      ayar.setString('benId', id);
    }
    return id;
  }

  void tazele() => state++;

  /// Yeni telefonda, ailedeki mevcut ebeveyn profilini bu telefona bağlar.
  Future<void> kimlikSec(String id) async {
    await ayar.setString('benId', id);
    state++;
  }

  Kayit? get ben => bul('uye', benId);
  Kayit? get bebek => bul('profil', 'bebek');
  bool get kurulu => bebek != null && ben != null;
  Kayit? get es {
    for (final u in liste('uye')) {
      if (u.id != benId) return u;
    }
    return null;
  }

  String kimAdi(String id) {
    final u = bul('uye', id);
    if (u == null) return '';
    final ad = u.metin('ad');
    return ad.isNotEmpty ? ad : (u.metin('rol') == 'baba' ? 'Baba' : 'Anne');
  }

  Kayit? bul(String tur, String id) => _b[tur]?[id];

  /// En yeni kayıt başta.
  List<Kayit> liste(String tur) => (_b[tur]?.values.toList() ?? [])..sort((a, b) => b.t.compareTo(a.t));

  Future<Kayit> kaydet(String tur, Map<String, dynamic> veri, {String? id}) async {
    final eski = id == null ? null : bul(tur, id);
    var an = DateTime.now().millisecondsSinceEpoch;
    final yeni = eski == null;
    if (eski != null && an <= eski.guncel) an = eski.guncel + 1;
    final k = Kayit(
      id: id ?? const Uuid().v4(),
      tur: tur,
      veri: {...veri}..removeWhere((_, v) => v == null),
      guncel: an,
      yapan: eski?.yapan ?? benId,
    );
    if (yeni) yeniler.add(k.id);
    _koy(k);
    state++;
    await _vt.yaz([k]);
    degisti?.call();
    return k;
  }

  Future<Kayit> guncelle(Kayit k, Map<String, dynamic> fark) => kaydet(k.tur, {...k.veri, ...fark}, id: k.id);

  Future<void> sil(Kayit k) async {
    var an = DateTime.now().millisecondsSinceEpoch;
    if (an <= k.guncel) an = k.guncel + 1;
    final s = Kayit(id: k.id, tur: k.tur, veri: k.veri, guncel: an, silindi: true, yapan: k.yapan);
    _koy(s);
    state++;
    await _vt.yaz([s]);
    degisti?.call();
  }

  /// Silinen kaydı geri getirir.
  Future<void> geriAl(Kayit k) => kaydet(k.tur, k.veri, id: k.id);

  /// Buluttan gelen kayıtları çakışma kuralına göre uygular; uygulananları döndürür.
  /// Çağrılar sıraya girer: ilk indirme ile canlı dinleme aynı kayıtları birlikte getirebilir.
  Future<List<Kayit>> uzaktanUygula(List<Kayit> uzak) {
    final s = _sira.then((_) => _uygula(uzak));
    _sira = s.then((_) {}, onError: (_) {});
    return s;
  }

  Future<void> _sira = Future.value();

  Future<List<Kayit>> _uygula(List<Kayit> uzak) async {
    final yaz = <Kayit>[];
    for (final u in uzak) {
      final yerel = await _vt.bul(u.id);
      if (yerel != null && !yerel.kirli && yerel.guncel == u.guncel) continue;
      if (uzakKazanir(yerel, u)) yaz.add(u);
    }
    if (yaz.isEmpty) return yaz;
    await _vt.yaz(yaz);
    for (final k in yaz) {
      _koy(k);
    }
    state++;
    return yaz;
  }

  Future<void> bosalt() async {
    await _vt.bosalt();
    _b.clear();
    state++;
  }

  // ---- hesaplar
  DateTime? get dogum => bebek?.evet('dogdu') == true ? bebek!.zaman('dogum') : null;
  bool get dogdu => bebek?.evet('dogdu') == true;

  Kayit? get suruyorUyku {
    for (final k in liste('takip')) {
      if (k.metin('tip') == 'uyku' && k.veri['bitis'] == null) {
        return DateTime.now().difference(k.t).inHours < 18 ? k : null;
      }
    }
    return null;
  }

  Kayit? sonTakip(Set<String> tipler) {
    for (final k in liste('takip')) {
      if (tipler.contains(k.metin('tip'))) return k;
    }
    return null;
  }

  GunOzeti ozet(DateTime bas, DateTime bit) => GunOzeti.hesapla(liste('takip'), bas, bit);
}

class GunOzeti {
  int beslenme = 0, bez = 0, bakim = 0, ml = 0;
  Duration uyku = Duration.zero;

  static GunOzeti hesapla(List<Kayit> takip, DateTime bas, DateTime bit, {DateTime? simdi}) {
    final o = GunOzeti();
    final an = simdi ?? DateTime.now();
    for (final k in takip) {
      final tip = k.metin('tip');
      if (tip == 'uyku') {
        var son = k.zaman('bitis');
        if (son == null) {
          if (an.difference(k.t).inHours >= 18) continue;
          son = an;
        }
        final a = k.t.isAfter(bas) ? k.t : bas;
        final b = son.isBefore(bit) ? son : bit;
        if (b.isAfter(a)) o.uyku += b.difference(a);
        continue;
      }
      if (k.t.isBefore(bas) || !k.t.isBefore(bit)) continue;
      if (beslenmeTipleri.contains(tip)) {
        o.beslenme++;
        o.ml += k.sayi('miktar') ?? 0;
      } else if (tip == 'bez') {
        o.bez++;
      } else {
        o.bakim++;
      }
    }
    return o;
  }
}

const beslenmeTipleri = {'anne_sutu', 'mama', 'ek_gida'};
