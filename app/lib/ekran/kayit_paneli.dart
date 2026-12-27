import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../servis/ses_komut.dart';
import '../tema.dart';
import '../veri/depo.dart';
import '../veri/kayit.dart';
import '../veri/sabitler.dart';
import '../veri/yardim.dart';
import 'ortak.dart';

String kayitAyrinti(Kayit k) {
  final p = <String>[];
  if (k.metin('tip') == 'uyku') {
    final b = k.zaman('bitis');
    p.add(b == null ? 'Uyuyor' : '${sureMetni(b.difference(k.t))} · ${saat(k.t)}–${saat(b)}');
  }
  final m = k.sayi('miktar');
  if (m != null) p.add('$m ml');
  final s = k.sayi('sure');
  if (s != null) p.add('$s dk');
  final t = const {'sol': 'Sol', 'sag': 'Sağ', 'iki': 'İki taraf'}[k.metin('taraf')];
  if (t != null) p.add(t);
  final a = const {'cis': 'Çiş', 'kaka': 'Kaka', 'ikisi': 'Çiş ve kaka'}[k.metin('alt')];
  if (a != null) p.add(a);
  if (k.metin('not').isNotEmpty) p.add(k.metin('not'));
  return p.join(' · ');
}

/// Tek dokunuşla kaydeder; ayrıntı isteyen "Ayrıntı ekle"ye dokunur.
Future<void> hizliKayit(BuildContext c, WidgetRef ref, String tip) async {
  final d = ref.read(depoProvider.notifier);
  final an = DateTime.now().millisecondsSinceEpoch;
  if (tip == 'uyku') {
    final u = d.suruyorUyku;
    if (u != null) {
      final k = await d.guncelle(u, {'bitis': an});
      if (c.mounted) bilgi(c, 'Uyandı. ${sureMetni(DateTime.now().difference(u.t))} uyudu.', eylem: 'Düzenle', onTap: () => kayitPaneli(c, ref, k: k));
      return;
    }
  }
  final k = await d.kaydet('takip', {'tip': tip, 't': an});
  if (c.mounted) bilgi(c, tip == 'uyku' ? 'Uyku başladı.' : '${tipler[tip]!.ad} kaydedildi.', eylem: 'Ayrıntı ekle', onTap: () => kayitPaneli(c, ref, k: k));
}

Future<void> beslenmeSec(BuildContext c, WidgetRef ref) async {
  final t = await altPanel<String>(
    c,
    (x) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Beslenme', style: Theme.of(x).textTheme.titleLarge),
      const SizedBox(height: 14),
      Row(children: [
        for (final i in const ['anne_sutu', 'mama', 'ek_gida'])
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: Kart(renk: tipler[i]!.zemin, ic: const EdgeInsets.symmetric(vertical: 18, horizontal: 6), onTap: () => Navigator.pop(x, i), child: Column(children: [Ikon(i == 'mama' ? 'biberon' : i, boy: 52), const SizedBox(height: 8), Text(tipler[i]!.ad, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700, color: tipler[i]!.renk))])),
            ),
          ),
      ]),
    ]),
  );
  if (t != null && c.mounted) await hizliKayit(c, ref, t);
}

Future<void> kayitPaneli(BuildContext c, WidgetRef ref, {Kayit? k, String? tip, Komut? komut}) => altPanel(c, (_) => _KayitFormu(k: k, tip: tip ?? k?.metin('tip') ?? komut?.tip ?? 'anne_sutu', komut: komut));

class _KayitFormu extends ConsumerStatefulWidget {
  final Kayit? k;
  final String tip;
  final Komut? komut;
  const _KayitFormu({this.k, required this.tip, this.komut});
  @override
  ConsumerState<_KayitFormu> createState() => _KayitFormuState();
}

class _KayitFormuState extends ConsumerState<_KayitFormu> {
  late String tip = widget.tip;
  late DateTime t = widget.k?.t ?? widget.komut?.t ?? DateTime.now();
  late DateTime? bitis = widget.k?.zaman('bitis');
  late final Map<String, dynamic> v = {...?widget.k?.veri, ...?widget.komut?.ek};
  late final _not = TextEditingController(text: (v['not'] ?? '').toString());
  late final _ml = TextEditingController(text: v['miktar']?.toString() ?? '');
  late final _dk = TextEditingController(text: v['sure']?.toString() ?? '');

  @override
  void dispose() {
    _not.dispose();
    _ml.dispose();
    _dk.dispose();
    super.dispose();
  }

