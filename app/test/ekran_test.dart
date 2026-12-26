import 'dart:io';

import 'package:bebegim_ve_biz/ekran/anilar.dart';
import 'package:bebegim_ve_biz/ekran/araclar.dart';
import 'package:bebegim_ve_biz/ekran/aile.dart';
import 'package:bebegim_ve_biz/ekran/ayarlar.dart';
import 'package:bebegim_ve_biz/ekran/gelisim.dart';
import 'package:bebegim_ve_biz/ekran/hesap.dart';
import 'package:bebegim_ve_biz/ekran/kendi_ninnim.dart';
import 'package:bebegim_ve_biz/ekran/listeler.dart';
import 'package:bebegim_ve_biz/ekran/plan.dart';
import 'package:bebegim_ve_biz/ekran/videolar.dart';
import 'package:bebegim_ve_biz/servis/foto.dart';
import 'package:bebegim_ve_biz/servis/icerik.dart';
import 'package:bebegim_ve_biz/uygulama.dart';
import 'package:bebegim_ve_biz/veri/depo.dart';
import 'package:bebegim_ve_biz/veri/kayit.dart';
import 'package:bebegim_ve_biz/veri/vt.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<void> yazi(String ad, List<String> yol) async {
  final l = FontLoader(ad);
  for (final y in yol) {
    l.addFont(rootBundle.load(y));
  }
  await l.load();
}

int _n = 0;
Kayit k(String tur, Map<String, dynamic> v, {String? id, String yapan = 'ben'}) => Kayit(id: id ?? 'k${_n++}', tur: tur, veri: v, guncel: 1000 + _n, yapan: yapan);

/// Yalnızca test verisi; uygulamaya eklenmez.
List<Kayit> ornek({bool dogdu = true}) {
  final an = DateTime.now();
  int o(int dk) => an.subtract(Duration(minutes: dk)).millisecondsSinceEpoch;
  int g(int gun, [int s = 9]) => DateTime(an.year, an.month, an.day + gun, s).millisecondsSinceEpoch;
  return [
    k('profil', {'ad': 'Deneme', 'dogdu': dogdu, dogdu ? 'dogum' : 'tahmini': g(dogdu ? -122 : 46), 'avatar': 'bebek'}, id: 'bebek'),
    k('uye', {'rol': 'anne', 'ad': 'Ayşe', 'avatar': 'anne'}, id: 'ben'),
    if (dogdu) ...[
      k('uye', {'rol': 'baba', 'ad': 'Mehmet', 'avatar': 'baba'}, id: 'es'),
      k('takip', {'tip': 'mama', 't': o(65), 'miktar': 120}),
      k('takip', {'tip': 'bez', 't': o(80), 'alt': 'ikisi'}, yapan: 'es'),
      k('takip', {'tip': 'uyku', 't': o(230), 'bitis': o(130)}),
      k('takip', {'tip': 'anne_sutu', 't': o(250), 'taraf': 'sol', 'sure': 15}),
      k('takip', {'tip': 'banyo', 't': o(1500)}, yapan: 'es'),
      for (var i = 1; i < 14; i++) ...[
        for (final s in const [2, 6, 9, 13, 17, 21]) k('takip', {'tip': s % 2 == 0 ? 'mama' : 'anne_sutu', 't': g(-i, s), if (s % 2 == 0) 'miktar': 110}),
        k('takip', {'tip': 'uyku', 't': g(-i, 10), 'bitis': g(-i, 12)}),
        k('takip', {'tip': 'uyku', 't': g(-i, 22), 'bitis': g(-i + 1, 5 - i % 3)}),
        for (final s in const [3, 9, 14, 19]) k('takip', {'tip': 'bez', 't': g(-i, s)}),
      ],
      k('sut', {'ml': 90, 'yer': 'dolap', 't': o(600)}),
      k('sut', {'ml': 120, 'yer': 'buzluk', 't': g(-20)}),
      k('sut', {'ml': 60, 'yer': 'oda', 't': o(400)}),
      k('ates', {'derece': 37.2, 't': o(700)}),
      k('ates', {'derece': 38.3, 't': o(2900)}),
      k('gida', {'ad': 'Yoğurt', 'tepki': 'sevdi', 't': g(-3)}),
      k('gida', {'ad': 'Yumurta', 'tepki': 'dokundu', 't': g(-9), 'not': 'Yanağı kızardı'}),
      k('anne', {'ruh': 2, 'su': 5, 't': o(1500)}),
      k('anne', {'ruh': 1, 't': o(3000)}),
      k('anne', {'ruh': 2, 't': o(4500)}),
      k('plan', {'yapildi': true, 't': g(-110), 'kim': 'ben'}, id: 'plan_nufus'),
      for (var i = 0; i < 5; i++) k('olcum', {'t': g(-120 + i * 29), 'kilo': 3.4 + i * .85, 'boy': 50 + i * 3.1, 'bas': 35 + i * 1.5}),
      k('mesaj', {'metin': 'Mama bitmek üzere, gelirken alır mısın?', 't': o(40)}),
      k('mesaj', {'metin': 'Tamam, yarım saate evdeyim.', 't': o(35)}, yapan: 'es'),
      k('ani', {'ilk': 'gulus', 'ad': 'İlk gülüş', 'metin': 'Sabah uyanınca bize güldü.', 't': g(-60)}),
      k('asi', {'yapildi': true, 't': g(-122)}, id: 'a0'),
      k('asi', {'yapildi': true, 't': g(-61)}, id: 'a2'),
    ],
    k('gorev', {'ad': 'Eczaneye uğra', 't': o(10), 'kim': 'ben', 'son': g(1)}),
    k('gorev', {'ad': 'Oto koltuğunu tak', 't': o(20), 'bitti': true, 'bitiren': 'ben'}),
    k('alisveris', {'ad': 'Islak pamuk', 't': o(10)}),
    k('randevu', {'ad': '4. ay kontrolü', 't': g(3, 14), 'yer': 'Aile Sağlığı Merkezi'}),
  ];
}

