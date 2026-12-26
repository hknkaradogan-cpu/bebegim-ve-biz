import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../servis/foto.dart';
import '../tema.dart';
import '../veri/depo.dart';
import '../veri/kayit.dart';
import '../veri/sabitler.dart';
import '../veri/yardim.dart';
import 'aile.dart';
import 'anilar.dart';
import 'foto_sec.dart';
import 'ortak.dart';
import 'araclar.dart';
import 'plan.dart';

const _olcu = {'boy': ('Boy', 'cm', R.mavi), 'kilo': ('Kilo', 'kg', R.pembe), 'bas': ('Baş çevresi', 'cm', R.mint)};

class GelisimEkrani extends ConsumerStatefulWidget {
  const GelisimEkrani({super.key});
  @override
  ConsumerState<GelisimEkrani> createState() => _GelisimEkraniState();
}

class _GelisimEkraniState extends ConsumerState<GelisimEkrani> {
  String _g = 'kilo';

  @override
  Widget build(BuildContext context) {
    ref.watch(depoProvider);
    final d = ref.read(depoProvider.notifier);
    final tt = Theme.of(context).textTheme;
    final l = d.liste('olcum');
    Kayit? son(String k) => l.where((x) => x.ondalik(k) != null).firstOrNull;
    final dogum = d.dogum;
    final sirada = dogum == null ? null : asiTakvimi.where((a) => d.bul('asi', a.id)?.evet('yapildi') != true).firstOrNull;
    final rnd = (d.liste('randevu').where((r) => r.t.isAfter(DateTime.now())).toList()..sort((a, b) => a.t.compareTo(b.t))).firstOrNull;
    Widget kare(String ad, String alt, IconData i, Color z, Color r, Widget w) => Kart(
          onTap: () => sayfa(context, w),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [IkonKutu(i, z, r), Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(ad, maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.titleMedium), Text(alt, maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.bodySmall)])]),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('Gelişim ve Anılar')),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 28), children: [
        Kart(
          renk: const Color(0xFFFFE3EB),
          onTap: () => sayfa(context, const AnilarEkrani()),
          child: Row(children: [
            const Ikon('foto', boy: 44, zemin: Colors.white),
            const SizedBox(width: 16),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Anılar', style: tt.titleLarge), Text(d.liste('ani').isEmpty ? 'Fotoğraf, video ve ilkler' : '${d.liste('ani').length} anı · albüm, ilkler ve film', style: const TextStyle(color: R.soluk))])),
            const Icon(Icons.chevron_right_rounded, color: R.pembe),
          ]),
        ),
        if (d.dogdu) ...[
          Bolum('Büyüme', eylem: 'Ölçüm ekle', onTap: () => altPanel(context, (_) => const _OlcumFormu(null))),
          Row(children: [
            for (final e in _olcu.entries) ...[
              Expanded(
                child: Kart(
                  renk: _g == e.key ? Color.alphaBlend(e.value.$3.withValues(alpha: .14), Colors.white) : Colors.white,
                  ic: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                  kose: 20,
                  onTap: () => setState(() => _g = e.key),
                  child: Column(children: [
                    FittedBox(child: Text(e.value.$1, style: TextStyle(color: e.value.$3, fontWeight: FontWeight.w700, fontSize: 13.5))),
                    FittedBox(child: Text(son(e.key) == null ? '–' : '${ondalikMetin(son(e.key)!.ondalik(e.key)!)} ${e.value.$2}', style: const TextStyle(fontFamily: 'Baloo', fontWeight: FontWeight.w700, fontSize: 18))),
                  ]),
                ),
              ),
              if (e.key != 'bas') const SizedBox(width: 10),
            ],
          ]),
          const SizedBox(height: 12),
          Kart(ic: const EdgeInsets.fromLTRB(10, 18, 18, 12), child: BuyumeGrafigi(l, _g, dogum!)),
          const SizedBox(height: 8),
          Text('Grafik yalnızca sizin ölçümlerinizi gösterir. Değerlendirmeyi doktorunuz ya da aile hekiminiz yapar.', textAlign: TextAlign.center, style: tt.bodySmall),
          if (l.isNotEmpty) Align(alignment: Alignment.centerRight, child: TextButton(onPressed: () => sayfa(context, const OlcumlerEkrani()), child: const Text('Bütün ölçümler'))),
        ],
        const Bolum('Sağlık'),
        Izgara(sutun: 2, boy: 142, children: [
          kare('Aşı takvimi', sirada == null ? (dogum == null ? 'Doğumdan sonra açılır' : 'Hepsi tamam') : 'Sıradaki: ${sirada.donem}', Icons.vaccines_rounded, R.maviAcik, R.mavi, const AsiEkrani()),
          kare('Randevular', rnd == null ? 'Randevu ekleyin' : '${kisaTarih(rnd.t)} ${saat(rnd.t)}', Icons.event_available_rounded, R.lavantaAcik, R.lavanta, const RandevuEkrani()),
          kare('Dönüm noktaları', '${d.liste('kilometre').where((x) => x.evet('var')).length} işaretli', Icons.emoji_events_rounded, R.turuncuAcik, R.turuncu, const KilometreEkrani()),
          kare('Sağlık notları', '${d.liste('saglik_not').length} not', Icons.edit_note_rounded, R.mintAcik, R.mint, const NotEkrani('saglik_not', 'Sağlık notları')),
          kare('Ateş ölçümü', d.liste('ates').isEmpty ? 'Ölçüm ekleyin' : '${ondalikMetin(d.liste('ates').first.ondalik('derece') ?? 0)} °C · ${kisaTarih(d.liste('ates').first.t)}', Icons.thermostat_rounded, R.turuncuAcik, R.turuncu, const AtesEkrani()),
          kare('Doktor özeti', 'PDF olarak paylaşın', Icons.picture_as_pdf_rounded, R.maviAcik, R.mavi, const DoktorEkrani()),
          kare('Acil durum', '112, 114 ve belirtiler', Icons.emergency_rounded, const Color(0xFFFFDDE1), const Color(0xFFC93A4E), const AcilEkrani()),
          kare('Belgeler', '${d.liste('belge').length} belge', Icons.folder_shared_rounded, R.pembeAcik, R.pembe, const BelgeEkrani()),
        ]),
      ]),
    );
  }
}

