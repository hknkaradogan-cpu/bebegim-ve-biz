import 'dart:async';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../servis/io.dart';
import '../servis/pdf.dart';
import '../servis/ses_calar.dart';
import '../tema.dart';
import '../veri/depo.dart';
import '../veri/kayit.dart';
import '../veri/plan.dart';
import '../veri/yardim.dart';
import 'kabuk.dart';
import 'ortak.dart';
import 'plan.dart';

/// Ana sayfadaki araç ızgarası.
class AracIzgara extends StatelessWidget {
  const AracIzgara({super.key});
  @override
  Widget build(BuildContext context) {
    Widget k(String ad, IconData i, Color z, Color r, Widget w) => Kart(
          kose: 20,
          ic: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          onTap: () => sayfa(context, w),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [IkonKutu(i, z, r, boy: 42), const SizedBox(height: 6), Text(ad, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, height: 1.15))]),
        );
    return Izgara(sutun: 3, boy: 112, children: [
      k('Acil durum', Icons.emergency_rounded, const Color(0xFFFFDDE1), const Color(0xFFC93A4E), const AcilEkrani()),
      k('Anne bölümü', Icons.favorite_rounded, R.pembeAcik, R.pembe, const AnneEkrani()),
      k('Emzirme sayacı', Icons.timer_rounded, R.lavantaAcik, R.lavanta, const EmzirmeEkrani()),
      k('Süt stoğu', Icons.kitchen_rounded, R.maviAcik, R.mavi, const SutEkrani()),
      k('Ateş ölçümü', Icons.thermostat_rounded, R.turuncuAcik, R.turuncu, const AtesEkrani()),
      k('Ek gıda', Icons.restaurant_rounded, R.mintAcik, R.mint, const GidaEkrani()),
      k('Haftalık özet', Icons.insights_rounded, R.lavantaAcik, R.lavanta, const OzetEkrani()),
      k('Doktor özeti', Icons.picture_as_pdf_rounded, R.maviAcik, R.mavi, const DoktorEkrani()),
      k('Gece lambası', Icons.nightlight_round, const Color(0xFFFFF0C9), R.turuncu, const LambaEkrani()),
    ]);
  }
}

// ---------------------------------------------------------------- emzirme sayacı
/// Sayaç telefon kapansa da sürer: başlangıç anı saklanır, süre ondan hesaplanır.
class EmzirmeEkrani extends ConsumerStatefulWidget {
  const EmzirmeEkrani({super.key});
  @override
  ConsumerState<EmzirmeEkrani> createState() => _EmzirmeEkraniState();
}

class _EmzirmeEkraniState extends ConsumerState<EmzirmeEkrani> {
  late final _a = ref.read(ayarProvider);
  late final Timer _z;
  String get _aktif => _a.getString('emz_aktif') ?? '';
  int _sn(String t) {
    final n = _a.getInt('emz_$t') ?? 0;
    if (_aktif != t) return n;
    return n + (DateTime.now().millisecondsSinceEpoch - (_a.getInt('emz_bas') ?? DateTime.now().millisecondsSinceEpoch)) ~/ 1000;
  }

