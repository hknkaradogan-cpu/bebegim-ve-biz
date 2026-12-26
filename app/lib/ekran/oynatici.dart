import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../servis/icerik.dart';
import '../servis/ses_calar.dart';
import '../tema.dart';
import 'ortak.dart';
import 'videolar.dart';

class Oynatici extends ConsumerStatefulWidget {
  final VideoOge v;
  const Oynatici(this.v, {super.key});
  @override
  ConsumerState<Oynatici> createState() => _OynaticiState();
}

class _OynaticiState extends ConsumerState<Oynatici> {
  VideoPlayerController? _c;
  late final Izleme _iz = ref.read(izlemeProvider.notifier);
  double? _ind = 0;
  String? _hata;
  bool _tam = false, _kumanda = true;
  Timer? _gizle;
  int _sonYazilan = -1;

  VideoOge get v => widget.v;

  @override
  void initState() {
    super.initState();
    _ac();
  }

  Future<void> _ac() async {
    setState(() {
      _ind = 0;
      _hata = null;
    });
    try {
      if (ref.read(sesProvider).oge != null) await ref.read(sesProvider.notifier).kapat();
      final f = await ref.read(medyaProvider).indir(v.id, 'mp4', v.url, (x) {
        if (mounted) setState(() => _ind = x);
      });
      if (!mounted) return;
      final c = VideoPlayerController.file(f);
      await c.initialize();
      if (!mounted) {
        await c.dispose();
        return;
      }
      final y = _iz.yer(v.id);
      if (y > 3 && y < c.value.duration.inSeconds - 4) await c.seekTo(Duration(seconds: y));
      c.addListener(_dinle);
      setState(() {
        _c = c;
        _ind = null;
      });
      _iz.izlendi(v.id);
      await c.play();
      _gizleSonra();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _hata = 'Video açılamadı. İnternet bağlantınızı kontrol edip yeniden deneyin.';
        _ind = null;
      });
    }
  }

  void _dinle() {
    final d = _c!.value;
    final s = d.position.inSeconds;
    if (s != _sonYazilan && s % 3 == 0) {
      _sonYazilan = s;
      _iz.yerYaz(v.id, s >= d.duration.inSeconds - 3 ? 0 : s);
    }
    if (d.isCompleted && !_kumanda && mounted) setState(() => _kumanda = true);
  }

  void _gizleSonra() {
    _gizle?.cancel();
    _gizle = Timer(const Duration(seconds: 3), () {
      if (mounted && (_c?.value.isPlaying ?? false)) setState(() => _kumanda = false);
    });
  }

  Future<void> _tamEkran(bool a) async {
    setState(() => _tam = a);
    await SystemChrome.setPreferredOrientations(a ? [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight] : [DeviceOrientation.portraitUp]);
    await SystemChrome.setEnabledSystemUIMode(a ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge);
  }

  @override
  void dispose() {
    _gizle?.cancel();
    _c?.removeListener(_dinle);
    _c?.dispose();
    if (_tam) {
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    super.dispose();
  }

  Widget _oynat() {
    final c = _c;
    if (c == null) {
      return AspectRatio(
        aspectRatio: 16 / 9,
        child: Stack(fit: StackFit.expand, children: [
          Kapak(v),
          const ColoredBox(color: Color(0x992B2233)),
          Center(
            child: _hata != null
                ? Padding(padding: const EdgeInsets.all(16), child: Column(mainAxisSize: MainAxisSize.min, children: [Text(_hata!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)), const SizedBox(height: 10), FilledButton(onPressed: _ac, child: const Text('Yeniden dene'))]))
                : Column(mainAxisSize: MainAxisSize.min, children: [CircularProgressIndicator(value: (_ind ?? 0) > 0 && _ind! < 1 ? _ind : null, color: Colors.white), const SizedBox(height: 12), Text((_ind ?? 0) > 0 ? 'İndiriliyor %${(_ind! * 100).round()}' : 'Hazırlanıyor', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700))]),
          ),
        ]),
      );
    }
    return AspectRatio(
      aspectRatio: c.value.aspectRatio,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          setState(() => _kumanda = !_kumanda);
          if (_kumanda) _gizleSonra();
        },
        child: Stack(fit: StackFit.expand, children: [
          VideoPlayer(c),
          AnimatedOpacity(
            opacity: _kumanda ? 1 : 0,
            duration: const Duration(milliseconds: 220),
            child: IgnorePointer(
              ignoring: !_kumanda,
              child: DecoratedBox(
                decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x552B2233), Color(0x222B2233), Color(0xAA2B2233)])),
                child: ValueListenableBuilder(
                  valueListenable: c,
                  builder: (_, d, _) {
                    void git(int s) {
                      final h = d.position + Duration(seconds: s);
                      c.seekTo(h < Duration.zero ? Duration.zero : (h > d.duration ? d.duration : h));
                      _gizleSonra();
                    }

                    return Stack(children: [
                      Center(
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(tooltip: '10 saniye geri', iconSize: 38, color: Colors.white, onPressed: () => git(-10), icon: const Icon(Icons.replay_10_rounded)),
                          const SizedBox(width: 12),
                          IconButton(
                            tooltip: d.isPlaying ? 'Duraklat' : 'Oynat',
                            iconSize: 66,
                            color: Colors.white,
                            onPressed: () {
                              d.isPlaying ? c.pause() : c.play();
                              _gizleSonra();
                            },
                            icon: Icon(d.isPlaying ? Icons.pause_circle_rounded : (d.isCompleted ? Icons.replay_circle_filled_rounded : Icons.play_circle_rounded)),
                          ),
                          const SizedBox(width: 12),
                          IconButton(tooltip: '10 saniye ileri', iconSize: 38, color: Colors.white, onPressed: () => git(10), icon: const Icon(Icons.forward_10_rounded)),
                        ]),
                      ),
                      Positioned(
                        left: 12,
                        right: 0,
                        bottom: 0,
                        child: Row(children: [
                          Text(dakika(d.position.inSeconds), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                          Expanded(child: Slider(value: d.position.inMilliseconds.clamp(0, d.duration.inMilliseconds).toDouble(), max: d.duration.inMilliseconds.toDouble().clamp(1, double.infinity), onChanged: (x) => c.seekTo(Duration(milliseconds: x.round())), onChangeEnd: (_) => _gizleSonra(), activeColor: Colors.white, inactiveColor: Colors.white38)),
                          Text(dakika(d.duration.inSeconds), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                          IconButton(tooltip: _tam ? 'Tam ekrandan çık' : 'Tam ekran', color: Colors.white, onPressed: () => _tamEkran(!_tam), icon: Icon(_tam ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded, size: 30)),
                        ]),
                      ),
                    ]);
                  },
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(izlemeProvider);
    if (_tam) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (p, _) {
          if (!p) _tamEkran(false);
        },
        child: Scaffold(backgroundColor: Colors.black, body: Center(child: _oynat())),
      );
    }
    final diger = (ref.watch(katalogProvider).value?.video ?? []).where((x) => x.kat == v.kat && x.id != v.id).take(8).toList();
    final fav = _iz.favori(v.id);
    return Scaffold(
      appBar: AppBar(title: Text(videoKat[v.kat] ?? 'Video'), actions: [IconButton(tooltip: fav ? 'Favorilerden çıkar' : 'Favorilere ekle', onPressed: () => _iz.favoriDegis(v.id), icon: Icon(fav ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: R.pembe))]),
      body: ListView(padding: const EdgeInsets.only(bottom: 30), children: [
        _oynat(),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(v.ad, style: Theme.of(context).textTheme.headlineSmall),
            Text('${dakika(v.sure)} · ${v.ay >= 24 ? '${v.ay ~/ 12} yaş ve üzeri' : '${v.ay}–${v.enCok} ay'}', style: const TextStyle(color: R.soluk, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Text(v.acik, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 12),
            Text(['Kaynak: ${v.kaynak}', if (v.uzman.isNotEmpty) 'Uzman: ${v.uzman}', if (v.yayin.isNotEmpty) 'Yayın tarihi: ${v.yayin}'].join('\n'), style: Theme.of(context).textTheme.bodySmall),
            if (uzmanKat.contains(v.kat)) const Padding(padding: EdgeInsets.only(top: 10), child: Text('Bu içerik doktor tavsiyesinin yerine geçmez.', style: TextStyle(color: R.turuncu, fontWeight: FontWeight.w700))),
            if (diger.isNotEmpty) const Bolum('Benzer videolar'),
            for (final x in diger)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Kart(
                  kose: 20,
                  ic: const EdgeInsets.all(8),
                  onTap: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => Oynatici(x))),
                  child: Row(children: [ClipRRect(borderRadius: BorderRadius.circular(14), child: SizedBox(width: 118, height: 66, child: Kapak(x))), const SizedBox(width: 12), Expanded(child: Text(x.ad, style: const TextStyle(fontWeight: FontWeight.w700)))]),
                ),
              ),
          ]),
        ),
      ]),
    );
  }
}