class BuyumeGrafigi extends StatelessWidget {
  final List<Kayit> l;
  final String alan;
  final DateTime dogum;
  const BuyumeGrafigi(this.l, this.alan, this.dogum, {super.key});
  @override
  Widget build(BuildContext context) {
    final n = [for (final k in l.reversed) if (k.ondalik(alan) != null) FlSpot(gunFarki(dogum, k.t) / 30.44, k.ondalik(alan)!)];
    final (ad, birim, renk) = _olcu[alan]!;
    if (n.isEmpty) return SizedBox(height: 150, child: Center(child: Text('$ad ölçümü ekleyince grafik burada görünür.', textAlign: TextAlign.center, style: const TextStyle(color: R.soluk))));
    final enX = n.last.x < 3 ? 3.0 : n.last.x.ceilToDouble();
    final ys = n.map((e) => e.y);
    var alt = ys.reduce((a, b) => a < b ? a : b), ust = ys.reduce((a, b) => a > b ? a : b);
    final pay = alan == 'kilo' ? 1.0 : 3.0;
    alt = (alt - pay).floorToDouble().clamp(0, double.infinity);
    ust = (ust + pay).ceilToDouble();
    final adim = ((ust - alt) / 4).ceilToDouble().clamp(1.0, 100.0);
    final xAdim = (enX / 6).ceilToDouble().clamp(1.0, 24.0);
    return SizedBox(
      height: 210,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: enX,
          minY: alt,
          maxY: ust,
          gridData: FlGridData(drawVerticalLine: false, horizontalInterval: adim, getDrawingHorizontalLine: (_) => const FlLine(color: R.cizgi, strokeWidth: 1)),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 38, interval: adim, getTitlesWidget: (v, m) => SideTitleWidget(meta: m, child: Text(ondalikMetin(v), style: const TextStyle(fontSize: 12, color: R.soluk))))),
            bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 28, interval: xAdim, getTitlesWidget: (v, m) => SideTitleWidget(meta: m, child: Text(v == 0 ? 'Doğum' : '${v.round()} ay', style: const TextStyle(fontSize: 12, color: R.soluk))))),
          ),
          lineTouchData: LineTouchData(touchTooltipData: LineTouchTooltipData(getTooltipColor: (_) => R.metin, getTooltipItems: (s) => [for (final x in s) LineTooltipItem('${ondalikMetin(x.y)} $birim', const TextStyle(color: Colors.white, fontWeight: FontWeight.w700))])),
          lineBarsData: [LineChartBarData(spots: n, color: renk, barWidth: 3, isStrokeCapRound: true, dotData: FlDotData(getDotPainter: (_, _, _, _) => FlDotCirclePainter(radius: 4.5, color: renk, strokeColor: Colors.white, strokeWidth: 2)), belowBarData: BarAreaData(show: true, color: renk.withValues(alpha: .08)))],
        ),
      ),
    );
  }
}

