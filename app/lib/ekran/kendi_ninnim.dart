import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:record/record.dart';

import '../servis/foto.dart';
import '../servis/icerik.dart';
import '../servis/io.dart';
import '../servis/ses_calar.dart';
import '../tema.dart';
import '../veri/depo.dart';
import '../veri/yardim.dart';
import 'gelisim.dart' show metinSor;
import 'ortak.dart';
import 'videolar.dart';

/// Anne ve babanın kendi sesiyle kaydettiği ninniler. Dosyalar yalnızca bu telefonda durur.
final kendiNinniProvider = NotifierProvider<KendiNinni, List<SesOge>>(KendiNinni.new);

class KendiNinni extends Notifier<List<SesOge>> {
  Directory get _k => Directory(p.join(ref.read(klasorProvider).path, 'kendi'));

  @override
  List<SesOge> build() {
    try {
      final l = jsonDecode(ref.read(ayarProvider).getString('kendiNinni') ?? '[]') as List;
      // Yol her açılışta yeniden kurulur: iOS uygulama klasörünün adı güncellemede değişebilir.
      return [for (final j in l) if (File(p.join(_k.path, '${j['id']}.m4a')).existsSync()) SesOge(Map.from(j as Map), yol: p.join(_k.path, '${j['id']}.m4a'))];
    } catch (_) {
      return [];
    }
  }

  Future<void> _yaz(List<SesOge> l) async {
    state = l;
    await ref.read(ayarProvider).setString('kendiNinni', jsonEncode([for (final o in l) {'id': o.id, 'ad': o.ad, 'kat': 'kendi', 'acik': o.acik, 'kaynak': '', 'sure': o.sure}]));
  }

  Future<String> yeniYol() async {
    await _k.create(recursive: true);
    return p.join(_k.path, 'k${DateTime.now().millisecondsSinceEpoch}.m4a');
  }

  Future<void> ekle(String yol, String ad, int sure, String kim) => _yaz([SesOge({'id': p.basenameWithoutExtension(yol), 'ad': ad, 'kat': 'kendi', 'acik': '${kim.isEmpty ? 'Kendi sesiniz' : kim} · ${tarih(DateTime.now())}', 'kaynak': '', 'sure': sure}, yol: yol), ...state]);

  Future<void> sil(SesOge o) async {
    if (ref.read(sesProvider).oge?.id == o.id) await ref.read(sesProvider.notifier).kapat();
    await _yaz([for (final x in state) if (x.id != o.id) x]);
    final f = File(o.yol);
    if (await f.exists()) await f.delete();
  }
}

class KendiNinniBolumu extends ConsumerWidget {
  const KendiNinniBolumu({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ref.watch(kendiNinniProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Bolum('Kendi sesinizle'),
      for (final o in l) SesSatir(o, sil: () async {
        if (await onay(context, 'Kayıt silinsin mi?', '“${o.ad}” bu telefondan kalıcı olarak silinir.')) await ref.read(kendiNinniProvider.notifier).sil(o);
      }),
      Kart(
        renk: R.pembeAcik,
        kose: 20,
        onTap: () => sayfa(context, const NinniKayitEkrani()),
        child: const Row(children: [Icon(Icons.mic_rounded, color: R.pembe, size: 30), SizedBox(width: 14), Expanded(child: Text('Ninninizi kaydedin. Bebeğiniz siz yanında yokken de sesinizi duysun.', style: TextStyle(fontWeight: FontWeight.w700))), Icon(Icons.chevron_right_rounded, color: R.pembe)]),
      ),
    ]);
  }
}

class NinniKayitEkrani extends ConsumerStatefulWidget {
  const NinniKayitEkrani({super.key});
  @override
  ConsumerState<NinniKayitEkrani> createState() => _NinniKayitEkraniState();
}

class _NinniKayitEkraniState extends ConsumerState<NinniKayitEkrani> {
  /// Kayıt başlayınca oluşturulur; ekranı açmak mikrofona dokunmaz.
  AudioRecorder? _r;
  Timer? _z;
  String? _yol;
  int _sn = 0;
  bool _kayit = false, _mesgul = false;
  SesOge? _soz;
  static const _en = 600;