  Future<void> _kaydet() async {
    if (tip == 'uyku' && bitis != null && !bitis!.isAfter(t)) {
      bilgi(context, 'Uyanma saati uyku saatinden sonra olmalı.');
      return;
    }
    final d = ref.read(depoProvider.notifier);
    final besin = tip == 'anne_sutu' || tip == 'mama';
    await d.kaydet('takip', {
      'tip': tip,
      't': t.millisecondsSinceEpoch,
      if (tip == 'uyku') 'bitis': bitis?.millisecondsSinceEpoch,
      if (besin) 'miktar': int.tryParse(_ml.text.trim()),
      if (tip == 'anne_sutu') 'sure': int.tryParse(_dk.text.trim()),
      if (tip == 'anne_sutu') 'taraf': v['taraf'],
      if (tip == 'bez') 'alt': v['alt'],
      if (_not.text.trim().isNotEmpty) 'not': _not.text.trim(),
    }, id: widget.k?.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Row(children: [
        Ikon(tip == 'mama' ? 'biberon' : tip, boy: 34, zemin: tipler[tip]!.zemin),
        const SizedBox(width: 12),
        Expanded(child: Text(widget.k == null ? 'Yeni kayıt' : 'Kaydı düzenle', style: tt.titleLarge)),
        if (widget.k != null)
          IconButton(
            tooltip: 'Kaydı sil',
            icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFC93A4E)),
            onPressed: () async {
              final d = ref.read(depoProvider.notifier);
              final sm = ScaffoldMessenger.of(context);
              await d.sil(widget.k!);
              if (context.mounted) Navigator.pop(context);
              sm.showSnackBar(SnackBar(content: const Text('Kayıt silindi.'), persist: false, action: SnackBarAction(label: 'Geri al', onPressed: () => d.geriAl(widget.k!))));
            },
          ),
      ]),
      if (widget.komut != null) const Padding(padding: EdgeInsets.only(top: 8), child: Text('Doğru anladıysam “Kaydet”e dokunun.', style: TextStyle(color: R.soluk))),
      const SizedBox(height: 14),
      Secim({for (final e in tipler.values) e.id: e.ad}, tip, (x) => setState(() => tip = x)),
      const SizedBox(height: 14),
      ZamanSatiri(tip == 'uyku' ? 'Uyudu' : 'Zaman', t, (x) => setState(() => t = x)),
      if (tip == 'uyku') ...[
        const SizedBox(height: 10),
        ZamanSatiri('Uyandı', bitis, (x) => setState(() => bitis = x)),
        if (bitis != null) Align(alignment: Alignment.centerRight, child: TextButton(onPressed: () => setState(() => bitis = null), child: const Text('Hâlâ uyuyor'))),
      ],
      if (tip == 'anne_sutu') ...[
        const SizedBox(height: 14),
        Secim(const {'sol': 'Sol', 'sag': 'Sağ', 'iki': 'İki taraf'}, v['taraf'] as String?, (x) => setState(() => v['taraf'] = v['taraf'] == x ? null : x)),
      ],
      if (tip == 'bez') ...[
        const SizedBox(height: 14),
        Secim(const {'cis': 'Çiş', 'kaka': 'Kaka', 'ikisi': 'İkisi de'}, v['alt'] as String?, (x) => setState(() => v['alt'] = v['alt'] == x ? null : x)),
      ],
      if (tip == 'anne_sutu' || tip == 'mama') ...[
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: TextField(controller: _ml, keyboardType: TextInputType.number, maxLength: 4, decoration: const InputDecoration(labelText: 'Miktar', suffixText: 'ml', counterText: ''))),
          if (tip == 'anne_sutu') ...[const SizedBox(width: 12), Expanded(child: TextField(controller: _dk, keyboardType: TextInputType.number, maxLength: 3, decoration: const InputDecoration(labelText: 'Süre', suffixText: 'dk', counterText: '')))],
        ]),
      ],
      const SizedBox(height: 14),
      TextField(controller: _not, textCapitalization: TextCapitalization.sentences, minLines: 1, maxLines: 4, maxLength: 500, decoration: const InputDecoration(labelText: 'Not (isteğe bağlı)', counterText: '')),
      const SizedBox(height: 18),
      FilledButton(onPressed: _kaydet, child: const Text('Kaydet')),
    ]);
  }
}

// ---------------------------------------------------------------- sesle kayıt
Future<void> sesliKayit(BuildContext c, WidgetRef ref) async {
  final m = await altPanel<String>(c, (_) => kIsWeb ? const _Yaz() : const _Dinle());
  if (m == null || m.trim().isEmpty || !c.mounted) return;
  final k = komutCoz(m);
  if (k == null) {
    bilgi(c, '“$m” kaydını anlayamadım. Örnek: “120 ml mama içti”.');
    return;
  }
  if (k.uyandi) {
    final u = ref.read(depoProvider.notifier).suruyorUyku;
    if (u == null) {
      bilgi(c, 'Devam eden bir uyku kaydı yok.');
      return;
    }
    if (await onay(c, 'Uyandı olarak kaydedilsin mi?', 'Duyduğum: “$m”\nUyanma saati: ${tarihSaat(k.t)}', evet: 'Kaydet', tehlike: false)) {
      await ref.read(depoProvider.notifier).guncelle(u, {'bitis': (k.t.isAfter(u.t) ? k.t : DateTime.now()).millisecondsSinceEpoch});
    }
    return;
  }
  await kayitPaneli(c, ref, komut: k);
}