class _OlcumFormu extends ConsumerStatefulWidget {
  final Kayit? k;
  const _OlcumFormu(this.k);
  @override
  ConsumerState<_OlcumFormu> createState() => _OlcumFormuState();
}

class _OlcumFormuState extends ConsumerState<_OlcumFormu> {
  late DateTime t = widget.k?.t ?? DateTime.now();
  late final c = {for (final a in _olcu.keys) a: TextEditingController(text: widget.k?.ondalik(a) == null ? '' : ondalikMetin(widget.k!.ondalik(a)!))};
  static const _sinir = {'boy': (25.0, 200.0), 'kilo': (.4, 100.0), 'bas': (18.0, 65.0)};

  @override
  void dispose() {
    for (final x in c.values) {
      x.dispose();
    }
    super.dispose();
  }

  Future<void> _kaydet() async {
    final v = <String, dynamic>{'t': t.millisecondsSinceEpoch};
    for (final e in c.entries) {
      if (e.value.text.trim().isEmpty) continue;
      final x = ondalikOku(e.value.text);
      final (a, b) = _sinir[e.key]!;
      if (x == null || x < a || x > b) return bilgi(context, '${_olcu[e.key]!.$1} değerini kontrol edin (${_olcu[e.key]!.$2}).');
      v[e.key] = x;
    }
    if (v.length == 1) return bilgi(context, 'En az bir ölçüm yazın.');
    await ref.read(depoProvider.notifier).kaydet('olcum', v, id: widget.k?.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(widget.k == null ? 'Ölçüm ekle' : 'Ölçümü düzenle', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        ZamanSatiri('Tarih', t, (x) => setState(() => t = x), saatli: false),
        const SizedBox(height: 12),
        for (final e in _olcu.entries) Padding(padding: const EdgeInsets.only(bottom: 12), child: TextField(controller: c[e.key], keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: e.value.$1, suffixText: e.value.$2, hintText: e.key == 'kilo' ? '6,1' : null))),
        FilledButton(onPressed: _kaydet, child: const Text('Kaydet')),
      ]);
}