  @override
  void initState() {
    super.initState();
    _z = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _aktif.isNotEmpty) setState(() {});
    });
  }

  @override
  void dispose() {
    _z.cancel();
    super.dispose();
  }

  Future<void> _dur() async {
    final t = _aktif;
    if (t.isEmpty) return;
    await _a.setInt('emz_$t', _sn(t));
    await _a.setString('emz_aktif', '');
  }

  Future<void> _bas(String t) async {
    final ayni = _aktif == t;
    await _dur();
    if (!ayni) {
      final an = DateTime.now().millisecondsSinceEpoch;
      if (_a.getInt('emz_ilk') == null) await _a.setInt('emz_ilk', an);
      await _a.setInt('emz_bas', an);
      await _a.setString('emz_aktif', t);
    }
    if (mounted) setState(() {});
  }

  Future<void> _sifirla() async {
    for (final k in const ['emz_sol', 'emz_sag', 'emz_aktif', 'emz_bas', 'emz_ilk']) {
      await _a.remove(k);
    }
    if (mounted) setState(() {});
  }

  Future<void> _kaydet() async {
    await _dur();
    final s = _sn('sol'), g = _sn('sag');
    final d = ref.read(depoProvider.notifier);
    await d.kaydet('takip', {'tip': 'anne_sutu', 't': _a.getInt('emz_ilk') ?? DateTime.now().millisecondsSinceEpoch, 'sure': ((s + g) / 60).ceil(), 'taraf': s > 0 && g > 0 ? 'iki' : (s > 0 ? 'sol' : 'sag'), if (s > 0 && g > 0) 'not': 'Sol ${(s / 60).ceil()} dk, sağ ${(g / 60).ceil()} dk'});
    await _sifirla();
    if (mounted) {
      bilgi(context, 'Emzirme kaydedildi.');
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.read(depoProvider.notifier);
    final son = d.sonTakip({'anne_sutu'});
    final t = const {'sol': 'sol', 'sag': 'sağ', 'iki': 'iki taraf'}[son?.metin('taraf')];
    String mm(int s) => '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
    final top = _sn('sol') + _sn('sag');
    Widget dugme(String k, String ad) {
      final ak = _aktif == k;
      return Expanded(
        child: Semantics(
          button: true,
          label: '$ad ${ak ? 'durdur' : 'başlat'}',
          child: Kart(
            renk: ak ? R.pembe : R.pembeAcik,
            kose: 32,
            ic: const EdgeInsets.symmetric(vertical: 30, horizontal: 8),
            onTap: () => _bas(k),
            child: Column(children: [
              Icon(ak ? Icons.pause_circle_rounded : Icons.play_circle_rounded, size: 64, color: ak ? Colors.white : R.pembe),
              const SizedBox(height: 10),
              Text(ad, style: TextStyle(fontFamily: 'Baloo', fontSize: 22, fontWeight: FontWeight.w700, color: ak ? Colors.white : R.pembe)),
              FittedBox(child: Text(mm(_sn(k)), style: TextStyle(fontFamily: 'Baloo', fontSize: 34, height: 1.2, fontWeight: FontWeight.w700, color: ak ? Colors.white : R.metin))),
            ]),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Emzirme sayacı')),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 30), children: [
        Text(son == null ? 'Başlamak için bir tarafa dokunun.' : 'Son emzirme: ${once(son.t)}${t == null ? '' : ' · $t'}', textAlign: TextAlign.center, style: const TextStyle(color: R.soluk, fontWeight: FontWeight.w700)),
        const SizedBox(height: 16),
        Row(children: [dugme('sol', 'Sol'), const SizedBox(width: 14), dugme('sag', 'Sağ')]),
        const SizedBox(height: 22),
        Text('Toplam ${mm(top)}', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 18),
        FilledButton(onPressed: top > 0 ? _kaydet : null, child: const Text('Bitir ve kaydet')),
        if (top > 0) TextButton(onPressed: _sifirla, child: const Text('Kaydetmeden sıfırla')),
        const SizedBox(height: 8),
        const Text('Ekranı kapatsanız da sayaç doğru sürer.', textAlign: TextAlign.center, style: TextStyle(color: R.soluk, fontSize: 13)),
      ]),
    );
  }
}

// ---------------------------------------------------------------- süt stoğu
DateTime sutSon(Kayit k) => k.t.add((sutYeri[k.metin('yer')] ?? sutYeri['dolap']!).$2);

class SutEkrani extends ConsumerWidget {
  const SutEkrani({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(depoProvider);
    final d = ref.read(depoProvider.notifier);
    final an = DateTime.now();
    final l = d.liste('sut')..sort((a, b) => sutSon(a).compareTo(sutSon(b)));
    final top = l.where((k) => sutSon(k).isAfter(an)).fold(0, (n, k) => n + (k.sayi('ml') ?? 0));
    return Scaffold(
      appBar: AppBar(title: const Text('Süt stoğu')),
      floatingActionButton: FloatingActionButton.extended(backgroundColor: R.pembe, foregroundColor: Colors.white, onPressed: () => altPanel(context, (_) => const _SutFormu()), icon: const Icon(Icons.add_rounded), label: const Text('Süt ekle')),
      body: l.isEmpty
          ? const BosDurum('koala', 'Saklanan süt yok', 'Sağdığınız sütü ekleyin; son kullanma zamanını uygulama hesaplar.')
          : ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 100), children: [
              Kart(renk: R.maviAcik, child: Row(children: [const IkonKutu(Icons.water_drop_rounded, Colors.white, R.mavi), const SizedBox(width: 14), Expanded(child: Text('$top ml kullanılabilir', style: Theme.of(context).textTheme.titleLarge))])),
              const Bolum('Önce bunları kullanın'),
              for (final k in l)
                Builder(builder: (_) {
                  final s = sutSon(k);
                  final bitti = !s.isAfter(an);
                  final kal = s.difference(an);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Kart(
                      kose: 20,
                      ic: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                      renk: bitti ? const Color(0xFFFFEDEE) : Colors.white,
                      child: Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('${k.sayi('ml')} ml · ${sutYeri[k.metin('yer')]?.$1 ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                            Text(bitti ? 'Süresi doldu, kullanmayın' : (kal.inDays >= 1 ? '${kal.inDays} gün daha saklanır' : '${sureMetni(kal)} daha saklanır'), style: TextStyle(color: bitti ? const Color(0xFFC93A4E) : R.soluk, fontWeight: FontWeight.w700)),
                            Text('Sağıldı: ${tarihSaat(k.t)}', style: Theme.of(context).textTheme.bodySmall),
                          ]),
                        ),
                        TextButton(
                          onPressed: () async {
                            await d.sil(k);
                            if (context.mounted) bilgi(context, bitti ? 'Listeden kaldırıldı.' : 'Kullanıldı olarak işaretlendi.', eylem: 'Geri al', onTap: () => d.geriAl(k));
                          },
                          child: Text(bitti ? 'Kaldır' : 'Kullandım'),
                        ),
                      ]),
                    ),
                  );
                }),
              const SizedBox(height: 6),
              const Text('Süreler CDC önerisine göredir: oda 4 saat, buzdolabı 4 gün, buzluk yaklaşık 6 ay. Çözülen süt 24 saat içinde kullanılır, yeniden dondurulmaz.', textAlign: TextAlign.center, style: TextStyle(color: R.soluk, fontSize: 13)),
            ]),
    );
  }
}

