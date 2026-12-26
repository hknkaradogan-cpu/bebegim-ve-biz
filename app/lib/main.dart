import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_ayar.dart';
import 'servis/bildirim.dart';
import 'servis/bulut.dart';
import 'servis/foto.dart';
import 'servis/guncelleme.dart';
import 'uygulama.dart';
import 'veri/depo.dart';
import 'veri/vt.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(statusBarColor: Colors.transparent, statusBarIconBrightness: Brightness.dark, statusBarBrightness: Brightness.light, systemNavigationBarColor: Colors.white, systemNavigationBarIconBrightness: Brightness.dark));
  await initializeDateFormatting('tr');
  final (Vt vt, SharedPreferences ayar, Directory klasor) = await (Vt.ac(), SharedPreferences.getInstance(), getApplicationSupportDirectory()).wait;
  final ilk = await vt.hepsi();
  try {
    await JustAudioBackground.init(androidNotificationChannelId: 'com.bebegimvebiz.app.ses', androidNotificationChannelName: 'Ninniler', androidNotificationOngoing: true, androidNotificationIcon: 'drawable/ic_bildirim');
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
      kap.read(bulutProvider.notifier).baslat();
    } catch (e) {
      debugPrint('Firebase: $e');
    }
    await kap.read(bildirimProvider).baslat();
    await kap.read(guncellemeProvider.notifier).bak();
  }());
}