class OlcumlerEkrani extends ConsumerWidget {
  const OlcumlerEkrani({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(depoProvider);
    final d = ref.read(depoProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: const Text('Ölçümler')),
      body: ListView(padding: const EdgeInsets.all(18), children: [
        Kart(
          ic: const EdgeInsets.symmetric(vertical: 6),
          child: Column(children: [
            for (final k in d.liste('olcum'))
              ListTile(
                title: Text([for (final e in _olcu.entries) if (k.ondalik(e.key) != null) '${ondalikMetin(k.ondalik(e.key)!)} ${e.key == 'bas' ? 'cm baş' : e.value.$2}'].join(' · '), style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(tarih(k.t)),
                onTap: () => altPanel(context, (_) => _OlcumFormu(k)),
                trailing: IconButton(tooltip: 'Sil', icon: const Icon(Icons.delete_outline_rounded), onPressed: () async {
                  if (await onay(context, 'Ölçüm silinsin mi?', tarih(k.t))) await d.sil(k);
                }),
              ),
          ]),
        ),
      ]),
    );
  }
}

class AsiEkrani extends ConsumerWidget {
  const AsiEkrani({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(depoProvider);
    final d = ref.read(depoProvider.notifier);
    final dogum = d.dogum;
    final an = DateTime.now();
    return Scaffold(
      appBar: AppBar(title: const Text('Aşı takvimi')),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 32), children: [
        Kart(renk: R.maviAcik, onTap: () => launchUrl(Uri.parse(asiKaynak), mode: LaunchMode.externalApplication), child: const Row(children: [Icon(Icons.verified_rounded, color: R.mavi), SizedBox(width: 12), Expanded(child: Text('T.C. Sağlık Bakanlığı Ulusal Çocukluk Dönemi Aşılama Takvimi, 1 Eylül 2026 güncellemesi. Kesin tarihleri aile hekiminiz belirler. Resmî sayfayı açmak için dokunun.'))])),
        const SizedBox(height: 14),
        for (final a in asiTakvimi)
          Builder(builder: (_) {
            final k = d.bul('asi', a.id);
            final y = k?.evet('yapildi') == true;
            final t = dogum == null ? null : ayEkle(dogum, a.ay);
            final gec = !y && t != null && gunFarki(t, an) > 7;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Kart(
                onTap: dogum == null
                    ? null
                    : () async {
                        if (y) {
                          if (await onay(context, 'İşaret kaldırılsın mı?', '${a.donem} aşıları yapılmadı olarak görünecek.', evet: 'Kaldır')) await d.guncelle(k!, {'yapildi': false});
                          return;
                        }
                        final s = await tarihSec(context, t!.isAfter(an) ? an : t, enAz: dogum, enCok: an);
                        if (s != null) await d.kaydet('asi', {'yapildi': true, 't': s.millisecondsSinceEpoch}, id: a.id);
                      },
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(y ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, color: y ? R.mint : (gec ? R.turuncu : R.soluk), size: 28),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(a.donem, style: Theme.of(context).textTheme.titleMedium),
                      if (y) Text('Yapıldı · ${tarih(k!.t)}', style: const TextStyle(color: R.mint, fontWeight: FontWeight.w700)) else if (t != null) Text(gec ? '${tarih(t)} · Yapıldıysa işaretleyin, yapılmadıysa aile hekiminize sorun' : tarih(t), style: TextStyle(color: gec ? R.turuncu : R.mavi, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      for (final x in a.asilar) Text('• $x'),
                    ]),
                  ),
                ]),
              ),
            );
          }),
        const Text('KPA: konjuge pnömokok · KKK: kızamık, kızamıkçık, kabakulak · DaBT: difteri, boğmaca, tetanos · İPA/OPA: çocuk felci · Hib: Haemophilus influenzae tip b', style: TextStyle(fontSize: 12.5, color: R.soluk)),
      ]),
    );
  }
}