class _SutFormu extends ConsumerStatefulWidget {
  const _SutFormu();
  @override
  ConsumerState<_SutFormu> createState() => _SutFormuState();
}

class _SutFormuState extends ConsumerState<_SutFormu> {
  final _ml = TextEditingController();
  String _yer = 'dolap';
  DateTime _t = DateTime.now();
  @override
  void dispose() {
    _ml.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Süt ekle', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        TextField(controller: _ml, autofocus: true, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly], maxLength: 4, decoration: const InputDecoration(labelText: 'Miktar', suffixText: 'ml', counterText: '')),
        const SizedBox(height: 12),
        Secim({for (final e in sutYeri.entries) e.key: e.value.$1}, _yer, (x) => setState(() => _yer = x)),
        const SizedBox(height: 12),
        ZamanSatiri('Sağıldı', _t, (x) => setState(() => _t = x)),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () async {
            final n = int.tryParse(_ml.text) ?? 0;
            if (n < 1 || n > 2000) return bilgi(context, 'Miktarı ml olarak yazın.');
            await ref.read(depoProvider.notifier).kaydet('sut', {'ml': n, 'yer': _yer, 't': _t.millisecondsSinceEpoch});
            if (context.mounted) Navigator.pop(context);
          },
          child: const Text('Kaydet'),
        ),
      ]);
}

// ---------------------------------------------------------------- ateş
class AtesEkrani extends ConsumerStatefulWidget {
  const AtesEkrani({super.key});
  @override
  ConsumerState<AtesEkrani> createState() => _AtesEkraniState();
}

class _AtesEkraniState extends ConsumerState<AtesEkrani> {
  double _d = 37;

