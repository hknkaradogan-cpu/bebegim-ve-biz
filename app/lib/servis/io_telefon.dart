import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

import '../veri/vt.dart';

export 'dart:io' show Directory, File, FileSystemException, HttpException, Platform;

Future<Directory> uygulamaKlasoru() => getApplicationSupportDirectory();
Future<Vt> veritabani() => Vt.ac();

Widget dosyaResmi(File f, {BoxFit fit = BoxFit.cover, int? genislik, required Widget Function() hata}) => Image.file(f, fit: fit, cacheWidth: genislik, gaplessPlayback: true, errorBuilder: (_, _, _) => hata());
VideoPlayerController dosyaVideosu(File f, {bool karisik = false}) => VideoPlayerController.file(f, videoPlayerOptions: VideoPlayerOptions(mixWithOthers: karisik));
Future<AudioSource> dosyaSesi(File f, Object tag) async => AudioSource.file(f.path, tag: tag);
Future<AudioSource> paketSesi(String yol, Object tag) async => AudioSource.asset(yol, tag: tag);
Future<XFile> paylasilacak(File f, {String? tur}) async => XFile(f.path, mimeType: tur);

// Tarayıcıya özgü olanlar telefonda kullanılmaz.
void calanYaz(String ad) {}
void webBildirimDinle(void Function(String) f) {}
String webBildirimDurumu() => 'yok';
Future<String?> webBildirimAc(String anahtar) async => null;