  @override
  void dispose() {
    _z?.cancel();
    final y = _yol;
    // Kaydedilmeden çıkılırsa yarım dosya bırakılmaz.
    unawaited(() async {
      try {
        if (_kayit) await _r?.stop();
        await _r?.dispose();
        if (y != null && await File(y).exists()) await File(y).delete();
      } catch (_) {}
    }());
    super.dispose();
  }

  Future<void> _basla() async {
    if (_mesgul) return;
    _mesgul = true;
    try {
      final r = _r ??= AudioRecorder();
      if (!await r.hasPermission()) {
        if (mounted) bilgi(context, 'Kayıt için telefon ayarlarından mikrofon izni verin.');
        return;
      }
      if (ref.read(sesProvider).oge != null) await ref.read(sesProvider.notifier).kapat();
      final y = await ref.read(kendiNinniProvider.notifier).yeniYol();
      await r.start(const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 96000, sampleRate: 44100, numChannels: 1), path: y);
      _yol = y;
      _z = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _sn++);
        if (_sn >= _en) _bitir();
      });
      if (mounted) {
        setState(() {
          _sn = 0;
          _kayit = true;
        });
      }
    } catch (_) {
      if (mounted) bilgi(context, 'Kayıt başlatılamadı. Mikrofonu kullanan başka uygulamayı kapatıp yeniden deneyin.');
    } finally {
      _mesgul = false;
    }
  }

  Future<void> _bitir() async {
    if (!_kayit || _mesgul) return;
    _mesgul = true;
    _z?.cancel();
    setState(() => _kayit = false);
    try {
      final y = await _r!.stop() ?? _yol!;
      if (!mounted) return;
      final d = ref.read(depoProvider.notifier);
      final ad = await metinSor(context, 'Ninninin adı', 'Örneğin: Annemin ninnisi', ilk: _soz?.ad ?? '');
      if (ad == null) {
        if (await File(y).exists()) await File(y).delete();
        _yol = null;
        if (mounted) {
          setState(() => _sn = 0);
          bilgi(context, 'Kayıt silindi.');
        }
        return;
      }
      _yol = null;
      await ref.read(kendiNinniProvider.notifier).ekle(y, ad.isEmpty ? 'Ninnimiz' : ad, _sn, d.kimAdi(d.benId));
      if (mounted) {
        bilgi(context, 'Ninniniz kaydedildi.');
        Navigator.pop(context);
      }
    } catch (_) {
      if (mounted) bilgi(context, 'Kayıt tamamlanamadı. Yeniden deneyin.');
    } finally {
      _mesgul = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final sozlu = (ref.watch(katalogProvider).value?.ses ?? const <SesOge>[]).where((s) => s.soz.isNotEmpty).toList();
    final gorulen = <String>{};
    final tek = [for (final s in sozlu) if (gorulen.add(s.soz)) s];
    return Scaffold(
      appBar: AppBar(title: const Text('Ninninizi kaydedin')),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 32), children: [
        Center(
          child: Semantics(
            button: true,
            label: _kayit ? 'Kaydı bitir' : 'Kaydı başlat',
            child: GestureDetector(
              onTap: _kayit ? _bitir : _basla,
              child: AnimatedContainer(duration: const Duration(milliseconds: 300), width: 132, height: 132, decoration: BoxDecoration(shape: BoxShape.circle, color: _kayit ? const Color(0xFFC93A4E) : R.pembe, boxShadow: [BoxShadow(color: R.pembe.withValues(alpha: _kayit ? .45 : .2), blurRadius: _kayit ? 34 : 14)]), child: Icon(_kayit ? Icons.stop_rounded : Icons.mic_rounded, color: Colors.white, size: 66)),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(_kayit ? dakika(_sn) : 'Başlamak için dokunun', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
        const Text('En fazla 10 dakika. Kayıt yalnızca bu telefonda durur.', textAlign: TextAlign.center, style: TextStyle(color: R.soluk)),
        if (tek.isNotEmpty) ...[
          const Bolum('Söz ister misiniz?'),
          Wrap(spacing: 8, runSpacing: 8, children: [for (final s in tek) ChoiceChip(label: Text(s.ad), selected: _soz?.id == s.id, onSelected: (_) => setState(() => _soz = _soz?.id == s.id ? null : s))]),
          if (_soz != null) Padding(padding: const EdgeInsets.only(top: 14), child: Kart(renk: R.lavantaAcik, child: Text(_soz!.soz, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, height: 1.6, fontWeight: FontWeight.w700)))),
        ],
      ]),
    );
  }
}
