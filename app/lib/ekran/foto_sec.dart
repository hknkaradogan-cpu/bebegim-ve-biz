import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../servis/foto.dart';
import '../tema.dart';
import '../veri/depo.dart';
import '../veri/kayit.dart';
import 'ortak.dart';

const avatarlar = ['bebek', 'bebek_uyku', 'anne', 'baba', 'ayi', 'tavsan', 'kedi', 'panda', 'tilki', 'fil', 'aslan', 'koala', 'civciv', 'baykus'];

Future<Uint8List?> resimAl(BuildContext c, ImageSource k) async {
  try {
    final x = await ImagePicker().pickImage(source: k, maxWidth: 2400, maxHeight: 2400, imageQuality: 92, requestFullMetadata: false);
    return await x?.readAsBytes();
  } catch (_) {
    if (c.mounted) bilgi(c, k == ImageSource.camera ? 'Kamera açılamadı. Telefon ayarlarından kamera iznini kontrol edin.' : 'Galeri açılamadı. Telefon ayarlarından fotoğraf iznini kontrol edin.');
    return null;
  }
}

Future<ImageSource?> kaynakSor(BuildContext c) => altPanel<ImageSource>(
      c,
      (x) => Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(leading: const IkonKutu(Icons.photo_library_rounded, R.lavantaAcik, R.lavanta), title: const Text('Galeriden seç'), onTap: () => Navigator.pop(x, ImageSource.gallery)),
        ListTile(leading: const IkonKutu(Icons.photo_camera_rounded, R.mintAcik, R.mint), title: const Text('Yeni fotoğraf çek'), onTap: () => Navigator.pop(x, ImageSource.camera)),
      ]),
    );

/// Profil resmi menüsü: galeri, kamera, avatar, kaldır.
Future<void> profilResmiDegistir(BuildContext c, WidgetRef ref, Kayit k) async {
  final s = await altPanel<String>(
    c,
    (x) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Profil resmi', style: Theme.of(x).textTheme.titleLarge),
      const SizedBox(height: 6),
      ListTile(contentPadding: EdgeInsets.zero, leading: const IkonKutu(Icons.photo_library_rounded, R.lavantaAcik, R.lavanta), title: const Text('Galeriden seç'), onTap: () => Navigator.pop(x, 'galeri')),
      ListTile(contentPadding: EdgeInsets.zero, leading: const IkonKutu(Icons.photo_camera_rounded, R.mintAcik, R.mint), title: const Text('Yeni fotoğraf çek'), onTap: () => Navigator.pop(x, 'kamera')),
      if (k.metin('foto').isNotEmpty) ListTile(contentPadding: EdgeInsets.zero, leading: const IkonKutu(Icons.delete_outline_rounded, R.pembeAcik, R.pembe), title: const Text('Fotoğrafı kaldır'), onTap: () => Navigator.pop(x, 'kaldir')),
      const SizedBox(height: 12),
      Text('Sevimli avatarlar', style: Theme.of(x).textTheme.titleMedium),
      const SizedBox(height: 10),
      Wrap(spacing: 12, runSpacing: 12, children: [for (final a in avatarlar) InkWell(customBorder: const CircleBorder(), onTap: () => Navigator.pop(x, 'a:$a'), child: ClipOval(child: Image.asset('assets/avatar/$a.png', width: 64, height: 64)))]),
    ]),
  );
  if (s == null || !c.mounted) return;
  final d = ref.read(depoProvider.notifier);
  final f = ref.read(fotoProvider);
  final eski = k.metin('foto');
  if (s == 'kaldir' || s.startsWith('a:')) {
    await d.guncelle(k, {'foto': null, if (s.startsWith('a:')) 'avatar': s.substring(2)});
    if (eski.isNotEmpty) await f.sil(eski);
    return;
  }
  final b = await resimAl(c, s == 'kamera' ? ImageSource.camera : ImageSource.gallery);
  if (b == null || !c.mounted) return;
  final kirp = await sayfa<Uint8List>(c, KirpEkrani(b));
  if (kirp == null) return;
  final id = await f.ekle(kirp);
  if (id == null) return;
  await d.guncelle(d.bul(k.tur, k.id) ?? k, {'foto': id});
  if (eski.isNotEmpty) await f.sil(eski);
}

/// Fotoğrafı iki parmakla büyütüp konumlandırarak daire içine kırpar.
class KirpEkrani extends StatefulWidget {
  final Uint8List resim;
  const KirpEkrani(this.resim, {super.key});
  @override
  State<KirpEkrani> createState() => _KirpEkraniState();
}

class _KirpEkraniState extends State<KirpEkrani> {
  final _anahtar = GlobalKey();
  final _c = TransformationController();
  ui.Image? _im;
  int _don = 0;
  bool _mesgul = false;

  @override
  void initState() {
    super.initState();
    decodeImageFromList(widget.resim).then((i) {
      if (mounted) setState(() => _im = i);
    }, onError: (_) {
      if (mounted) {
        Navigator.pop(context);
        bilgi(context, 'Bu görsel açılamadı.');
      }
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _bitir() async {
    setState(() => _mesgul = true);
    final rb = _anahtar.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final i = await rb.toImage(pixelRatio: 900 / rb.size.width);
    final b = await i.toByteData(format: ui.ImageByteFormat.png);
    if (mounted) Navigator.pop(context, b!.buffer.asUint8List());
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width - 40;
    final im = _im;
    return Scaffold(
      backgroundColor: const Color(0xFF2B2233),
      appBar: AppBar(backgroundColor: const Color(0xFF2B2233), foregroundColor: Colors.white, title: const Text('Konumlandır', style: TextStyle(color: Colors.white, fontFamily: 'Baloo', fontSize: 20))),
      body: SafeArea(
        child: Column(children: [
          const Spacer(),
          Center(
            child: SizedBox.square(
              dimension: w,
              child: Stack(children: [
                if (im != null)
                  RepaintBoundary(
                    key: _anahtar,
                    child: ClipRect(
                      child: InteractiveViewer(
                        transformationController: _c,
                        minScale: 1,
                        maxScale: 6,
                        child: RotatedBox(quarterTurns: _don, child: Image.memory(widget.resim, width: w, height: w, fit: BoxFit.cover)),
                      ),
                    ),
                  ),
                IgnorePointer(child: CustomPaint(size: Size.square(w), painter: _Maske())),
              ]),
            ),
          ),
          const SizedBox(height: 18),
          const Text('Büyütmek için iki parmağınızı kullanın, kaydırarak yerleştirin.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(children: [
              IconButton.filledTonal(tooltip: 'Döndür', iconSize: 28, onPressed: () => setState(() => _don = (_don + 1) % 4), icon: const Icon(Icons.rotate_90_degrees_cw_rounded)),
              const SizedBox(width: 14),
              Expanded(child: FilledButton(onPressed: im == null || _mesgul ? null : _bitir, child: const Text('Kullan'))),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Maske extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final r = Offset.zero & s;
    c.drawPath(Path.combine(PathOperation.difference, Path()..addRect(r), Path()..addOval(r.deflate(3))), Paint()..color = const Color(0x992B2233));
    c.drawOval(r.deflate(3), Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = Colors.white);
  }

  @override
  bool shouldRepaint(_) => false;
}