  @override
  Widget build(BuildContext context) {
    ref.watch(depoProvider);
    final d = ref.read(depoProvider.notifier);
    final l = d.liste('ates');
    final dogum = d.dogum;
    final ay = dogum == null ? null : tamAy(dogum, DateTime.now());
    final (du, y) = atesYorumu(_d, ay);
    final (z, r) = switch (du) { AtesDurum.acil => (const Color(0xFFFFE1E4), const Color(0xFFC93A4E)), AtesDurum.dikkat => (R.turuncuAcik, R.turuncu), _ => (R.mintAcik, R.mint) };
    void degis(double x) => setState(() => _d = ((_d + x) * 10).round().clamp(340, 425) / 10);
    return Scaffold(
      appBar: AppBar(title: const Text('Ateş ölçümü')),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 32), children: [
        Kart(
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              IconButton(tooltip: 'Azalt', iconSize: 44, color: R.pembe, onPressed: () => degis(-.1), icon: const Icon(Icons.remove_circle_rounded)),
              Flexible(child: FittedBox(child: Text('${_d.toStringAsFixed(1).replaceAll('.', ',')} °C', style: TextStyle(fontFamily: 'Baloo', fontSize: 46, fontWeight: FontWeight.w700, color: r)))),
              IconButton(tooltip: 'Artır', iconSize: 44, color: R.pembe, onPressed: () => degis(.1), icon: const Icon(Icons.add_circle_rounded)),
            ]),
            Slider(value: _d, min: 34, max: 42.5, divisions: 85, activeColor: r, onChanged: (x) => setState(() => _d = (x * 10).round() / 10)),
            Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: z, borderRadius: BorderRadius.circular(18)), child: Text(y, style: TextStyle(fontWeight: FontWeight.w700, color: r == R.mint ? R.metin : r))),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () async {
                  await d.kaydet('ates', {'derece': _d, 't': DateTime.now().millisecondsSinceEpoch});
                  if (context.mounted) bilgi(context, 'Ölçüm kaydedildi.');
                },
                child: const Text('Ölçümü kaydet'),
              ),
            ),
            if (du == AtesDurum.acil) Padding(padding: const EdgeInsets.only(top: 10), child: SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: () => ara(context, '112'), icon: const Icon(Icons.phone_rounded), label: const Text('112’yi ara')))),
          ]),
        ),
        if (l.isNotEmpty) ...[
          const Bolum('Önceki ölçümler'),
          Kart(
            ic: const EdgeInsets.symmetric(vertical: 4),
            child: Column(children: [
              for (final k in l.take(40))
                ListTile(
                  leading: Icon(Icons.thermostat_rounded, color: (k.ondalik('derece') ?? 0) >= 38 ? const Color(0xFFC93A4E) : R.mint),
                  title: Text('${ondalikMetin(k.ondalik('derece') ?? 0)} °C', style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(tarihSaat(k.t)),
                  trailing: IconButton(tooltip: 'Sil', icon: const Icon(Icons.delete_outline_rounded), onPressed: () async {
                    await d.sil(k);
                    if (context.mounted) bilgi(context, 'Ölçüm silindi.', eylem: 'Geri al', onTap: () => d.geriAl(k));
                  }),
                ),
            ]),
          ),
        ],
        const SizedBox(height: 14),
        const Text('Kaynak: NHS ve MedlinePlus. Bu ekran tanı koymaz, ilaç ya da doz önermez.', textAlign: TextAlign.center, style: TextStyle(color: R.soluk, fontSize: 13)),
      ]),
    );
  }
}

