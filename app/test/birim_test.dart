import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bebegim_ve_biz/ekran/film.dart';
import 'package:bebegim_ve_biz/ekran/plan.dart' show destekOner;
import 'package:bebegim_ve_biz/servis/bildirim.dart';
import 'package:bebegim_ve_biz/servis/guncelleme.dart';
import 'package:bebegim_ve_biz/servis/icerik.dart';
import 'package:bebegim_ve_biz/servis/itme.dart';
import 'package:bebegim_ve_biz/servis/pdf.dart';
import 'package:bebegim_ve_biz/servis/ses_komut.dart';
import 'package:bebegim_ve_biz/veri/depo.dart';
import 'package:bebegim_ve_biz/veri/kayit.dart';
import 'package:bebegim_ve_biz/veri/plan.dart';
import 'package:bebegim_ve_biz/veri/sabitler.dart';
import 'package:bebegim_ve_biz/veri/vt.dart';
import 'package:bebegim_ve_biz/veri/yardim.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<ProviderContainer> kap([List<Kayit> ilk = const []]) async {
  sqfliteFfiInit();
  SharedPreferences.setMockInitialValues({});
  final vt = await Vt.ac(fabrika: databaseFactoryFfiNoIsolate, yol: inMemoryDatabasePath);
  await vt.db.delete('kayit');
  if (ilk.isNotEmpty) await vt.yaz(ilk);
  final c = ProviderContainer(overrides: [vtProvider.overrideWithValue(vt), ayarProvider.overrideWithValue(await SharedPreferences.getInstance()), baslangicProvider.overrideWithValue(await vt.hepsi())]);
  addTearDown(() async {
    c.dispose();
    await vt.db.close();
  });
  return c;
}

