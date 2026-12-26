import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../servis/foto.dart';
import '../servis/icerik.dart';
import '../servis/ses_calar.dart';
import '../tema.dart';
import '../veri/depo.dart';
import '../veri/kayit.dart';
import '../veri/sabitler.dart';
import '../veri/yardim.dart';
import 'gelisim.dart' show metinSor;
import 'ortak.dart';

/// İlk yıldan en çok [enCok] anı seçer: önce "ilkler", sonra yıla eşit dağılmış fotoğraflar.
List<Kayit> otomatikSec(List<Kayit> anilar, DateTime? dogum, {int enCok = 40}) {
  final l = anilar.where((a) => (a.metin('foto').isNotEmpty || a.metin('video').isNotEmpty) && (dogum == null || !a.t.isAfter(ayEkle(dogum, 12).add(const Duration(days: 14))))).toList()..sort((a, b) => a.t.compareTo(b.t));
  if (l.length <= enCok) return l;
  final ozel = l.where((a) => a.metin('ilk').isNotEmpty && a.metin('ilk') != 'genel').take(enCok ~/ 2).toSet();
  final kalan = l.where((a) => !ozel.contains(a)).toList();
  final n = enCok - ozel.length;
  for (var i = 0; i < n && kalan.isNotEmpty; i++) {
    ozel.add(kalan[(i * (kalan.length - 1) / (n > 1 ? n - 1 : 1)).round()]);
  }
  return ozel.toList()..sort((a, b) => a.t.compareTo(b.t));
}

const _muzik = {'m02': 'Kanon', 'n02': 'Brahms Ninnisi', 'n10': 'Pamuk Bulutlar', 'm01': 'Prelüd', '': 'Müziksiz'};

