import 'dart:convert';
import 'dart:io';

import 'package:bebegim_ve_biz/ekran/kendi_ninnim.dart';
import 'package:bebegim_ve_biz/firebase_ayar.dart';
import 'package:bebegim_ve_biz/servis/bildirim.dart';
import 'package:bebegim_ve_biz/servis/bulut.dart';
import 'package:bebegim_ve_biz/servis/foto.dart';
import 'package:bebegim_ve_biz/servis/guncelleme.dart';
import 'package:bebegim_ve_biz/servis/icerik.dart';
import 'package:bebegim_ve_biz/servis/itme.dart';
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
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as im;
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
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

  test('eşin iPhone’una bildirim: mesaj hemen, hatırlatma zamanında', () async {
    const alici = 'http://10.0.2.2:8099';
    Future<List> gelen() async => jsonDecode((await http.get(Uri.parse('$alici/gelen'))).body) as List;
    final c = await telefon('itme');
    final d = c.read(depoProvider.notifier);
    final (g, k) = anahtarUret();
    await d.ayar.setString('aileId', 'x');
    await d.kaydet('uye', {'rol': 'baba', 'ad': 'Hakan'}, id: d.benId);
    await d.kaydet('push_anahtar', {'d': g, 'k': k}, id: 'push_anahtar');
    await d.kaydet('push_sub', {'sub': (await http.get(Uri.parse('$alici/abone'))).body, 'ben': 'es', 'kapali': false}, id: 'push_sub_es');
    final m = await d.kaydet('mesaj', {'metin': 'Yoldayım, süt aldım'});
    await c.read(itmeProvider).kayitlardan([m]);
    await c.read(itmeProvider).kayitlardan([m]);
    expect((await gelen()).map((x) => (x['b'], x['g'], x['h'])), [('Hakan', 'Yoldayım, süt aldım', 'mesaj')], reason: 'bir kez ve çözülebilir gelmeli');
    // Uygulama kapalıyken de çalışan Android alarmı
    await d.kaydet('hatirlatma', {'ad': 'Vitamin', 't': DateTime.now().add(const Duration(seconds: 20)).millisecondsSinceEpoch});
    await c.read(itmeProvider).planla();
    final s = Stopwatch()..start();
    while ((await gelen()).length < 2 && s.elapsed.inSeconds < 120) {
      await Future<void>.delayed(const Duration(seconds: 2));
    }
    expect((await gelen()).last['b'], 'Vitamin');
    // Kaldırılmış abonelik işaretlenir
    await d.guncelle(d.bul('push_sub', 'push_sub_es')!, {'sub': jsonEncode({...jsonDecode((await http.get(Uri.parse('$alici/abone'))).body) as Map, 'endpoint': '$alici/silinmis'})});
    await c.read(itmeProvider).kayitlardan([await d.kaydet('mesaj', {'metin': 'b'})]);
    expect(d.bul('push_sub', 'push_sub_es')!.evet('kapali'), isTrue);
    c.dispose();
  }, timeout: const Timeout(Duration(minutes: 4)));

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

    // ---- ayrılma ve silme zamanlamaya duyarlı olmamalı: üst üste denenir
    for (var i = 0; i < 4; i++) {
      debugPrint('ADIM: tekrar $i');
      final p = await telefon('p$i');
      final bp = p.read(bulutProvider.notifier)..baslat();
      final dp = p.read(depoProvider.notifier);
      await dp.kaydet('uye', {'rol': 'anne'}, id: dp.benId);
      await dp.kaydet('profil', {'dogdu': true, 'dogum': 1}, id: 'bebek');
      await bp.kayitOl('p$i@example.com', 'deneme123');
      await bp.aileKur();
      final kod = await bp.davetOlustur();
      await bp.cikis();
      p.dispose();
      final q = await telefon('q$i');
      final bq = q.read(bulutProvider.notifier)..baslat();
      final dq = q.read(depoProvider.notifier);
      await dq.kaydet('uye', {'rol': 'anne'}, id: dq.benId);
      await dq.kaydet('profil', {'dogdu': false}, id: 'bebek');
      await bq.kayitOl('q$i@example.com', 'deneme123');
      debugPrint('ADIM: q katıl');
      await bq.katil(kod);
      expect(dq.liste('uye').length, 2, reason: 'eşin kimliği üzerine yazılmamalı');
      debugPrint('ADIM: q sil');
      await bq.hesabiSil('deneme123');
      debugPrint('ADIM: r giriş');
      final r = await telefon('r$i');
      final br = r.read(bulutProvider.notifier)..baslat();
      expect(await br.girisYap('p$i@example.com', 'deneme123'), true);
      debugPrint('ADIM: r sil');
      await br.hesabiSil('deneme123');
      expect(FirebaseAuth.instance.currentUser, isNull);
      q.dispose();
      r.dispose();
    }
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
    debugPrint('ADIM: sırayla çalma');
    await s.sirayla(k.ses.where((x) => x.gomulu && x.kat == 'ninni').take(3).toList());
    await bekle(() => c.read(sesProvider).caliyor && c.read(sesProvider).sira == (1, 3), 'liste başladı');
    await s.sonraki();
    await bekle(() => c.read(sesProvider).caliyor && c.read(sesProvider).sira == (2, 3), 'listede sıradaki');
    await s.kapat();
    debugPrint('ADIM: uzun video');
    final u = k.video.firstWhere((x) => x.dongu);
    final uf = await c.read(medyaProvider).indir(u.id, 'mp4', u.url, (_) {});
    expect((await uf.length() - u.boyut).abs() < 10, true, reason: 'uzun video eksiksiz inmeli');
    final up = VideoPlayerController.file(uf);
    await up.initialize();
    await up.setLooping(true);
    expect((up.value.duration.inSeconds - u.sure).abs() <= 2, true);
    await up.dispose();
    debugPrint('ADIM: kendi ninnim');
    final kn = c.read(kendiNinniProvider.notifier);
    final yol = await kn.yeniYol();
    final r = AudioRecorder();
    if (await r.hasPermission(request: false)) {
      await r.start(const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 96000, sampleRate: 44100, numChannels: 1), path: yol);
      await Future<void>.delayed(const Duration(seconds: 3));
      final y = await r.stop();
      await kn.ekle(y!, 'Deneme ninnisi', 3, 'Anne');
      expect(File(y).lengthSync(), greaterThan(1000));
      await s.cal(c.read(kendiNinniProvider).single);
      await bekle(() => c.read(sesProvider).caliyor, 'kendi kaydı çalıyor');
      await kn.sil(c.read(kendiNinniProvider).single);
      expect(File(y).existsSync(), false);
      debugPrint('ADIM: kendi ninnim kaydedildi ve çaldı');
    } else {
      fail('Test telefonunda mikrofon izni verilmedi');
    }
    await r.dispose();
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
    expect(find.text('Bugün ne yapmalı?'), findsOneWidget);
    await t.ensureVisible(find.text('Uyudu'));
    await dur(1);
    await t.tap(find.text('Uyudu'));
    await dur(3);
    expect(c.read(depoProvider.notifier).suruyorUyku, isNotNull);
    await t.tap(find.text('Videolar').last);
    await dur(2);
    await t.tap(find.text('Çocuk videoları'));
    await dur(2);
    expect(find.textContaining('Uzun videolar · '), findsOneWidget);
    await t.drag(find.textContaining('Uzun videolar · '), const Offset(-220, 0), warnIfMissed: false);
    await dur(1);
    await t.tap(find.textContaining('Eğlence · '));
    await dur(2);
    await t.tap(find.text('Ce-ee Oyunu'));
    await dur(14);
    expect(find.byType(VideoPlayer), findsOneWidget);
    expect(c.read(izlemeProvider.notifier).son, contains('v17'));
    await t.pumpWidget(const SizedBox());
    c.dispose();
  });
}