/// Tarayıcıda mikrofon yerine klavye açılır; iPhone klavyesindeki mikrofonla da söylenebilir.
class _Yaz extends StatefulWidget {
  const _Yaz();
  @override
  State<_Yaz> createState() => _YazState();
}

class _YazState extends State<_Yaz> {
  final _c = TextEditingController();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Hızlı kayıt', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 6),
        const Text('Yazın ya da klavyedeki mikrofona dokunup söyleyin.', style: TextStyle(color: R.soluk)),
        const SizedBox(height: 14),
        TextField(controller: _c, autofocus: true, maxLength: 200, onSubmitted: (x) => Navigator.pop(context, x), decoration: const InputDecoration(hintText: 'Yarım saat önce 120 ml mama içti', counterText: '')),
        const SizedBox(height: 14),
        FilledButton(onPressed: () => Navigator.pop(context, _c.text), child: const Text('Devam')),
      ]);
}

class _Dinle extends StatefulWidget {
  const _Dinle();
  @override
  State<_Dinle> createState() => _DinleState();
}

class _DinleState extends State<_Dinle> {
  final _s = SpeechToText();
  String _m = '';
  String? _hata;
  bool _dinliyor = false, _kapandi = false;

  @override
  void initState() {
    super.initState();
    _basla();
  }

  Future<void> _basla() async {
    setState(() {
      _hata = null;
      _m = '';
    });
    try {
      final v = await _s.initialize(
        onError: (_) {
          if (!mounted) return;
          setState(() {
            _dinliyor = false;
            _hata = _m.isEmpty ? 'Sizi duyamadım. Yeniden deneyin.' : null;
          });
        },
        onStatus: (d) {
          if (mounted) setState(() => _dinliyor = d == 'listening');
        },
      );
      if (!v) {
        if (mounted) setState(() => _hata = 'Konuşma tanıma kullanılamıyor. Telefon ayarlarından mikrofon iznini kontrol edin.');
        return;
      }
      await _s.listen(
        onResult: (r) {
          if (!mounted) return;
          setState(() => _m = r.recognizedWords);
          if (r.finalResult && _m.trim().isNotEmpty) _bitir();
        },
        listenOptions: SpeechListenOptions(localeId: 'tr_TR', listenFor: const Duration(seconds: 25), pauseFor: const Duration(seconds: 4), partialResults: true, cancelOnError: true),
      );
    } catch (_) {
      if (mounted) setState(() => _hata = 'Mikrofon açılamadı. Telefon ayarlarından izin verin.');
    }
  }

  void _bitir() {
    if (_kapandi) return;
    _kapandi = true;
    Navigator.pop(context, _m);
  }

  @override
  void dispose() {
    _s.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        Text(_dinliyor ? 'Dinliyorum…' : 'Sesli kayıt', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 18),
        AnimatedContainer(duration: const Duration(milliseconds: 400), width: _dinliyor ? 132 : 112, height: _dinliyor ? 132 : 112, alignment: Alignment.center, decoration: BoxDecoration(shape: BoxShape.circle, color: _dinliyor ? const Color(0xFFDCCDFF) : R.lavantaAcik), child: const Ikon('ses', boy: 66)),
        const SizedBox(height: 18),
        Text(_hata ?? (_m.isEmpty ? '“Yarım saat önce 120 ml mama içti”\n“Şimdi uyudu” · “Bezini değiştirdim, kaka”' : '“$_m”'), textAlign: TextAlign.center, style: TextStyle(fontSize: _m.isEmpty ? 15 : 19, color: _hata != null ? const Color(0xFFC93A4E) : (_m.isEmpty ? R.soluk : R.metin), fontWeight: FontWeight.w700)),
        const SizedBox(height: 20),
        if (_m.trim().isNotEmpty) SizedBox(width: double.infinity, child: FilledButton(onPressed: _bitir, child: const Text('Tamam'))) else if (!_dinliyor) SizedBox(width: double.infinity, child: FilledButton(onPressed: _basla, child: const Text('Yeniden dene'))),
        const SizedBox(height: 6),
        const Text('Konuşma, telefonunuzun konuşma tanıma hizmetiyle metne çevrilir.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: R.soluk)),
      ]);
}