// ---------------------------------------------------------------- ek gıda denemeleri
class GidaEkrani extends ConsumerWidget {
  const GidaEkrani({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(depoProvider);
    final d = ref.read(depoProvider.notifier);
    final l = d.liste('gida');
    final denenen = l.map((k) => k.metin('ad')).toSet();
    final ay = d.dogum == null ? null : tamAy(d.dogum!, DateTime.now());
    void ac([String? ad, Kayit? k]) => altPanel(context, (_) => _GidaFormu(ad, k));
    (IconData, Color) bic(String t) => switch (t) { 'sevdi' => (Icons.favorite_rounded, R.pembe), 'sevmedi' => (Icons.thumb_down_alt_rounded, R.soluk), 'dokundu' => (Icons.warning_rounded, const Color(0xFFC93A4E)), _ => (Icons.sentiment_neutral_rounded, R.turuncu) };
    return Scaffold(
      appBar: AppBar(title: const Text('Ek gıda denemeleri')),
      floatingActionButton: FloatingActionButton.extended(backgroundColor: R.pembe, foregroundColor: Colors.white, onPressed: ac, icon: const Icon(Icons.add_rounded), label: const Text('Besin ekle')),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 100), children: [
        if (ay != null && ay < 6) const Kart(renk: R.turuncuAcik, child: Row(children: [Icon(Icons.info_rounded, color: R.turuncu), SizedBox(width: 12), Expanded(child: Text('Sağlık Bakanlığı ilk 6 ay yalnızca anne sütü önerir. Erken başlama kararı doktorunuza aittir.'))])),
        if (l.isNotEmpty) ...[
          const Bolum('Denediklerimiz'),
          Kart(ic: const EdgeInsets.symmetric(vertical: 4), child: Column(children: [
            for (final k in l) ListTile(onTap: () => ac(null, k), leading: Icon(bic(k.metin('tepki')).$1, color: bic(k.metin('tepki')).$2), title: Text(k.metin('ad'), style: const TextStyle(fontWeight: FontWeight.w700)), subtitle: Text([tarih(k.t), gidaTepki[k.metin('tepki')] ?? '', k.metin('not')].where((x) => x.isNotEmpty).join(' · '))),
          ])),
        ],
        const Bolum('Sıradaki fikirler'),
        Wrap(spacing: 8, runSpacing: 8, children: [for (final g in hazirGidalar.where((g) => !denenen.contains(g))) ActionChip(label: Text(g), onPressed: () => ac(g))]),
        const SizedBox(height: 18),
        const Text('Yeni besini az miktarda ve tek başına deneyin. Bal ve inek sütü 1 yaşından önce verilmez. Boğulmaya karşı yumuşak ve küçük parçalar hazırlayın, yemek boyunca yanından ayrılmayın.', style: TextStyle(color: R.soluk)),
      ]),
    );
  }
}

class _GidaFormu extends ConsumerStatefulWidget {
  final String? ad;
  final Kayit? k;
  const _GidaFormu(this.ad, this.k);
  @override
  ConsumerState<_GidaFormu> createState() => _GidaFormuState();
}

class _GidaFormuState extends ConsumerState<_GidaFormu> {
  late final _a = TextEditingController(text: widget.k?.metin('ad') ?? widget.ad), _n = TextEditingController(text: widget.k?.metin('not'));
  late String _t = widget.k?.metin('tepki') ?? 'sevdi';
  late DateTime _z = widget.k?.t ?? DateTime.now();
  @override
  void dispose() {
    _a.dispose();
    _n.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.read(depoProvider.notifier);
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: Text('Besin denemesi', style: Theme.of(context).textTheme.titleLarge)),
        if (widget.k != null)
          IconButton(tooltip: 'Sil', icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFC93A4E)), onPressed: () async {
            await d.sil(widget.k!);
            if (context.mounted) Navigator.pop(context);
          }),
      ]),
      const SizedBox(height: 12),
      TextField(controller: _a, maxLength: 60, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'Besin', counterText: '')),
      const SizedBox(height: 12),
      Secim(gidaTepki, _t, (x) => setState(() => _t = x)),
      if (_t == 'dokundu') const Padding(padding: EdgeInsets.only(top: 10), child: Text('Yüzde şişme, nefes darlığı ya da bayılma varsa hemen 112’yi arayın. Döküntü ya da kusma için doktorunuza danışmadan yeniden denemeyin.', style: TextStyle(color: Color(0xFFC93A4E), fontWeight: FontWeight.w700))),
      const SizedBox(height: 12),
      ZamanSatiri('Tarih', _z, (x) => setState(() => _z = x), saatli: false),
      const SizedBox(height: 12),
      TextField(controller: _n, maxLength: 200, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'Not (isteğe bağlı)', counterText: '')),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: () async {
          if (_a.text.trim().isEmpty) return bilgi(context, 'Besinin adını yazın.');
          await d.kaydet('gida', {'ad': _a.text.trim(), 'tepki': _t, 't': _z.millisecondsSinceEpoch, if (_n.text.trim().isNotEmpty) 'not': _n.text.trim()}, id: widget.k?.id);
          if (context.mounted) Navigator.pop(context);
        },
        child: const Text('Kaydet'),
      ),
    ]);
  }
}

