import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart';
import 'package:just_audio/just_audio.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';
import 'package:web/web.dart' as web;

import '../veri/vt.dart';
import '../veri/vt_web.dart';

/// Tarayıcıda dosyalar bellekte durur. Fotoğraflar ve ninniler ayrıca IndexedDB'ye yazılır:
/// sayfa kapansa da kaybolmaz, ninniler internetsiz çalar. Değer null ise dosya yalnızca IndexedDB'dedir.
final Map<String, Uint8List?> _dosya = {};
final Map<String, String> _adres = {};
WebDepo? _depo;
bool _kalici(String yol) => yol.contains('/foto/') || (yol.contains('/medya/') && yol.endsWith('.m4a'));

class Platform {
  static const isAndroid = false, isIOS = false;
  static const environment = <String, String>{};
}

class FileSystemException implements Exception {
  final String message;
  const FileSystemException([this.message = '']);
}

class HttpException implements Exception {
  final String message;
  const HttpException(this.message);
}

abstract class _Oge {
  String get path;
}

class Directory extends _Oge {
  @override
  final String path;
  Directory(this.path);
  String get _on => path.endsWith('/') ? path : '$path/';
  Future<Directory> create({bool recursive = false}) async => this;
  Future<bool> exists() async => _dosya.keys.any((y) => y.startsWith(_on));
  Stream<Object> list() => Stream.fromIterable([for (final y in _dosya.keys.toList()) if (y.startsWith(_on)) File(y)]);
  Future<void> delete({bool recursive = false}) async {
    for (final y in _dosya.keys.where((y) => y.startsWith(_on)).toList()) {
      await File(y).delete();
    }
  }
}

class DosyaYazici {
  final File _f;
  final _b = BytesBuilder(copy: false);
  DosyaYazici(this._f);
  void add(List<int> x) => _b.add(x);
  Future<void> close() => _f.writeAsBytes(_b.takeBytes());
}

class File extends _Oge {
  @override
  final String path;
  File(this.path);

  Directory get parent => Directory(path.contains('/') ? path.substring(0, path.lastIndexOf('/')) : '');
  bool existsSync() => _dosya.containsKey(path);
  Future<bool> exists() async => existsSync();
  Future<Uint8List> readAsBytes() async {
    if (!existsSync()) throw const FileSystemException('Dosya yok');
    return _dosya[path] ??= await _depo!.dosyaOku(path) ?? (throw const FileSystemException('Dosya okunamadı'));
  }

  Future<String> readAsString() async => utf8.decode(await readAsBytes());
  Stream<List<int>> openRead() => Stream.fromFuture(readAsBytes());
  DosyaYazici openWrite() => DosyaYazici(this);
  Future<int> length() async => (_dosya[path] ?? await _depo?.dosyaOku(path))?.length ?? 0;
  Future<File> writeAsString(String s, {bool flush = false}) => writeAsBytes(utf8.encode(s));
  Future<File> writeAsBytes(List<int> b, {bool flush = false}) async {
    _birak(path);
    _dosya[path] = b is Uint8List ? b : Uint8List.fromList(b);
    if (_kalici(path)) await _depo?.dosyaYaz(path, _dosya[path]!);
    // Büyük videolar belleği doldurmasın: en son indirilen iki tanesi tutulur.
    final m = [for (final y in _dosya.keys) if (y.contains('/medya/') && y.endsWith('.mp4')) y];
    for (final y in m.take(m.length > 2 ? m.length - 2 : 0)) {
      _dosya.remove(y);
      _birak(y);
    }
    return this;
  }

  Future<File> copy(String yeni) async => File(yeni).writeAsBytes(await readAsBytes());
  Future<File> rename(String yeni) async {
    final f = await copy(yeni);
    await delete();
    return f;
  }

  Future<void> delete({bool recursive = false}) async {
    _birak(path);
    _dosya.remove(path);
    if (_kalici(path)) await _depo?.dosyaSil(path);
  }