class FilmSekmesi extends ConsumerWidget {
  const FilmSekmesi({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(depoProvider);
    final d = ref.read(depoProvider.notifier);
    final f = d.bul('film', 'film');
    final hepsi = {for (final a in d.liste('ani')) a.id: a};
    final elle = (f?.veri['secim'] as List?)?.cast<String>();
    final sec = elle == null ? otomatikSec(hepsi.values.toList(), d.dogum) : [for (final id in elle) if (hepsi[id] != null) hepsi[id]!];
    if (hepsi.values.every((a) => a.metin('foto').isEmpty && a.metin('video').isEmpty)) return const BosDurum('ayi', 'Filminiz anılarla oluşur', 'Fotoğraf ve video ekledikçe uygulama en güzel anları seçip bir film hazırlar.');
    final ad = d.bebek?.metin('ad') ?? '';
    final baslik = (f?.metin('baslik') ?? '').isEmpty ? '${ad.isEmpty ? 'Bebeğimizin' : ad} · İlk yaşım' : f!.metin('baslik');
    final muz = f?.veri['muzik'] as String? ?? 'm02';
    Future<void> yaz(Map<String, dynamic> x) => d.kaydet('film', {'baslik': f?.metin('baslik'), 'muzik': muz, 'secim': elle, ...x}, id: 'film');
    return CustomScrollView(slivers: [
      SliverPadding(
        padding: const EdgeInsets.all(18),
        sliver: SliverList.list(children: [
          Kart(
            renk: const Color(0xFF3B3566),
            onTap: sec.isEmpty ? null : () => sayfa(context, FilmOynatici(sec, baslik, muz)),
            child: Column(children: [
              const Icon(Icons.play_circle_rounded, color: Color(0xFFFFE08A), size: 72),
              Text(baslik, textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Baloo', color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
              Text('${sec.length} an · yaklaşık ${sureMetni(Duration(seconds: sec.length * 4 + 60))}', style: const TextStyle(color: Colors.white70)),
            ]),
          ),
          const SizedBox(height: 14),
          Kart(
            ic: const EdgeInsets.symmetric(vertical: 4),
            child: Column(children: [
              ListTile(leading: const Icon(Icons.title_rounded, color: R.pembe), title: const Text('Başlık'), subtitle: Text(baslik), onTap: () async {
                final m = await metinSor(context, 'Film başlığı', 'Örneğin: Efe’nin ilk yaşı', ilk: baslik);
                if (m != null) await yaz({'baslik': m});
              }),
              ListTile(leading: const Icon(Icons.auto_awesome_rounded, color: R.lavanta), title: Text(elle == null ? 'Anlar otomatik seçiliyor' : 'Anları siz seçtiniz'), subtitle: Text(elle == null ? 'Düzenlemek için aşağıdan sıralayın ya da çıkarın' : 'Otomatik seçime dönmek için dokunun'), onTap: elle == null ? null : () => yaz({'secim': null})),
            ]),
          ),
          const SizedBox(height: 14),
          Text('Müzik', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Secim(_muzik, muz, (x) => yaz({'muzik': x})),
          Bolum('Anlar', eylem: 'An ekle', onTap: () async {
            final kalan = hepsi.values.where((a) => (a.metin('foto').isNotEmpty || a.metin('video').isNotEmpty) && !sec.any((s) => s.id == a.id)).toList();
            if (kalan.isEmpty) return bilgi(context, 'Bütün anılar zaten filmde.');
            final id = await altPanel<String>(context, (x) => Wrap(spacing: 8, runSpacing: 8, children: [for (final a in kalan) GestureDetector(onTap: () => Navigator.pop(x, a.id), child: ClipRRect(borderRadius: BorderRadius.circular(16), child: SizedBox(width: 96, height: 96, child: _Minik(a))))]));
            if (id != null) await yaz({'secim': [...sec.map((s) => s.id), id]});
          }),
          const Text('Sırayı değiştirmek için basılı tutup sürükleyin.', style: TextStyle(color: R.soluk)),
        ]),
      ),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 40),
        sliver: SliverReorderableList(
          itemCount: sec.length,
          onReorderItem: (a, b) {
            final l = [for (final s in sec) s.id];
            final x = l.removeAt(a);
            l.insert(b, x);
            yaz({'secim': l});
          },
          itemBuilder: (_, i) => ReorderableDelayedDragStartListener(
            key: ValueKey(sec[i].id),
            index: i,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Kart(
                kose: 18,
                ic: const EdgeInsets.all(8),
                child: Row(children: [
                  ClipRRect(borderRadius: BorderRadius.circular(12), child: SizedBox(width: 56, height: 56, child: _Minik(sec[i]))),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(sec[i].metin('ad').isEmpty ? (ilkler[sec[i].metin('ilk')] ?? 'Anı') : sec[i].metin('ad'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)), Text(tarih(sec[i].t), style: Theme.of(context).textTheme.bodySmall)])),
                  IconButton(tooltip: 'Filmden çıkar', onPressed: () => yaz({'secim': [for (final s in sec) if (s.id != sec[i].id) s.id]}), icon: const Icon(Icons.remove_circle_outline_rounded, color: R.soluk)),
                ]),
              ),
            ),
          ),
        ),
      ),
    ]);
  }
}

class _Minik extends StatelessWidget {
  final Kayit a;
  const _Minik(this.a);
  @override
  Widget build(BuildContext context) => a.metin('foto').isNotEmpty ? FotoGorsel(a.metin('foto'), onbellek: 280) : const ColoredBox(color: Color(0xFF4A4354), child: Icon(Icons.videocam_rounded, color: Colors.white));
}

class FilmOynatici extends ConsumerStatefulWidget {
  final List<Kayit> l;
  final String baslik, muzik;
  const FilmOynatici(this.l, this.baslik, this.muzik, {super.key});
  @override
  ConsumerState<FilmOynatici> createState() => _FilmOynaticiState();
}

class _FilmOynaticiState extends ConsumerState<FilmOynatici> {
  int _i = -1;
  Timer? _z;
  VideoPlayerController? _v;
  bool _dur = false, _muzikBasladi = false;
  late final SesCalar _ses = ref.read(sesProvider.notifier);

  @override
  void initState() {
    super.initState();
    if (widget.muzik.isNotEmpty) {
      ref.listenManual(katalogProvider, fireImmediately: true, (_, k) {
        for (final o in k.value?.ses ?? const <SesOge>[]) {
          if (o.id == widget.muzik && !_muzikBasladi) {
            _muzikBasladi = true;
            Future.microtask(() => _ses.cal(o));
          }
        }
      });
    }
    _z = Timer(const Duration(milliseconds: 3200), _ileri);
  }