// ---------------------------------------------------------------- haftalık özet
class OzetEkrani extends ConsumerStatefulWidget {
  const OzetEkrani({super.key});
  @override
  ConsumerState<OzetEkrani> createState() => _OzetEkraniState();
}

class _OzetEkraniState extends ConsumerState<OzetEkrani> {
  int _g = 0;
  static const _ad = ['Uyku', 'Beslenme', 'Bez'];

  @override
  Widget build(BuildContext context) {
    ref.watch(depoProvider);
    final d = ref.read(depoProvider.notifier);
    final b = gunBasi(DateTime.now());
    DateTime gun(int n) => DateTime(b.year, b.month, b.day - n);
    // Bugün henüz bitmediği için son yedi tam gün gösterilir.
    final gunler = [for (var i = 7; i >= 1; i--) (gun(i), d.ozet(gun(i), gun(i - 1)))];
    final bu = d.ozet(gun(7), b), once_ = d.ozet(gun(14), gun(7));
    final kayitli = gunler.where((x) => x.$2.beslenme + x.$2.bez + x.$2.uyku.inMinutes > 0).length;
    if (kayitli == 0) return Scaffold(appBar: AppBar(title: const Text('Haftalık özet')), body: const BosDurum('kedi', 'Henüz özet yok', 'Bir gün boyunca beslenme, uyku ve bez kaydettiğinizde ertesi gün özet burada görünür.'));
    double v(GunOzeti o) => switch (_g) { 0 => o.uyku.inMinutes / 60, 1 => o.beslenme.toDouble(), _ => o.bez.toDouble() };
    final en = gunler.map((x) => v(x.$2)).reduce((a, b) => a > b ? a : b);
    final renk = [R.mavi, R.pembe, R.mint][_g];
    String fark(num yeni, num eski, String birim) {
      if (eski == 0) return 'Geçen hafta kayıt yok';
      final f = yeni - eski;
      return f == 0 ? 'Geçen haftayla aynı' : 'Geçen haftadan ${ondalikMetin((f.abs() * 10).round() / 10)}$birim ${f > 0 ? 'fazla' : 'az'}';
    }

    final uykuOrt = bu.uyku ~/ kayitli;
    final ad = d.bebek?.metin('ad') ?? '';
    final metin = '${ad.isEmpty ? 'Bebeğimizin' : '$ad:'} haftası\n${bu.beslenme} beslenme, ${bu.bez} bez, günde ortalama ${sureMetni(uykuOrt)} uyku.';
    Widget kutu(String a, String deger, String alt, Color z, Color r) => Kart(renk: z, ic: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [Text(a, style: TextStyle(color: r, fontWeight: FontWeight.w700)), FittedBox(child: Text(deger, style: const TextStyle(fontFamily: 'Baloo', fontWeight: FontWeight.w700, fontSize: 24, height: 1.2))), Text(alt, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: R.soluk))]));
    return Scaffold(
      appBar: AppBar(title: const Text('Haftalık özet'), actions: [IconButton(tooltip: 'Paylaş', onPressed: () => SharePlus.instance.share(ShareParams(text: metin)), icon: const Icon(Icons.ios_share_rounded))]),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 32), children: [
        Text('${kisaTarih(gun(7))} – ${kisaTarih(gun(1))}', textAlign: TextAlign.center, style: const TextStyle(color: R.soluk, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        Izgara(sutun: 2, boy: 118, children: [
          kutu('Uyku', sureMetni(uykuOrt), 'günlük ortalama', const Color(0xFFE4E9FF), R.mavi),
          kutu('Beslenme', '${bu.beslenme} kez', fark(bu.beslenme, once_.beslenme, ' kez'), const Color(0xFFFFE3EB), R.pembe),
          kutu('Bez', '${bu.bez} kez', fark(bu.bez, once_.bez, ' kez'), const Color(0xFFDFF5EA), R.mint),
          kutu('Mama ve sağılmış süt', bu.ml == 0 ? '–' : '${bu.ml} ml', bu.ml == 0 ? 'Miktar yazılmamış' : 'hafta toplamı', const Color(0xFFFFEBD6), R.turuncu),
        ]),
        const SizedBox(height: 16),
        Kart(
          ic: const EdgeInsets.fromLTRB(8, 14, 12, 12),
          child: Column(children: [
            Secim({for (var i = 0; i < 3; i++) '$i': _ad[i]}, '$_g', (x) => setState(() => _g = int.parse(x))),
            const SizedBox(height: 18),
            SizedBox(
              height: 200,
              child: BarChart(BarChartData(
                maxY: en == 0 ? 1 : en * 1.2,
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                barTouchData: BarTouchData(enabled: false),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 24, getTitlesWidget: (x, m) => SideTitleWidget(meta: m, child: Text(ondalikMetin((v(gunler[x.toInt()].$2) * 10).round() / 10), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700))))),
                  bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 28, getTitlesWidget: (x, m) => SideTitleWidget(meta: m, child: Text(const ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'][gunler[x.toInt()].$1.weekday - 1], style: const TextStyle(fontSize: 12.5, color: R.soluk))))),
                ),
                barGroups: [for (var i = 0; i < 7; i++) BarChartGroupData(x: i, barRods: [BarChartRodData(toY: v(gunler[i].$2), width: 22, color: renk, borderRadius: BorderRadius.circular(8))])],
              )),
            ),
            Text(_g == 0 ? 'saat / gün' : 'kez / gün', style: const TextStyle(color: R.soluk, fontSize: 12.5)),
          ]),
        ),
        const SizedBox(height: 14),
        const Text('Özet yalnızca kaydettiklerinizi gösterir. Her bebeğin düzeni farklıdır; kaygınız varsa doktorunuza sorun.', textAlign: TextAlign.center, style: TextStyle(color: R.soluk, fontSize: 13)),
      ]),
    );
  }
}