void main() {
  late Directory gecici;
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await initializeDateFormatting('tr');
    await yazi('Baloo', ['assets/yazi/Baloo2_600SemiBold.ttf', 'assets/yazi/Baloo2_700Bold.ttf']);
    await yazi('Nunito', ['assets/yazi/Nunito_500Medium.ttf', 'assets/yazi/Nunito_700Bold.ttf']);
    await yazi('MaterialIcons', ['fonts/MaterialIcons-Regular.otf']);
    sqfliteFfiInit();
    gecici = Directory.systemTemp.createTempSync('bebegim');
    PackageInfo.setMockInitialValues(appName: 'Bebeğim ve Biz', packageName: 'com.bebegimvebiz.app', version: '1.0.1', buildNumber: '1', buildSignature: '');
  });

  Future<ProviderContainer> ac(WidgetTester t, List<Kayit> v, {String ilk = '/', Size boy = const Size(390, 844)}) async {
    t.view.physicalSize = boy * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({'benId': 'ben'});
    final c = (await t.runAsync(() async {
      final vt = await Vt.ac(fabrika: databaseFactoryFfiNoIsolate, yol: inMemoryDatabasePath);
      final c = ProviderContainer(overrides: [vtProvider.overrideWithValue(vt), ayarProvider.overrideWithValue(await SharedPreferences.getInstance()), klasorProvider.overrideWithValue(gecici), baslangicProvider.overrideWithValue(v)]);
      return c;
    }))!;
    addTearDown(c.dispose);
    await t.pumpWidget(UncontrolledProviderScope(container: c, child: Uygulama(ilk: ilk)));
    for (var i = 0; i < 4; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
      await t.pump(const Duration(milliseconds: 120));
    }
    return c;
  }

  Future<void> cek(WidgetTester t, String ad) async {
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 120));
    }
    await t.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e, onError: (_, _) {});
      }
      await Future<void>.delayed(const Duration(milliseconds: 60));
    });
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 120));
    }
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('ekran/$ad.png'));
  }

  for (final (yol, ad) in const [('/', 'ana'), ('/takip', 'takip'), ('/videolar', 'ninniler'), ('/aile', 'aile'), ('/gelisim', 'gelisim')]) {
    testWidgets('$ad sekmesi', (t) async {
      await ac(t, ornek(), ilk: yol);
      await cek(t, ad);
      if (ad == 'ana' || ad == 'gelisim') {
        await t.drag(find.byType(Scrollable).first, const Offset(0, -620));
        await cek(t, '${ad}_alt');
      }
      if (ad == 'ninniler') {
        await t.drag(find.byType(ListView).last, const Offset(0, -420));
        await cek(t, 'ninniler_alt');
      }
      if (ad == 'ninniler') {
        for (final (s, d) in const [('Çocuk videoları', 'videolar'), ('Rehberler', 'rehberler'), ('Favoriler', 'favoriler')]) {
          await t.ensureVisible(find.text(s));
          await t.pump(const Duration(milliseconds: 400));
          await t.tap(find.text(s));
          await cek(t, d);
        }
      }
    });
  }

  testWidgets('doğum öncesi ana sayfa', (t) async {
    await ac(t, ornek(dogdu: false));
    expect(find.text('gün kaldı'), findsOneWidget);
    await cek(t, 'ana_gebelik');
    Navigator.of(t.element(find.byType(NavigationBar)), rootNavigator: true).push(MaterialPageRoute<void>(builder: (_) => const PlanEkrani()));
    await t.pump(const Duration(seconds: 1));
    await cek(t, 'plan_onizleme');
  });

  testWidgets('kurulum üç adımda biter', (t) async {
    final c = await ac(t, []);
    await cek(t, 'kurulum1');
    await t.tap(find.text('Başlayalım'));
    await t.pumpAndSettle();
    await t.tap(find.text('Baba'));
    await cek(t, 'kurulum2');
    await t.tap(find.text('Devam'));
    await t.pumpAndSettle();
    await t.tap(find.text('Doğdu'));
    await t.pumpAndSettle();
    await cek(t, 'kurulum3');
    await t.tap(find.text('Doğum tarihi'));
    await t.pumpAndSettle();
    await t.tap(find.text('Tamam'));
    await t.pumpAndSettle();
    await t.runAsync(() async {
      await t.tap(find.text('Uygulamayı aç'));
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await t.pump(const Duration(seconds: 1));
    expect(c.read(depoProvider.notifier).kurulu, true);
    expect(c.read(depoProvider.notifier).ben!.metin('rol'), 'baba');
    expect(find.text('Bugün doğdu'), findsOneWidget);
  });

  testWidgets('rehberde “Yaptım” ortak kayda yazılır', (t) async {
    final c = await ac(t, ornek());
    final d = c.read(depoProvider.notifier);
    expect(find.text('Bugün ne yapmalı?'), findsOneWidget);
    await t.runAsync(() async {
      await t.tap(find.text('Yaptım').first);
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await t.pump(const Duration(milliseconds: 500));
    expect(d.liste('plan').where((x) => x.evet('yapildi')).length, 2);
    expect(find.text('Harika, tamamlandı!'), findsOneWidget);
  });

  testWidgets('emzirme sayacı süreyi doğru kaydeder', (t) async {
    final c = await ac(t, ornek());
    final a = c.read(ayarProvider);
    await t.runAsync(() async {
      await a.setString('emz_aktif', 'sol');
      await a.setInt('emz_bas', DateTime.now().subtract(const Duration(minutes: 9, seconds: 30)).millisecondsSinceEpoch);
      await a.setInt('emz_ilk', DateTime.now().subtract(const Duration(minutes: 9, seconds: 30)).millisecondsSinceEpoch);
    });
    Navigator.of(t.element(find.byType(NavigationBar)), rootNavigator: true).push(MaterialPageRoute<void>(builder: (_) => const EmzirmeEkrani()));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    await t.runAsync(() async {
      await t.tap(find.text('Bitir ve kaydet'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await t.pump(const Duration(seconds: 1));
    final k = c.read(depoProvider.notifier).liste('takip').firstWhere((x) => x.metin('taraf') == 'sol' && x.sayi('sure') == 10);
    expect(k.metin('tip'), 'anne_sutu');
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('tek dokunuşla bez kaydı', (t) async {
    final c = await ac(t, ornek());
    final d = c.read(depoProvider.notifier);
    final once = d.liste('takip').length;
    await t.runAsync(() async {
      await t.tap(find.text('Bez'));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await t.pump(const Duration(milliseconds: 500));
    expect(d.liste('takip').length, once + 1);
    expect(find.text('Bez kaydedildi.'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.text('Ayrıntı ekle'));
    await t.pumpAndSettle();
    await cek(t, 'kayit_paneli');
  });

  testWidgets('alt ekranlar taşmadan açılır', (t) async {
    final c = await ac(t, ornek());
    late Katalog kat;
    await t.runAsync(() async => kat = Katalog.oku(File('assets/icerik/katalog.json').readAsStringSync()));
    final ekranlar = <String, Widget>{
      'mesaj': const MesajEkrani(),
      'gorevler': const ListeEkrani('gorev'),
      'hatirlatma': const HatirlatmaEkrani(),
      'asi': const AsiEkrani(),
      'donum': const KilometreEkrani(),
      'randevu': const RandevuEkrani(),
      'belge': const BelgeEkrani(),
      'anilar': const AnilarEkrani(),
      'ayarlar': const AyarlarEkrani(),
      'gizlilik': const GizlilikEkrani(),
      'hesap': const HesapEkrani(),
      'rehber': RehberEkrani(kat.rehber[1]),
      'plan': const PlanEkrani(),
      'acil': const AcilEkrani(),
      'anne': const AnneEkrani(),
      'emzirme': const EmzirmeEkrani(),
      'sut': const SutEkrani(),
      'ates': const AtesEkrani(),
      'gida': const GidaEkrani(),
      'ozet': const OzetEkrani(),
      'doktor': const DoktorEkrani(),
      'lamba': const LambaEkrani(),
      'ninni_kayit': const NinniKayitEkrani(),
    };
    for (final e in ekranlar.entries) {
      final n = Navigator.of(t.element(find.byType(NavigationBar)), rootNavigator: true);
      n.push(MaterialPageRoute<void>(builder: (_) => e.value));
      for (var i = 0; i < 8; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      await cek(t, e.key);
      n.pop();
      for (var i = 0; i < 8; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
    }
    expect(c.read(depoProvider.notifier).liste('mesaj').length, 2);
  });

  for (final (ad, boy) in const [('küçük telefon', Size(320, 568)), ('geniş telefon', Size(430, 932))]) {
    for (final y in ['/', '/takip', '/videolar', '/aile', '/gelisim']) {
      for (final buyuk in [false, true]) {
        testWidgets('$y $ad ekranına sığar${buyuk ? ' (büyük yazı)' : ''}', (t) async {
          if (buyuk) {
            t.platformDispatcher.textScaleFactorTestValue = 1.35;
            addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
          }
          await ac(t, ornek(), ilk: y, boy: boy);
          await t.drag(find.byType(ListView).last, const Offset(0, -500), warnIfMissed: false);
          await t.pump(const Duration(milliseconds: 300));
          expect(t.takeException(), isNull);
          if (buyuk && boy.width < 400) await cek(t, 'buyuk_${y.substring(1)}');
        });
      }
    }
  }
}