  Future<void> _ileri() async {
    _z?.cancel();
    final eski = _v;
    _v = null;
    if (!mounted) return;
    setState(() => _i++);
    await eski?.dispose();
    if (!mounted || _i >= widget.l.length) return;
    final k = widget.l[_i];
    var sure = 4200;
    if (k.metin('video').isNotEmpty) {
      final f = ref.read(fotoProvider).video(k.metin('video'));
      if (await f.exists()) {
        final c = VideoPlayerController.file(f, videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true));
        try {
          await c.initialize();
          await c.setVolume(0);
          await c.play();
          sure = c.value.duration.inMilliseconds.clamp(2500, 8000);
          if (mounted) setState(() => _v = c);
        } catch (_) {
          await c.dispose();
        }
      } else {
        sure = 10;
      }
    }
    if (mounted && !_dur) _z = Timer(Duration(milliseconds: sure), _ileri);
  }

  @override
  void dispose() {
    _z?.cancel();
    _v?.dispose();
    Future.microtask(_ses.kapat);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final son = _i >= widget.l.length;
    final k = _i >= 0 && !son ? widget.l[_i] : null;
    final dogum = ref.read(depoProvider.notifier).dogum;
    return Scaffold(
      backgroundColor: const Color(0xFF241D33),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (son) return;
          setState(() => _dur = !_dur);
          if (_dur) {
            _z?.cancel();
            _v?.pause();
          } else {
            _v?.play();
            _z = Timer(const Duration(milliseconds: 1500), _ileri);
          }
        },
        child: Stack(fit: StackFit.expand, children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 900),
            child: k == null
                ? Center(
                    key: ValueKey('y$_i'),
                    child: Padding(
                      padding: const EdgeInsets.all(30),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Image.asset('assets/amblem.png', width: 130),
                        const SizedBox(height: 24),
                        Text(son ? 'Birlikte büyüyoruz' : widget.baslik, textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Baloo', color: Colors.white, fontSize: 32, height: 1.2, fontWeight: FontWeight.w700)),
                        if (son) ...[const SizedBox(height: 24), FilledButton(onPressed: () => setState(() => (_i = -1, _z = Timer(const Duration(seconds: 2), _ileri))), child: const Text('Yeniden izle')), TextButton(onPressed: () => Navigator.pop(context), child: const Text('Kapat', style: TextStyle(color: Colors.white)))],
                      ]),
                    ),
                  )
                : Stack(
                    key: ValueKey(k.id),
                    fit: StackFit.expand,
                    children: [
                      if (_v != null)
                        Center(child: AspectRatio(aspectRatio: _v!.value.aspectRatio, child: VideoPlayer(_v!)))
                      else if (k.metin('foto').isNotEmpty)
                        TweenAnimationBuilder<double>(tween: Tween(begin: 1.0, end: 1.12), duration: const Duration(milliseconds: 5400), builder: (_, s, w) => Transform.scale(scale: s, alignment: _i.isEven ? Alignment.topLeft : Alignment.bottomRight, child: w), child: FotoGorsel(k.metin('foto'), fit: BoxFit.contain)),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(26, 70, 26, 54),
                          decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00241D33), Color(0xDD241D33)])),
                          child: Column(children: [
                            Text(k.metin('ad').isNotEmpty ? k.metin('ad') : (k.metin('ilk') == 'genel' ? '' : ilkler[k.metin('ilk')] ?? ''), textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Baloo', color: Colors.white, fontSize: 25, height: 1.2, fontWeight: FontWeight.w700)),
                            Text(dogum == null || k.t.isBefore(gunBasi(dogum)) ? tarih(k.t) : yasMetni(dogum, k.t), style: const TextStyle(color: Color(0xFFFFD6E1), fontWeight: FontWeight.w700)),
                          ]),
                        ),
                      ),
                    ],
                  ),
          ),
          if (_dur && !son) const Center(child: Icon(Icons.play_circle_rounded, color: Colors.white70, size: 88)),
          Positioned(top: 0, right: 8, child: SafeArea(child: IconButton(tooltip: 'Kapat', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded, color: Colors.white, size: 30)))),
        ]),
      ),
    );
  }
}