// ---------------------------------------------------------------- doktor özeti
class DoktorEkrani extends ConsumerStatefulWidget {
  const DoktorEkrani({super.key});
  @override
  ConsumerState<DoktorEkrani> createState() => _DoktorEkraniState();
}

class _DoktorEkraniState extends ConsumerState<DoktorEkrani> {
  int _gun = 7;
  bool _not = true, _calis = false;
  late final _s = TextEditingController(text: ref.read(ayarProvider).getString('doktorSoru') ?? '');

  @override
  void dispose() {
    _s.dispose();
    super.dispose();
  }

  Future<void> _yap() async {
    setState(() => _calis = true);
    try {
      await ref.read(ayarProvider).setString('doktorSoru', _s.text);
      final f = await doktorOzeti(ref, gun: _gun, notlar: _not, sorular: _s.text.trim());
      final x = await paylasilacak(f, tur: 'application/pdf');
      // Tarayıcı paylaşımı yalnızca dokunma anında açar; PDF hazırlanınca yeniden sorulur.
      if (kIsWeb && (!mounted || !await onay(context, 'Özet hazır', 'PDF dosyasını doktorunuza gönderebilir ya da telefona kaydedebilirsiniz.', evet: 'Paylaş', tehlike: false))) {
        if (mounted) setState(() => _calis = false);
        return;
      }
      await SharePlus.instance.share(ShareParams(files: [x], subject: 'Bebek takip özeti'));
    } catch (_) {
      if (mounted) bilgi(context, 'Özet hazırlanamadı. Yeniden deneyin.');
    }
    if (mounted) setState(() => _calis = false);
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.read(depoProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: const Text('Doktor özeti')),
      body: d.dogum == null
          ? const BosDurum('panda', 'Doğumdan sonra kullanılır', 'Kayıtlarınızı tek sayfada PDF olarak hazırlar.')
          : ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 32), children: [
              const Text('Muayenede göstermek ya da göndermek için kayıtlarınızı PDF yapar: büyüme ölçümleri, günlük beslenme, uyku ve bez ortalamaları, ateş ölçümleri ve aşılar.', style: TextStyle(fontSize: 16)),
              const Bolum('Dönem'),
              Secim(const {'3': 'Son 3 gün', '7': 'Son 7 gün', '14': 'Son 14 gün', '30': 'Son 30 gün'}, '$_gun', (x) => setState(() => _gun = int.parse(x))),
              const SizedBox(height: 14),
              Kart(ic: const EdgeInsets.symmetric(horizontal: 6), child: SwitchListTile(value: _not, onChanged: (x) => setState(() => _not = x), title: const Text('Sağlık notlarını ekle', style: TextStyle(fontWeight: FontWeight.w700)))),
              const Bolum('Doktora soracaklarım'),
              TextField(controller: _s, minLines: 4, maxLines: 10, maxLength: 1000, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(hintText: 'Aklınıza geldikçe yazın; bu telefonda saklanır.', counterText: '')),
              const SizedBox(height: 16),
              FilledButton.icon(onPressed: _calis ? null : _yap, icon: const Icon(Icons.picture_as_pdf_rounded), label: Text(_calis ? 'Hazırlanıyor…' : 'PDF hazırla ve paylaş')),
              const SizedBox(height: 10),
              const Text('PDF yalnızca sizin seçtiğiniz kişiye gider.', textAlign: TextAlign.center, style: TextStyle(color: R.soluk, fontSize: 13)),
            ]),
    );
  }
}

