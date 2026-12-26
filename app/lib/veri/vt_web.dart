import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:idb_shim/idb_browser.dart';
import 'package:sqflite/sqflite.dart' as sq show Database;

import 'kayit.dart';
import 'vt.dart';

/// Tarayıcının kalıcı deposu (IndexedDB). Açılamazsa uygulama bellekte çalışır, kayıtlar bulutta kalır.
class WebDepo {
  Database? _d;
  WebDepo._(this._d);

  static Future<Database> _baglan() => idbFactoryNative.open('bebegim', version: 1, onUpgradeNeeded: (e) {
        for (final a in const ['kayit', 'foto', 'dosya']) {
          e.database.createObjectStore(a);
        }
      });

  static Future<WebDepo> ac() async {
    try {
      return WebDepo._(await _baglan().timeout(const Duration(seconds: 8)));
    } catch (e) {
      debugPrint('IndexedDB açılamadı: $e');
      return WebDepo._(null);
    }
  }

  /// Safari arka planda bağlantıyı koparabilir; bir kez yeniden bağlanılır.
  Future<T?> _yap<T>(String ad, bool yaz, Future<T> Function(ObjectStore s) f) async {
    for (var i = 0; i < 2; i++) {
      final d = _d;
      if (d == null) return null;
      try {
        final t = d.transaction(ad, yaz ? idbModeReadWrite : idbModeReadOnly);
        final r = await f(t.objectStore(ad));
        await t.completed;
        return r;
      } catch (e) {
        if (i == 1) rethrow;
        _d = await _baglan();
      }
    }
    return null;
  }

  Future<List<String>> hepsi(String ad) async => await _yap(ad, false, (s) async => [for (final x in await s.getAll()) x as String]) ?? [];
  Future<void> yaz(String ad, Map<String, String> k) => _yap(ad, true, (s) async {
        for (final e in k.entries) {
          await s.put(e.value, e.key);
        }
      });
  Future<void> sil(String ad, String k) => _yap(ad, true, (s) => s.delete(k));
  Future<void> bosalt(String ad) => _yap(ad, true, (s) => s.clear());

  Future<List<String>> dosyalar() async => await _yap('dosya', false, (s) async => [for (final x in await s.getAllKeys()) x as String]) ?? [];
  Future<Uint8List?> dosyaOku(String y) async => await _yap('dosya', false, (s) => s.getObject(y)) as Uint8List?;
  Future<void> dosyaYaz(String y, Uint8List b) => _yap('dosya', true, (s) => s.put(b, y));
  Future<void> dosyaSil(String y) => sil('dosya', y);
}

/// [Vt] ile aynı işi yapar: kayıtlar bellekte, kalıcı kopyası IndexedDB'de.
class VtWeb implements Vt {
  final WebDepo _d;
  final Map<String, Kayit> _k = {};
  final Map<String, String> _f = {};
  VtWeb._(this._d);

  static Future<VtWeb> ac(WebDepo d) async {
    final v = VtWeb._(d);
    for (final s in await d.hepsi('kayit')) {
      final k = Kayit.satirdan(Map<String, Object?>.from(jsonDecode(s) as Map));
      v._k[k.id] = k;
    }
    for (final s in await d.hepsi('foto')) {
      final j = jsonDecode(s) as List;
      v._f[j[0] as String] = j[1] as String;
    }
    return v;
  }

  @override
  sq.Database get db => throw UnsupportedError('Tarayıcıda SQLite yok');

  @override
  Future<List<Kayit>> hepsi() async => [for (final k in _k.values) if (!k.silindi) k];
  @override
  Future<List<Kayit>> kirliler() async => _k.values.where((k) => k.kirli).take(400).toList();
  @override
  Future<Kayit?> bul(String id) async => _k[id];

  @override
  Future<void> yaz(Iterable<Kayit> k) async {
    final l = k.toList();
    for (final x in l) {
      _k[x.id] = x;
    }
    if (l.isNotEmpty) await _d.yaz('kayit', {for (final x in l) x.id: jsonEncode(x.satir())});
  }

  Kayit _isaret(Kayit x, bool kirli) => Kayit(id: x.id, tur: x.tur, veri: x.veri, guncel: x.guncel, silindi: x.silindi, kirli: kirli, yapan: x.yapan);

  @override
  Future<void> temizle(Iterable<Kayit> k) => yaz([for (final x in k) if (_k[x.id]?.guncel == x.guncel) _isaret(_k[x.id]!, false)]);
  @override
  Future<void> hepsiniKirlet() => yaz([for (final x in _k.values.toList()) _isaret(x, true)]);

  @override
  Future<void> bosalt() async {
    _k.clear();
    _f.clear();
    await _d.bosalt('kayit');
    await _d.bosalt('foto');
  }

  @override
  Future<void> fotoIslem(String id, String islem) {
    _f[id] = islem;
    return _d.yaz('foto', {id: jsonEncode([id, islem])});
  }

  @override
  Future<Map<String, String>> fotoIslemler() async => {..._f};
  @override
  Future<void> fotoBitti(String id) {
    _f.remove(id);
    return _d.sil('foto', id);
  }
}