class RandevuEkrani extends ConsumerWidget {
  const RandevuEkrani({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(depoProvider);
    final d = ref.read(depoProvider.notifier);
    final an = DateTime.now();
    final l = d.liste('randevu');
    final gelen = l.where((r) => r.t.isAfter(an)).toList().reversed.toList(), gecen = l.where((r) => !r.t.isAfter(an)).toList();
    Widget satir(Kayit r) => ListTile(leading: IkonKutu(Icons.event_rounded, R.lavantaAcik, r.t.isAfter(an) ? R.lavanta : R.soluk, boy: 44), title: Text(r.metin('ad'), style: const TextStyle(fontWeight: FontWeight.w700)), subtitle: Text([tarihSaat(r.t), r.metin('yer'), r.metin('not')].where((x) => x.isNotEmpty).join('\n')), onTap: () => altPanel(context, (_) => _RandevuFormu(r)));
    return Scaffold(
      appBar: AppBar(title: const Text('Randevular')),
      floatingActionButton: FloatingActionButton.extended(backgroundColor: R.pembe, foregroundColor: Colors.white, onPressed: () => altPanel(context, (_) => const _RandevuFormu(null)), icon: const Icon(Icons.add_rounded), label: const Text('Randevu ekle')),
      body: l.isEmpty
          ? const BosDurum('ayi', 'Randevu yok', 'Eklediğiniz randevular için bir gün ve iki saat önce hatırlatma gelir.')
          : ListView(padding: const EdgeInsets.fromLTRB(18, 0, 18, 100), children: [
              if (gelen.isNotEmpty) ...[const Bolum('Yaklaşan'), Kart(ic: const EdgeInsets.symmetric(vertical: 6), child: Column(children: [for (final r in gelen) satir(r)]))],
              if (gecen.isNotEmpty) ...[const Bolum('Geçmiş'), Kart(ic: const EdgeInsets.symmetric(vertical: 6), child: Column(children: [for (final r in gecen) satir(r)]))],
            ]),
    );
  }
}

class _RandevuFormu extends ConsumerStatefulWidget {
  final Kayit? k;
  const _RandevuFormu(this.k);
  @override
  ConsumerState<_RandevuFormu> createState() => _RandevuFormuState();
}

class _RandevuFormuState extends ConsumerState<_RandevuFormu> {
  late DateTime? t = widget.k?.t;
  late final _a = TextEditingController(text: widget.k?.metin('ad')), _y = TextEditingController(text: widget.k?.metin('yer')), _n = TextEditingController(text: widget.k?.metin('not'));
  @override
  void dispose() {
    _a.dispose();
    _y.dispose();
    _n.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.read(depoProvider.notifier);
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: Text('Randevu', style: Theme.of(context).textTheme.titleLarge)),
        if (widget.k != null)
          IconButton(
            tooltip: 'Sil',
            icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFC93A4E)),
            onPressed: () async {
              if (!await onay(context, 'Randevu silinsin mi?', widget.k!.metin('ad'))) return;
              await d.sil(widget.k!);
              if (context.mounted) Navigator.pop(context);
            },
          ),
      ]),
      const SizedBox(height: 12),
      TextField(controller: _a, maxLength: 80, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'Konu', hintText: 'Örneğin: 2. ay kontrolü', counterText: '')),
      const SizedBox(height: 12),
      ZamanSatiri('Zaman', t, (x) => setState(() => t = x), gelecek: true),
      const SizedBox(height: 12),
      TextField(controller: _y, maxLength: 120, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Doktor ya da yer (isteğe bağlı)', counterText: '')),
      const SizedBox(height: 12),
      TextField(controller: _n, maxLength: 500, maxLines: 3, minLines: 1, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'Not (isteğe bağlı)', counterText: '')),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: () async {
          if (_a.text.trim().isEmpty || t == null) return bilgi(context, 'Konu ve zamanı girin.');
          await d.kaydet('randevu', {'ad': _a.text.trim(), 't': t!.millisecondsSinceEpoch, 'yer': _y.text.trim(), 'not': _n.text.trim()}, id: widget.k?.id);
          if (context.mounted) Navigator.pop(context);
        },
        child: const Text('Kaydet'),
      ),
    ]);
  }
}