// ---------------------------------------------------------------- gece lambası
class LambaEkrani extends ConsumerStatefulWidget {
  const LambaEkrani({super.key});
  @override
  ConsumerState<LambaEkrani> createState() => _LambaEkraniState();
}

class _LambaEkraniState extends ConsumerState<LambaEkrani> {
  static const _renk = [Color(0xFFFFB45A), Color(0xFFFF7A5A), Color(0xFFFF9FB5), Color(0xFFC9A6FF), Color(0xFF8FC7FF), Color(0xFFFFF1D0)];
  static const _ad = ['Kehribar', 'Gün batımı', 'Pembe', 'Lavanta', 'Gökyüzü', 'Mum ışığı'];
  int _i = 0;
  double _p = .45;
  bool _k = true;
  Timer? _gizle;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable().ignore();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _sonra();
  }

  void _sonra() {
    _gizle?.cancel();
    _gizle = Timer(const Duration(seconds: 6), () {
      if (mounted) setState(() => _k = false);
    });
  }

  @override
  void dispose() {
    _gizle?.cancel();
    WakelockPlus.disable().ignore();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = Color.lerp(Colors.black, _renk[_i], _p)!;
    final ses = ref.watch(sesProvider);
    return Scaffold(
      backgroundColor: r,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          setState(() => _k = !_k);
          if (_k) _sonra();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          decoration: BoxDecoration(gradient: RadialGradient(radius: 1.1, colors: [Color.lerp(r, Colors.white, .12 * _p)!, r])),
          child: SafeArea(
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 400),
              opacity: _k ? 1 : 0,
              child: IgnorePointer(
                ignoring: !_k,
                child: Column(children: [
                  Align(alignment: Alignment.centerLeft, child: IconButton(tooltip: 'Kapat', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded, color: Colors.white, size: 30))),
                  const Spacer(),
                  if (ses.oge != null) const MiniCalar(),
                  Container(
                    margin: const EdgeInsets.all(18),
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                    decoration: BoxDecoration(color: Colors.black.withValues(alpha: .34), borderRadius: BorderRadius.circular(28)),
                    child: Column(children: [
                      Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
                        for (var i = 0; i < _renk.length; i++)
                          Semantics(
                            button: true,
                            selected: i == _i,
                            label: _ad[i],
                            child: GestureDetector(
                              onTap: () {
                                setState(() => _i = i);
                                _sonra();
                              },
                              child: Container(width: 42, height: 42, decoration: BoxDecoration(shape: BoxShape.circle, color: _renk[i], border: Border.all(color: i == _i ? Colors.white : Colors.white24, width: i == _i ? 4 : 1.5))),
                            ),
                          ),
                      ]),
                      Row(children: [
                        const Icon(Icons.brightness_low_rounded, color: Colors.white70),
                        Expanded(child: Slider(value: _p, min: .06, activeColor: Colors.white, inactiveColor: Colors.white30, onChanged: (x) {
                          setState(() => _p = x);
                          _sonra();
                        })),
                        const Icon(Icons.brightness_high_rounded, color: Colors.white70),
                      ]),
                      const Text('Dokununca düğmeler gizlenir. Ekran açık kalır; şarja takmanız iyi olur.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 12.5)),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