  static void _birak(String y) {
    final a = _adres.remove(y);
    if (a != null) web.URL.revokeObjectURL(a);
  }

  /// Oynatıcıya verilen geçici adres.
  String get adres => _adres[path] ??= web.URL.createObjectURL(web.Blob([_dosya[path]!.toJS].toJS, web.BlobPropertyBag(type: path.endsWith('.mp4') ? 'video/mp4' : path.endsWith('.m4a') ? 'audio/mp4' : 'application/octet-stream')));
}

Future<Directory> uygulamaKlasoru() async => Directory('/');
Future<Vt> veritabani() async {
  final d = _depo = await WebDepo.ac();
  for (final y in await d.dosyalar()) {
    _dosya[y] = null;
  }
  return VtWeb.ac(d);
}

Widget dosyaResmi(File f, {BoxFit fit = BoxFit.cover, int? genislik, required Widget Function() hata}) => _Resim(f, fit, genislik, hata);

class _Resim extends StatefulWidget {
  final File f;
  final BoxFit fit;
  final int? genislik;
  final Widget Function() hata;
  const _Resim(this.f, this.fit, this.genislik, this.hata);
  @override
  State<_Resim> createState() => _ResimState();
}

class _ResimState extends State<_Resim> {
  late Future<Uint8List> _b = widget.f.readAsBytes();
  @override
  void didUpdateWidget(_Resim o) {
    super.didUpdateWidget(o);
    if (o.f.path != widget.f.path) _b = widget.f.readAsBytes();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
        future: _b,
        builder: (_, s) => s.hasError
            ? widget.hata()
            : s.data == null
                ? const SizedBox.shrink()
                : Image.memory(s.data!, fit: widget.fit, cacheWidth: widget.genislik, gaplessPlayback: true, errorBuilder: (_, _, _) => widget.hata()),
      );
}

VideoPlayerController dosyaVideosu(File f, {bool karisik = false}) => VideoPlayerController.networkUrl(Uri.parse(f.adres));
Future<AudioSource> dosyaSesi(File f, Object tag) async {
  await f.readAsBytes();
  return AudioSource.uri(Uri.parse(f.adres), tag: tag);
}

/// Uygulamayla gelen ses de bellekten çalınır; böylece internetsiz de açılır.
Future<AudioSource> paketSesi(String yol, Object tag) async {
  final f = File('/paket/$yol');
  if (!f.existsSync()) await f.writeAsBytes((await rootBundle.load(yol)).buffer.asUint8List());
  return dosyaSesi(f, tag);
}

Future<XFile> paylasilacak(File f, {String? tur}) async => XFile.fromData(await f.readAsBytes(), name: f.path.split('/').last, mimeType: tur ?? 'image/jpeg');

// ---------------------------------------------------------------- iPhone bildirimleri (Web Push)
@JS('bbBildirimDurumu')
external JSString _durum();
@JS('bbBildirimAc')
external JSPromise<JSString> _ac(JSString anahtar);
@JS('bbCalan')
external void _calan(JSString ad);

/// Kilit ekranında çalan ninninin adı görünür.
void calanYaz(String ad) {
  try {
    _calan(ad.toJS);
  } catch (_) {}
}

@JS('bbGit')
external set _git(JSFunction f);

/// Uygulama açıkken bildirime dokunulunca çağrılır.
void webBildirimDinle(void Function(String) f) => _git = ((JSString h) => f(h.toDart)).toJS;

/// 'yok' (desteklenmiyor), 'sor', 'acik', 'kapali' (kullanıcı reddetmiş)
String webBildirimDurumu() {
  try {
    return _durum().toDart;
  } catch (_) {
    return 'yok';
  }
}

/// Dokunma anında çağrılmalıdır; iPhone izni yalnızca o zaman sorar. Abonelik bilgisini döndürür.
Future<String?> webBildirimAc(String anahtar) async {
  try {
    final s = (await _ac(anahtar.toJS).toDart).toDart;
    return s.isEmpty ? null : s;
  } catch (_) {
    return null;
  }
}