class KilometreEkrani extends ConsumerWidget {
  const KilometreEkrani({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(depoProvider);
    final d = ref.read(depoProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: const Text('Dönüm noktaları')),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 32), children: [
        Kart(renk: R.turuncuAcik, onTap: () => launchUrl(Uri.parse('https://www.cdc.gov/act-early/milestones/index.html'), mode: LaunchMode.externalApplication), child: const Text('Çoğu bebeğin o yaşta yapabildikleri. Her bebeğin hızı farklıdır; bu liste tanı koymaz. Kaygınız varsa doktorunuza danışın. Erken doğan bebeklerde düzeltilmiş yaş esas alınır. Kaynak: CDC')),
        for (final e in kilometreTaslari.entries) ...[
          Bolum(e.key == 12 ? '1 yaşa doğru' : '${e.key}. aya doğru'),
          Kart(
            ic: const EdgeInsets.symmetric(vertical: 4),
            child: Column(children: [
              for (var i = 0; i < e.value.length; i++)
                Builder(builder: (_) {
                  final id = 'km_${e.key}_$i';
                  final k = d.bul('kilometre', id);
                  final v = k?.evet('var') == true;
                  return ListTile(
                    leading: Icon(v ? Icons.star_rounded : Icons.star_border_rounded, color: v ? const Color(0xFFF2B32E) : R.soluk, size: 30),
                    title: Text(e.value[i], style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: v ? Text(tarih(k!.t)) : null,
                    onTap: () => d.kaydet('kilometre', {'var': !v, 't': DateTime.now().millisecondsSinceEpoch, 'ad': e.value[i]}, id: id),
                  );
                }),
            ]),
          ),
        ],
      ]),
    );
  }
}

class BelgeEkrani extends ConsumerWidget {
  const BelgeEkrani({super.key});

  Future<void> _ekle(BuildContext c, WidgetRef ref) async {
    final k = await kaynakSor(c);
    if (k == null || !c.mounted) return;
    final b = await resimAl(c, k);
    if (b == null || !c.mounted) return;
    final ad = await metinSor(c, 'Belgenin adı', 'Örneğin: Kan tahlili');
    if (ad == null) return;
    final id = await ref.read(fotoProvider).ekle(b);
    if (id != null) await ref.read(depoProvider.notifier).kaydet('belge', {'ad': ad.isEmpty ? 'Belge' : ad, 'foto': id, 't': DateTime.now().millisecondsSinceEpoch});
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(depoProvider);
    final d = ref.read(depoProvider.notifier);
    final l = d.liste('belge');
    return Scaffold(
      appBar: AppBar(title: const Text('Belgeler')),
      floatingActionButton: FloatingActionButton.extended(backgroundColor: R.pembe, foregroundColor: Colors.white, onPressed: () => _ekle(context, ref), icon: const Icon(Icons.document_scanner_rounded), label: const Text('Belge ekle')),
      body: l.isEmpty
          ? const BosDurum('panda', 'Belge yok', 'Rapor, tahlil ve reçetelerin fotoğrafını çekip burada saklayın.')
          : GridView.count(crossAxisCount: 2, padding: const EdgeInsets.fromLTRB(18, 8, 18, 100), mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: .82, children: [
              for (final b in l)
                Kart(
                  ic: EdgeInsets.zero,
                  onTap: () => sayfa(context, TamFoto(b.metin('foto'), baslik: b.metin('ad'))),
                  onLongPress: () async {
                    if (await onay(context, 'Belge silinsin mi?', b.metin('ad'))) {
                      await ref.read(fotoProvider).sil(b.metin('foto'));
                      await d.sil(b);
                    }
                  },
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(child: FotoGorsel(b.metin('foto'), onbellek: 540)), Padding(padding: const EdgeInsets.all(11), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(b.metin('ad'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)), Text(tarih(b.t), style: Theme.of(context).textTheme.bodySmall)]))]),
                ),
            ]),
    );
  }
}

Future<String?> metinSor(BuildContext c, String baslik, String ipucu, {String ilk = ''}) async {
  final t = TextEditingController(text: ilk);
  final r = await showDialog<String>(
    context: c,
    builder: (d) => AlertDialog(title: Text(baslik), content: TextField(controller: t, autofocus: true, maxLength: 80, textCapitalization: TextCapitalization.sentences, decoration: InputDecoration(hintText: ipucu, counterText: ''), onSubmitted: (x) => Navigator.pop(d, x.trim())), actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('Vazgeç')), FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(64, 46)), onPressed: () => Navigator.pop(d, t.text.trim()), child: const Text('Tamam'))]),
  );
  return r;
}