void main() {
  setUpAll(() => initializeDateFormatting('tr'));
  test('aynı anda gelen iki indirme birbirini beklemeden bitmez', () async {
    final c = await kap();
    final d = c.read(depoProvider.notifier);
    const u = Kayit(id: 'es', tur: 'uye', veri: {'rol': 'baba'}, guncel: 5, kirli: false, yapan: 'es');
    unawaited(d.uzaktanUygula(const [u]));
    await d.uzaktanUygula(const [u]);
    expect(d.bul('uye', 'es'), isNotNull);
  });
  group('iPhone bildirimi', () {
    test('şifreleme RFC 8291 örneğiyle aynı sonucu verir', () {
      final c = itmeSifrele(utf8.encode('When I grow up, I want to be a watermelon'), 'BCVxsr7N_eNgVRqvHtD0zTZsEc6-VV-JvLexhqUzORcxaOzi6-AYWXvTBHm4bjyPjs7Vd8pZGH6SRpkNtoIAiw4', 'BTBZMqHH6r4Tts7J_aSIgg',
          tuz: b64Oku('DGv6ra1nlYgDCS1FRnbzlw'), gecici: 'yfWPiYE-n46HLnH0KqZOF1fJJU3MYrct3AELtAQ-oRw');
      expect(b64(c), 'DGv6ra1nlYgDCS1FRnbzlwAAEABBBP4z9KsN6nGRTbVYI_c7VJSPQTBtkgcy27mlmlMoZIIgDll6e3vCYLocInmYWAmS6TlzAC8wEqKK6PBru3jl7A_yl95bQpu6cVPTpK4Mqgkf1CXztLVBSt2Ks3oZwbuwXPXLWyouBWLVWGNWQexSgSxsj_Qulcy4a-fN');
    });
    test('hangi kayıtlar eşe haber verilir', () async {
      final c = await kap();
      final d = c.read(depoProvider.notifier);
      await d.kaydet('uye', {'rol': 'baba', 'ad': 'Hakan'}, id: d.benId);
      final m = await d.kaydet('mesaj', {'metin': 'Yoldayım'});
      expect(haberMetni(d, m), (m.id, 'Hakan', 'Yoldayım', 'mesaj'));
      expect(haberMetni(d, m, an: DateTime.now().add(const Duration(hours: 13))), isNull, reason: 'eski mesaj');
      final g = await d.kaydet('gorev', {'ad': 'Bez al'});
      expect(haberMetni(d, g)?.$2, 'Yeni görev');
      expect(haberMetni(d, await d.guncelle(g, {'bitti': true, 'bitiren': d.benId}))?.$2, 'Görev tamamlandı');
      expect(haberMetni(d, await d.guncelle(g, {'bitti': true, 'bitiren': 'es'})), isNull);
      const es = Kayit(id: 'x', tur: 'mesaj', veri: {'metin': 'a'}, guncel: 9999999999999, yapan: 'es');
      expect(haberMetni(d, es), isNull, reason: 'eşin kendi mesajı geri gönderilmez');
      expect(haberMetni(d, await d.kaydet('takip', {'tip': 'mama'})), isNull);
    });
    test('eşe giden hatırlatmalar: günlük bir hafta açılır, beslenme gönderilmez', () async {
      final c = await kap();
      final d = c.read(depoProvider.notifier);
      final an = DateTime(2026, 12, 27, 12);
      await d.ayar.setInt('beslenmeSaat', 3);
      await d.kaydet('takip', {'tip': 'mama', 't': an.millisecondsSinceEpoch});
      await d.kaydet('hatirlatma', {'ad': 'D vitamini', 'tekrar': 'gunluk', 't': DateTime(2026, 1, 1, 9).millisecondsSinceEpoch});
      await d.kaydet('randevu', {'ad': 'Kontrol', 't': an.add(const Duration(hours: 5)).millisecondsSinceEpoch});
      final l = itilecekler(d, an);
      expect(l.where((h) => h.baslik == 'D vitamini').map((h) => h.t.day), [28, 29, 30, 31, 1, 2, 3]);
      expect(l.where((h) => h.baslik == 'Randevuya 2 saat kaldı'), hasLength(1));
      expect(l.any((h) => h.anahtar == 'beslenme'), isFalse);
    });
  });
  group('yaş ve tarih', () {
    test('gün, ay ve yıl', () {
      final d = DateTime(2026, 1, 31);
      expect(yasMetni(d, DateTime(2026, 1, 31)), 'Bugün doğdu');
      expect(yasMetni(d, DateTime(2026, 3, 4)), '32 günlük');
      expect(yasMetni(d, DateTime(2026, 4, 30)), '3 aylık');
      expect(yasMetni(d, DateTime(2026, 5, 3)), '3 ay 3 günlük');
      expect(yasMetni(d, DateTime(2028, 1, 31)), '2 yaşında');
      expect(yasMetni(d, DateTime(2025, 12, 1)), 'Henüz doğmadı');
    });
    test('ay ekleme ay sonunu taşırmaz', () {
      expect(ayEkle(DateTime(2026, 12, 31), 2), DateTime(2027, 2, 28));
      expect(ayEkle(DateTime(2026, 5, 15), 156), DateTime(2039, 5, 15));
    });
    test('süre ve sayı biçimi', () {
      expect(sureMetni(const Duration(minutes: 260)), '4 sa 20 dk');
      expect(ondalikMetin(6.1), '6,1');
      expect(ondalikMetin(62), '62');
      expect(ondalikOku('6,15'), 6.15);
    });
  });

  group('sesli kayıt', () {
    final an = DateTime(2026, 12, 26, 15, 0);
    Komut c(String s) => komutCoz(s, simdi: an)!;
    test('mama, miktar ve göreli zaman', () {
      final k = c('Yarım saat önce 120 ml mama içti');
      expect(k.tip, 'mama');
      expect(k.ek['miktar'], 120);
      expect(k.t, DateTime(2026, 12, 26, 14, 30));
      expect(c('iki saat önce yüz yirmi mililitre mama içti').ek['miktar'], 120);
      expect(c('iki saat önce yüz yirmi mililitre mama içti').t, DateTime(2026, 12, 26, 13));
      expect(c('bir buçuk saat önce mama içti').t, DateTime(2026, 12, 26, 13, 30));
      expect(c('1 saat 15 dakika önce bezini değiştirdim').t, DateTime(2026, 12, 26, 13, 45));
    });
    test('emzirme süresi ve taraf', () {
      final k = c('Sol memeden on beş dakika emdi');
      expect([k.tip, k.ek['taraf'], k.ek['sure'], k.t], ['anne_sutu', 'sol', 15, an]);
      expect(c('sağdan emzirdim').ek['taraf'], 'sag');
    });
    test('saat söylenince en yakın geçmiş zaman seçilir', () {
      expect(c('saat 10.30 da banyo yaptı').t, DateTime(2026, 12, 26, 10, 30));
      expect(c('saat iki buçukta uyudu').t, DateTime(2026, 12, 26, 14, 30));
      expect(c('saat 23 te uyudu').t, DateTime(2026, 12, 25, 23));
    });
    test('uyku, bez ve diğerleri', () {
      expect(c('Şimdi uyudu').tip, 'uyku');
      expect(c('Bebek uyandı').uyandi, true);
      expect(c('Bezini değiştirdim, kaka yapmış').ek['alt'], 'kaka');
      expect(c('ALTINI DEĞİŞTİRDİM').tip, 'bez');
      expect(c('D vitamini damlasını verdim').tip, 'ilac');
      expect(komutCoz('bugün hava çok güzel', simdi: an), isNull);
    });
  });

  group('depo ve eşitleme', () {
    test('kayıt, güncelleme, silme ve geri alma', () async {
      final c = await kap();
      final d = c.read(depoProvider.notifier);
      final k = await d.kaydet('gorev', {'ad': 'Deneme'});
      final g = await d.guncelle(k, {'bitti': true});
      expect(g.guncel, greaterThan(k.guncel));
      expect(d.liste('gorev').single.evet('bitti'), true);
      await d.sil(g);
      expect(d.liste('gorev'), isEmpty);
      await d.geriAl(g);
      expect(d.liste('gorev').length, 1);
      expect((await c.read(vtProvider).kirliler()).length, 1);
    });
    test('çakışmada son değişiklik kazanır', () async {
      final c = await kap();
      final d = c.read(depoProvider.notifier);
      final k = await d.kaydet('gorev', {'ad': 'Yerel'});
      Kayit u(int g, String ad, {bool sil = false}) => Kayit(id: k.id, tur: 'gorev', veri: {'ad': ad}, guncel: g, silindi: sil, kirli: false);
      await d.uzaktanUygula([u(k.guncel - 5000, 'Eski')]);
      expect(d.liste('gorev').single.metin('ad'), 'Yerel');
      expect((await c.read(vtProvider).kirliler()).length, 1, reason: 'gönderilmeyi beklemeli');
      await d.uzaktanUygula([u(k.guncel + 5000, 'Yeni')]);
      expect(d.liste('gorev').single.metin('ad'), 'Yeni');
      expect(await c.read(vtProvider).kirliler(), isEmpty);
      await d.uzaktanUygula([u(k.guncel + 9000, 'Yeni', sil: true)]);
      expect(d.liste('gorev'), isEmpty);
    });
    test('gönderilirken değişen kayıt yeniden gönderilir', () async {
      final c = await kap();
      final d = c.read(depoProvider.notifier);
      final k = await d.kaydet('not', {'metin': 'a'});
      final giden = await c.read(vtProvider).kirliler();
      await d.guncelle(k, {'metin': 'b'});
      await c.read(vtProvider).temizle(giden);
      expect((await c.read(vtProvider).kirliler()).single.metin('metin'), 'b');
    });
    test('uygulama yeniden açılınca veriler yerinde', () async {
      final c = await kap([const Kayit(id: 'bebek', tur: 'profil', veri: {'ad': 'Efe'}, guncel: 1)]);
      expect(c.read(depoProvider), 0);
      expect(c.read(depoProvider.notifier).bebek!.metin('ad'), 'Efe');
    });
  });

  test('gün özeti gece yarısını aşan uykuyu böler', () {
    Kayit k(String tip, DateTime t, {DateTime? b, int? ml}) => Kayit(id: '$tip$t', tur: 'takip', veri: {'tip': tip, 't': t.millisecondsSinceEpoch, if (b != null) 'bitis': b.millisecondsSinceEpoch, if (ml != null) 'miktar': ml}, guncel: 1);
    final o = GunOzeti.hesapla([
      k('uyku', DateTime(2026, 12, 25, 22), b: DateTime(2026, 12, 26, 3)),
      k('uyku', DateTime(2026, 12, 26, 13)),
      k('mama', DateTime(2026, 12, 26, 8), ml: 90),
      k('anne_sutu', DateTime(2026, 12, 26, 11)),
      k('bez', DateTime(2026, 12, 25, 23)),
    ], DateTime(2026, 12, 26), DateTime(2026, 12, 27), simdi: DateTime(2026, 12, 26, 14));
    expect(o.uyku, const Duration(hours: 4));
    expect([o.beslenme, o.ml, o.bez], [2, 90, 0]);
  });

  test('tahmini tarih geçse de doğum kendiliğinden onaylanmaz', () async {
    final c = await kap([Kayit(id: 'bebek', tur: 'profil', veri: {'dogdu': false, 'tahmini': DateTime(2020).millisecondsSinceEpoch}, guncel: 1)]);
    c.read(depoProvider);
    expect(c.read(depoProvider.notifier).dogdu, false);
    expect(c.read(depoProvider.notifier).dogum, isNull);
  });

  test('aşı ve randevu hatırlatmaları', () async {
    final an = DateTime(2026, 12, 26, 12);
    final c = await kap([
      Kayit(id: 'bebek', tur: 'profil', veri: {'dogdu': true, 'dogum': DateTime(2026, 11, 24).millisecondsSinceEpoch}, guncel: 1),
      Kayit(id: 'r', tur: 'randevu', veri: {'ad': 'Kontrol', 't': DateTime(2026, 12, 27, 9).millisecondsSinceEpoch}, guncel: 1),
      Kayit(id: 'h', tur: 'hatirlatma', veri: {'ad': 'Damla', 'tekrar': 'gunluk', 't': DateTime(2026, 1, 1, 9).millisecondsSinceEpoch}, guncel: 1),
    ]);
    c.read(depoProvider);
    final l = yaklasanlar(c.read(depoProvider.notifier), an);
    expect(l.map((h) => h.anahtar), containsAll(['asi-a2', 'r-s', 'h']));
    expect(l.any((h) => h.anahtar == 'r-g'), false, reason: 'bir gün öncesi geçti');
    expect(l.firstWhere((h) => h.anahtar == 'asi-a2').t, DateTime(2027, 1, 21, 10));
    expect(l.firstWhere((h) => h.anahtar == 'h').t, DateTime(2026, 12, 27, 9));
  });

  group('doğum sonrası rehber', () {
    final dogum = DateTime(2026, 12, 1);
    Kayit bebek() => Kayit(id: 'bebek', tur: 'profil', veri: {'dogdu': true, 'dogum': dogum.millisecondsSinceEpoch}, guncel: 1);

    test('adımlar geçerli: kaynaklı, sıralı ve tekil', () {
      expect(dogumPlani.map((p) => p.id).toSet().length, dogumPlani.length);
      for (final p in dogumPlani) {
        expect(p.son, greaterThanOrEqualTo(p.ilk), reason: p.id);
        expect(Uri.parse(p.url).scheme, 'https', reason: p.id);
        expect(planGruplari.containsKey(p.grup), true, reason: p.id);
      }
    });
    test('güne göre doğru adımlar gelir', () async {
      final c = await kap([bebek()]);
      c.read(depoProvider);
      final d = c.read(depoProvider.notifier);
      List<String> g(int n) => [for (final p in bugunkuPlan(d, n)) p.id];
      expect(g(3), containsAll(['topuk', 'hafta1', 'nufus', 'isitme', 'dvit', 'anne1']));
      expect(g(3).first, 'anne1', reason: 'süresi en yakın dolan başta');
      expect(g(15), containsAll(['gun15', 'anne2', 'nufus']));
      expect(g(31), isNot(contains('nufus')));
      expect(g(35), containsAll(['gun41', 'anne3', 'kalca']));
      expect(g(185), containsAll(['gida', 'ay6']));
      expect(g(5000), isEmpty);
    });
    test('yapıldı işareti listeden ve bildirimden çıkarır', () async {
      final c = await kap([bebek()]);
      c.read(depoProvider);
      final d = c.read(depoProvider.notifier);
      final an = DateTime(2026, 12, 2, 8);
      List<String> h() => [for (final x in yaklasanlar(d, an)) x.anahtar];
      expect(h(), containsAll(['plan-topuk', 'plan-nufus', 'plans-nufus', 'plan-ay2']));
      expect(yaklasanlar(d, an).firstWhere((x) => x.anahtar == 'plan-topuk').t, DateTime(2026, 12, 4, 10));
      expect(yaklasanlar(d, an).firstWhere((x) => x.anahtar == 'plans-nufus').t, DateTime(2026, 12, 26, 10));
      await d.kaydet('plan', {'yapildi': true, 't': an.millisecondsSinceEpoch}, id: 'plan_nufus');
      expect(h().where((x) => x.contains('nufus')), isEmpty);
      expect(planDurumu(dogumPlani.firstWhere((p) => p.id == 'nufus'), 3, planYapildi(d, dogumPlani.firstWhere((p) => p.id == 'nufus'))), PlanDurum.yapildi);
      await d.ayar.setBool('planKapali', true);
      expect(h().where((x) => x.startsWith('plan')), isEmpty);
    });
    test('doğumdan önce rehber bildirimi yok', () async {
      final c = await kap([const Kayit(id: 'bebek', tur: 'profil', veri: {'dogdu': false}, guncel: 1)]);
      c.read(depoProvider);
      expect(yaklasanlar(c.read(depoProvider.notifier), DateTime(2026, 12, 2)), isEmpty);
    });
    test('her yaş için günün önerisi var', () {
      for (var ay = 0; ay < 60; ay++) {
        expect(gununOnerisi(ay, ay * 30), isNotEmpty);
      }
    });
  });

  test('ateş yorumu yaşa göre değişir', () {
    expect(atesYorumu(38, 1).$1, AtesDurum.acil);
    expect(atesYorumu(37.9, 1).$1, AtesDurum.normal);
    expect(atesYorumu(38.5, 4).$1, AtesDurum.dikkat);
    expect(atesYorumu(39, 5).$1, AtesDurum.acil);
    expect(atesYorumu(39, 12).$1, AtesDurum.dikkat);
    expect(atesYorumu(35.9, 12).$1, AtesDurum.acil);
  });

  test('anneye destek önerisi üç zor günde çıkar', () {
    final an = DateTime(2026, 12, 26, 12);
    Kayit k(int gun, int ruh) => Kayit(id: '$gun', tur: 'anne', veri: {'ruh': ruh, 't': an.subtract(Duration(days: gun)).millisecondsSinceEpoch}, guncel: 1);
    expect(destekOner([k(1, 2), k(2, 1)], an), false);
    expect(destekOner([k(1, 2), k(2, 1), k(5, 2)], an), true);
    expect(destekOner([k(1, 2), k(2, 1), k(20, 1)], an), false);
  });

  test('doktor özeti PDF olarak üretilir', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final an = DateTime.now();
    int g(int n, [int s = 9]) => DateTime(an.year, an.month, an.day - n, s).millisecondsSinceEpoch;
    final c = await kap([
      Kayit(id: 'bebek', tur: 'profil', veri: {'ad': 'Çağrı Işıl', 'dogdu': true, 'dogum': g(80)}, guncel: 1),
      for (var i = 1; i < 6; i++) ...[
        Kayit(id: 'm$i', tur: 'takip', veri: {'tip': 'mama', 't': g(i), 'miktar': 90}, guncel: 1),
        Kayit(id: 'u$i', tur: 'takip', veri: {'tip': 'uyku', 't': g(i, 12), 'bitis': g(i, 14)}, guncel: 1),
      ],
      Kayit(id: 'o', tur: 'olcum', veri: {'t': g(3), 'kilo': 4.8, 'boy': 56.5}, guncel: 1),
      Kayit(id: 'a', tur: 'ates', veri: {'t': g(2), 'derece': 38.1}, guncel: 1),
      Kayit(id: 'a0', tur: 'asi', veri: {'t': g(80), 'yapildi': true}, guncel: 1),
      Kayit(id: 'n', tur: 'saglik_not', veri: {'t': g(2), 'ad': 'Pişik', 'metin': 'Krem sürüldü'}, guncel: 1),
    ]);
    c.read(depoProvider);
    final b = await ozetPdf(c.read(depoProvider.notifier), an, gun: 7, notlar: true, sorular: 'Gece kaç kez uyandırmalıyız?');
    expect(String.fromCharCodes(b.take(5)), '%PDF-');
    expect(b.length, greaterThan(8000));
    Directory('test/ekran').createSync(recursive: true);
    File('test/ekran/doktor_ozeti.pdf').writeAsBytesSync(b);
  });

  test('aşı takvimi 1 Eylül 2026 güncellemesini içerir', () {
    expect(asiTakvimi.firstWhere((a) => a.ay == 48).asilar, contains('Suçiçeği (2. doz)'));
    expect(asiTakvimi.map((a) => a.ay), [0, 2, 4, 6, 9, 12, 18, 24, 48, 156]);
  });

  group('uygulama içi güncelleme', () {
    test('sürüm karşılaştırma', () {
      expect(dahaYeni('1.0.12', '1.0.9'), true);
      expect(dahaYeni('1.0.9', '1.0.9'), false);
      expect(dahaYeni('bozuk', '1.0.9'), false);
    });
    test('özet bilgisi olmayan APK reddedilir', () {
      Map y({String? d, String b = 'Yenilikler'}) => {'tag_name': 'v1.0.5', 'body': b, 'assets': [{'name': 'BebegimVeBiz.apk', 'browser_download_url': 'https://x/a.apk', 'size': 5, 'digest': d}]};
      expect(surumOku(y()), isNull);
      expect(surumOku(y(d: 'sha256:${'a' * 64}'))!.no, '1.0.5');
      expect(surumOku(y(b: 'Yenilik\n---\n${'b' * 64}'))!.sha, 'b' * 64);
      expect(surumOku({'tag_name': 'v1', 'assets': []}), isNull);
    });
  });

  group('içerik kataloğu', () {
    final k = Katalog.oku(File('assets/icerik/katalog.json').readAsStringSync());
    test('bütün öğelerin dosyası ve kaynağı var', () {
      expect(k.ses.length, greaterThan(100));
      expect(k.video.length, greaterThan(85));
      expect({for (final x in [...k.ses.map((s) => s.id), ...k.video.map((v) => v.id)]) x}.length, k.ses.length + k.video.length, reason: 'kimlikler tekil olmalı');
      for (final s in k.ses) {
        expect(s.kaynak, isNotEmpty);
        expect(File(s.gomulu ? 'assets/ses/${s.id}.m4a' : '../icerik/ses/${s.id}.m4a').existsSync(), true, reason: s.id);
      }
      for (final v in k.video) {
        if (v.kat == 'uzun') {
          expect(v.url, contains('/medya/uzun/'));
          expect(v.boyut, greaterThan(500000));
          expect(v.dongu || v.sure > 400, true, reason: v.id);
        } else {
          final f = File('../icerik/video/${v.id}.mp4');
          expect(f.existsSync() && f.lengthSync() > 300000, true, reason: '${v.id} bozuk ya da yok');
        }
        expect(File('assets/kapak/${v.id}.jpg').existsSync(), true, reason: v.id);
        expect(v.ay, greaterThanOrEqualTo(24));
      }
      for (final r in k.rehber) {
        expect(r.kaynak, isNotEmpty);
        for (final (_, u) in r.kaynak) {
          expect(Uri.parse(u).scheme, 'https');
        }
      }
    });
    test('eski çevrimiçi katalog yeni paketi ezmez', () {
      final eski = Katalog(k.ses, k.video, k.rehber, surum: k.surum - 1), yeni = Katalog(k.ses, k.video.take(3).toList(), k.rehber, surum: k.surum + 1);
      expect(eski.guncelMi(k), false);
      expect(yeni.guncelMi(k), true);
      expect(k.guncelMi(k), true);
      expect(Katalog(k.ses, const [], k.rehber, surum: 99).guncelMi(k), false);
    });
    test('yayındaki katalog paketle aynı biçimde', () => expect(jsonDecode(File('../icerik/katalog.json').readAsStringSync()), isA<Map>()));
  });

  test('film seçimi ilkleri korur ve yıla yayılır', () {
    final d = DateTime(2026, 1, 1);
    final l = [for (var i = 0; i < 200; i++) Kayit(id: '$i', tur: 'ani', veri: {'foto': 'f$i', 'ilk': i == 77 ? 'dis' : 'genel', 't': d.add(Duration(days: i * 2)).millisecondsSinceEpoch}, guncel: i)];
    final s = otomatikSec(l, d);
    expect(s.length, 40);
    expect(s.any((x) => x.id == '77'), true);
    expect(s.last.t.isAfter(DateTime(2026, 12)), true);
    expect(s.every((x) => !x.t.isAfter(DateTime(2027, 1, 15))), true);
  });
}
