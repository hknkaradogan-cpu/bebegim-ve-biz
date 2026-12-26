import 'dart:io';

import 'package:bebegim_ve_biz/firebase_ayar.dart';
import 'package:bebegim_ve_biz/servis/bildirim.dart';
import 'package:bebegim_ve_biz/servis/bulut.dart';
import 'package:bebegim_ve_biz/servis/foto.dart';
import 'package:bebegim_ve_biz/servis/guncelleme.dart';
import 'package:bebegim_ve_biz/servis/icerik.dart';
import 'package:bebegim_ve_biz/servis/ses_calar.dart';
import 'package:bebegim_ve_biz/uygulama.dart';
import 'package:bebegim_ve_biz/veri/depo.dart';
import 'package:bebegim_ve_biz/veri/vt.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as im;
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

Future<void> bekle(bool Function() k, String ne, {int sn = 40}) async {
  final s = Stopwatch()..start();
  while (!k()) {
    if (s.elapsed.inSeconds > sn) fail('Beklenen olmadı: $ne');
    await Future<void>.delayed(const Duration(milliseconds: 200));
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  late Directory kok;

  setUpAll(() async {
    await initializeDateFormatting('tr');
    await JustAudioBackground.init(androidNotificationChannelId: 'com.bebegimvebiz.app.ses', androidNotificationChannelName: 'Ninniler', androidNotificationOngoing: true, androidNotificationIcon: 'drawable/ic_bildirim');
    await Firebase.initializeApp(options: firebaseAyar);
    // Gerçek hesaplara dokunulmaz: bütün hesap ve veri testleri yerel öykünücüde yapılır.
    await FirebaseAuth.instance.useAuthEmulator('10.0.2.2', 9099);
    FirebaseFirestore.instance.useFirestoreEmulator('10.0.2.2', 8080);
    kok = await getApplicationSupportDirectory();
  });

  Future<ProviderContainer> telefon(String ad) async {
    final a = await SharedPreferences.getInstance();
    await a.clear();
    final d = Directory('${kok.path}/$ad')..createSync(recursive: true);
    final vt = await Vt.ac(yol: '${d.path}/$ad.db');
    return ProviderContainer(overrides: [vtProvider.overrideWithValue(vt), ayarProvider.overrideWithValue(a), klasorProvider.overrideWithValue(d), baslangicProvider.overrideWithValue(await vt.hepsi())]);
  }

  test('anne kurar, baba davetle katılır, kayıt ve fotoğraf eşitlenir', () async {
    // ---- anne
    final a = await telefon('anne');
    final da = a.read(depoProvider.notifier), ba = a.read(bulutProvider.notifier);
    ba.baslat();
    await da.kaydet('uye', {'rol': 'anne', 'ad': 'A'}, id: da.benId);
    await da.kaydet('profil', {'ad': 'Bebek', 'dogdu': true, 'dogum': DateTime(2026, 10, 1).millisecondsSinceEpoch}, id: 'bebek');
    final mama = await da.kaydet('takip', {'tip': 'mama', 't': DateTime.now().millisecondsSinceEpoch, 'miktar': 90});
    final foto = await a.read(fotoProvider).ekle(Uint8List.fromList(im.encodePng(im.Image(width: 300, height: 200)..clear(im.ColorRgb8(250, 120, 150)))));
    await da.kaydet('ani', {'foto': foto, 'ilk': 'genel', 't': DateTime.now().millisecondsSinceEpoch});
    debugPrint('ADIM: anne kayıt');
    await ba.kayitOl('anne@example.com', 'deneme123');
    debugPrint('ADIM: aile kur');
    await ba.aileKur();
    await bekle(() => a.read(bulutProvider).uye == 1, 'aile kuruldu');
    final v = a.read(vtProvider);
    for (var i = 0; i < 100 && ((await v.kirliler()).isNotEmpty || (await v.fotoIslemler()).isNotEmpty); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    expect(await v.kirliler(), isEmpty, reason: 'bütün kayıtlar gönderilmeli');
    expect(await v.fotoIslemler(), isEmpty, reason: 'fotoğraf gönderilmeli');
    debugPrint('ADIM: davet');
    final kod = await ba.davetOlustur();
    final aile = a.read(bulutProvider).aileId;
    debugPrint('ADIM: çıkış');
    await ba.cikis();
    a.dispose();

    // ---- baba
    final b = await telefon('baba');
    final db = b.read(depoProvider.notifier), bb = b.read(bulutProvider.notifier);
    bb.baslat();
    await db.kaydet('uye', {'rol': 'baba', 'ad': 'B'}, id: db.benId);
    debugPrint('ADIM: baba kayıt');
    await bb.kayitOl('baba@example.com', 'deneme123');
    await expectLater(bb.katil('YANLIS22'), throwsA(isA<BulutHatasi>()));
    debugPrint('ADIM: katıl');
    await bb.katil('${kod.substring(0, 4)} ${kod.substring(4).toLowerCase()}');
    expect(b.read(bulutProvider).aileId, aile);
    expect(db.bebek!.metin('ad'), 'Bebek');
    expect(db.bul('takip', mama.id)!.sayi('miktar'), 90);
    expect(db.es!.metin('rol'), 'anne');
    debugPrint('ADIM: foto indir');
    final f = await b.read(fotoProvider).getir(foto!);
    expect(f != null && await f.length() > 100, true, reason: 'fotoğraf buluttan inmeli');
    await bekle(() => b.read(bulutProvider).uye == 2, 'iki üye');
    debugPrint('ADIM: güncelle');
    await db.guncelle(db.bul('takip', mama.id)!, {'miktar': 120});
    for (var i = 0; i < 100 && (await b.read(vtProvider).kirliler()).isNotEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }

    // ---- canlı eşitleme: sunucudaki değişiklik telefona kendiliğinden gelir
    debugPrint('ADIM: canlı');
    await FirebaseFirestore.instance.collection('families').doc(aile).collection('items').doc('canli').set({'tur': 'mesaj', 'veri': {'metin': 'Merhaba', 't': DateTime.now().millisecondsSinceEpoch}, 'guncel': DateTime.now().millisecondsSinceEpoch, 'silindi': false, 'yapan': 'x', 'g': FieldValue.serverTimestamp()});
    await bekle(() => db.bul('mesaj', 'canli') != null, 'canlı mesaj');
    final fd = FirebaseFirestore.instance.collection('families').doc(aile);
    final uid = FirebaseAuth.instance.currentUser!.uid;
    Future<void> yaz(String ad, Future<void> Function() f) async {
      try {
        await f();
        debugPrint('ADIM DENE $ad: tamam');
      } catch (e) {
        debugPrint('ADIM DENE $ad: $e');
      }
      try {
        debugPrint('ADIM BELGE $ad: ${(await fd.get()).data()} uid=$uid');
      } catch (e) {
        debugPrint('ADIM BELGE $ad: $e');
      }
    }

    final anneUid = List<String>.from((await fd.get()).data()!['members'])..remove(uid);
    await yaz('0 oku', () async {});
    await yaz('1 yanlis alan', () => fd.update({'x': 1}));
    await yaz('2 liste', () => fd.update({'members': anneUid}));
    await yaz('3 katil', () => fd.update({'members': FieldValue.arrayUnion([uid]), 'inviteCode': kod}));
    await yaz('4 remove', () => fd.update({'members': FieldValue.arrayRemove([uid])}));
    await yaz('5 katil', () => fd.update({'members': FieldValue.arrayUnion([uid]), 'inviteCode': kod}));
    await FirebaseAuth.instance.currentUser!.reauthenticateWithCredential(EmailAuthProvider.credential(email: 'baba@example.com', password: 'deneme123'));
    debugPrint('ADIM reauth');
    await yaz('6 liste', () => fd.update({'members': anneUid}));
    await yaz('7 katil', () => fd.update({'members': FieldValue.arrayUnion([uid]), 'inviteCode': kod}));
    await Future<void>.delayed(const Duration(seconds: 3));
    await yaz('8 liste', () => fd.update({'members': anneUid}));
    debugPrint('ADIM: baba sil');
    await bb.hesabiSil('deneme123');
    b.dispose();

    // ---- anne yeni telefonda giriş yapar
    final y = await telefon('yeni');
    final by = y.read(bulutProvider.notifier)..baslat();
    debugPrint('ADIM: anne giriş');
    expect(await by.girisYap('anne@example.com', 'deneme123'), true);
    expect(y.read(depoProvider.notifier).bul('takip', mama.id)!.sayi('miktar'), 120, reason: 'babanın değişikliği');
    debugPrint('ADIM: anne sil');
    await by.hesabiSil('deneme123');
    expect(FirebaseAuth.instance.currentUser, isNull);
    y.dispose();
  }, timeout: const Timeout(Duration(minutes: 4)));

  test('ninni çalar, video iner ve açılır, bildirim planlanır', () async {
    final c = await telefon('medya');
    c.listen(katalogProvider, (_, _) {});
    await bekle(() => c.read(katalogProvider).value != null, 'katalog');
    final k = c.read(katalogProvider).value!;
    final s = c.read(sesProvider.notifier);
    debugPrint('ADIM: gömülü ninni');
    await s.cal(k.ses.firstWhere((x) => x.id == 'n02'));
    await bekle(() => c.read(sesProvider).caliyor, 'gömülü ninni');
    s.zamanla(const Duration(seconds: 4));
    await bekle(() => c.read(sesProvider).oge == null, 'uyku zamanlayıcısı', sn: 12);
    debugPrint('ADIM: indirilen ninni');
    await s.cal(k.ses.firstWhere((x) => !x.gomulu));
    await bekle(() => c.read(sesProvider).caliyor, 'indirilen ninni', sn: 60);
    await s.kapat();
    final v = k.video.first;
    debugPrint('ADIM: video');
    final f = await c.read(medyaProvider).indir(v.id, 'mp4', v.url, (_) {});
    final p = VideoPlayerController.file(f);
    await p.initialize();
    expect((p.value.duration.inSeconds - v.sure).abs() <= 2, true);
    expect(p.value.size.width, 1280);
    await p.dispose();
    final d = c.read(depoProvider.notifier);
    await d.kaydet('hatirlatma', {'ad': 'Test', 'tekrar': 'yok', 't': DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch});
    debugPrint('ADIM: bildirim');
    await c.read(bildirimProvider).baslat();
    await Future<void>.delayed(const Duration(seconds: 3));
    expect(await const MethodChannel('bebegim/guncelleme').invokeMethod<bool>('izinVar'), isA<bool>());
    debugPrint('ADIM: güncelleme');
    await c.read(guncellemeProvider.notifier).bak(sessiz: false);
    c.dispose();
  }, timeout: const Timeout(Duration(minutes: 4)));

  testWidgets('kurulumdan ilk kayda ve videoya', (t) async {
    final c = await telefon('arayuz');
    await t.pumpWidget(UncontrolledProviderScope(container: c, child: const Uygulama()));
    Future<void> dur(int sn) async {
      final s = Stopwatch()..start();
      while (s.elapsed.inSeconds < sn) {
        await t.pump(const Duration(milliseconds: 60));
      }
    }

    await dur(2);
    await t.tap(find.text('Başlayalım'));
    await dur(1);
    await t.tap(find.text('Devam'));
    await dur(1);
    await t.tap(find.text('Doğdu'));
    await dur(1);
    await t.tap(find.text('Doğum tarihi'));
    await dur(1);
    await t.tap(find.text('Tamam'));
    await dur(1);
    await t.tap(find.text('Uygulamayı aç'));
    await dur(3);
    await t.tap(find.text('Uyudu'));
    await dur(3);
    expect(c.read(depoProvider.notifier).suruyorUyku, isNotNull);
    await t.tap(find.text('Videolar').last);
    await dur(2);
    await t.tap(find.text('Çocuk videoları'));
    await dur(2);
    await t.tap(find.text('Ce-ee Oyunu'));
    await dur(14);
    expect(find.byType(VideoPlayer), findsOneWidget);
    expect(c.read(izlemeProvider.notifier).son, contains('v17'));
    await t.pumpWidget(const SizedBox());
    c.dispose();
  });
}
