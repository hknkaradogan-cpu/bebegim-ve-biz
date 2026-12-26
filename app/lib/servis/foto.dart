import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as im;
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../veri/depo.dart';
import 'bulut.dart';

/// main() içinde uygulamanın özel belge klasörüyle değiştirilir.
final klasorProvider = Provider<Directory>((_) => throw UnimplementedError());
final fotoProvider = Provider<FotoServisi>(FotoServisi.new);

Uint8List? _kucult(Uint8List b) {
  var r = im.decodeImage(b);
  if (r == null) return null;
  r = im.bakeOrientation(r);
  if (r.width > 1600 || r.height > 1600) {
    r = r.width >= r.height ? im.copyResize(r, width: 1600) : im.copyResize(r, height: 1600);
  }
  // EXIF (konum bilgisi dahil) yeni dosyaya taşınmaz.
  r.exif = im.ExifData();
  var kalite = 84;
  var c = im.encodeJpg(r, quality: kalite);
  while (c.length > 800000 && kalite > 40) {
    kalite -= 12;
    c = im.encodeJpg(r, quality: kalite);
  }
  while (c.length > 850000) {
    r = im.copyResize(r!, width: (r.width * .75).round());
    c = im.encodeJpg(r, quality: 70);
  }
  return c;
}

/// Fotoğraflar uygulamanın özel klasöründe durur; galeride görünmez.
class FotoServisi {
  final Ref ref;
  FotoServisi(this.ref);
  final Map<String, Future<File?>> _inen = {};

  File dosya(String id) => File(p.join(ref.read(klasorProvider).path, 'foto', '$id.jpg'));

  Future<String?> ekle(Uint8List ham) async {
    final b = await compute(_kucult, ham);
    if (b == null) return null;
    final id = const Uuid().v4();
    final f = dosya(id);
    await f.parent.create(recursive: true);
    await f.writeAsBytes(b, flush: true);
    await ref.read(vtProvider).fotoIslem(id, 'gonder');
    ref.read(bulutProvider.notifier).esitle();
    return id;
  }

  Future<void> sil(String id) async {
    final f = dosya(id);
    if (await f.exists()) await f.delete();
    await ref.read(vtProvider).fotoIslem(id, 'sil');
    ref.read(bulutProvider.notifier).esitle();
  }

  /// Yerelde yoksa buluttan indirir.
  Future<File?> getir(String id) async {
    final f = dosya(id);
    if (await f.exists()) return f;
    return _inen.putIfAbsent(id, () async {
      final b = await ref.read(bulutProvider.notifier).fotoIndir(id);
      _inen.remove(id);
      if (b == null) return null;
      await f.parent.create(recursive: true);
      await f.writeAsBytes(b, flush: true);
      return f;
    });
  }

  // Video anılar yalnızca bu telefonda saklanır.
  File video(String id) => File(p.join(ref.read(klasorProvider).path, 'video', '$id.mp4'));
  Future<String> videoEkle(String yol) async {
    final id = const Uuid().v4();
    final f = video(id);
    await f.parent.create(recursive: true);
    await File(yol).copy(f.path);
    return id;
  }
}
