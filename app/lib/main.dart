import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_ayar.dart';
import 'servis/bildirim.dart';
import 'servis/bulut.dart';
import 'servis/foto.dart';
import 'servis/guncelleme.dart';
import 'servis/io.dart';
import 'uygulama.dart';
import 'veri/depo.dart';
import 'veri/vt.dart';

/// Yalnızca tarayıcı testinde açılır; gerçek hesaplara dokunulmaz.
const _oykunucu = bool.fromEnvironment('OYKUNUCU');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (_oykunucu) SemanticsBinding.instance.ensureSemantics();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(statusBarColor: Colors.transparent, statusBarIconBrightness: Brightness.dark, statusBarBrightness: Brightness.light, systemNavigationBarColor: Colors.white, systemNavigationBarIconBrightness: Brightness.dark));
  await initializeDateFormatting('tr');
  final (Vt vt, SharedPreferences ayar, Directory klasor) = await (veritabani(), SharedPreferences.getInstance(), uygulamaKlasoru()).wait;
  final ilk = await vt.hepsi();
  try {
    if (!kIsWeb) await JustAudioBackground.init(androidNotificationChannelId: 'com.bebegimvebiz.app.ses', androidNotificationChannelName: 'Ninniler', androidNotificationOngoing: true, androidNotificationIcon: 'drawable/ic_bildirim');
  } catch (e) {
    debugPrint('Arka plan sesi: $e');
  }
  final kap = ProviderContainer(overrides: [
    vtProvider.overrideWithValue(vt),
    ayarProvider.overrideWithValue(ayar),
    klasorProvider.overrideWithValue(klasor),
    baslangicProvider.overrideWithValue(ilk),
  ]);
  runApp(UncontrolledProviderScope(container: kap, child: const Uygulama()));

  // Aşağıdakiler ekranı bekletmez; biri başarısız olsa da uygulama çevrimdışı çalışır.
  unawaited(() async {
    try {
      await Firebase.initializeApp(options: firebaseAyar);
      if (_oykunucu) {
        await FirebaseAuth.instance.useAuthEmulator('127.0.0.1', 9099);
        FirebaseFirestore.instance.useFirestoreEmulator('127.0.0.1', 8080);
      }
      kap.read(bulutProvider.notifier).baslat();
    } catch (e) {
      debugPrint('Firebase: $e');
    }
    await kap.read(bildirimProvider).baslat();
    await kap.read(guncellemeProvider.notifier).bak();
  }());
}
