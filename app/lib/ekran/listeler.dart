import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../servis/bildirim.dart';
import '../tema.dart';
import '../veri/depo.dart';
import '../veri/kayit.dart';
import '../veri/sabitler.dart';
import '../veri/yardim.dart';
import 'ortak.dart';
import 'web_bildirim.dart';

const _basliklar = {'gorev': 'Görevler', 'alisveris': 'Alışveriş listesi', 'canta': 'Hastane çantası'};
const _hazir = {'gorev': hazirGorevler, 'alisveris': hazirAlisveris, 'canta': hazirCanta};

/// İşaretlenebilir ortak liste satırı.
class MaddeSatiri extends ConsumerWidget {
  final Kayit k;
  const MaddeSatiri(this.k, {super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.read(depoProvider.notifier);
    final b = k.evet('bitti');
    final kim = k.metin('kim'), biten = k.metin('bitiren');
    final alt = [if (kim.isNotEmpty) d.kimAdi(kim), if (k.zaman('son') != null) 'Son gün ${kisaTarih(k.zaman('son')!)}', if (b && biten.isNotEmpty && d.es != null) '${d.kimAdi(biten)} tamamladı'].where((x) => x.isNotEmpty).join(' · ');
    return ListTile(
      onTap: () => d.guncelle(k, {'bitti': !b, 'bitiren': b ? null : d.benId}),
      onLongPress: () => maddeDuzenle(context, ref, k.tur, k: k),
      leading: AnimatedSwitcher(duration: const Duration(milliseconds: 200), child: Icon(b ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, key: ValueKey(b), color: b ? R.mint : R.soluk, size: 28)),
      title: Text(k.metin('ad'), style: TextStyle(fontWeight: FontWeight.w700, decoration: b ? TextDecoration.lineThrough : null, color: b ? R.soluk : R.metin)),
      subtitle: alt.isEmpty ? null : Text(alt),
      trailing: IconButton(tooltip: 'Düzenle', icon: const Icon(Icons.more_horiz_rounded, color: R.soluk), onPressed: () => maddeDuzenle(context, ref, k.tur, k: k)),
    );
  }
}

Future<void> maddeDuzenle(BuildContext c, WidgetRef ref, String tur, {Kayit? k}) => altPanel(c, (_) => _MaddeFormu(tur, k));

class _MaddeFormu extends ConsumerStatefulWidget {
  final String tur;
  final Kayit? k;
  const _MaddeFormu(this.tur, this.k);
  @override
  ConsumerState<_MaddeFormu> createState() => _MaddeFormuState();
}

class _MaddeFormuState extends ConsumerState<_MaddeFormu> {
  late final _c = TextEditingController(text: widget.k?.metin('ad'));
  late String kim = widget.k?.metin('kim') ?? '';
  late DateTime? son = widget.k?.zaman('son');

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _kaydet() async {
    final m = _c.text.trim();
    if (m.isEmpty) return;
    final d = ref.read(depoProvider.notifier);
    await d.kaydet(widget.tur, {'t': DateTime.now().millisecondsSinceEpoch, ...?widget.k?.veri, 'ad': m, 'kim': kim.isEmpty ? null : kim, 'son': son?.millisecondsSinceEpoch}, id: widget.k?.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.read(depoProvider.notifier);
    final gorev = widget.tur == 'gorev';
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: Text(widget.k == null ? (gorev ? 'Yeni görev' : 'Listeye ekle') : 'Düzenle', style: Theme.of(context).textTheme.titleLarge)),
        if (widget.k != null)
          IconButton(
            tooltip: 'Sil',
            icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFC93A4E)),
            onPressed: () async {
              await d.sil(widget.k!);
              if (context.mounted) Navigator.pop(context);
            },
          ),
      ]),
      const SizedBox(height: 12),
      TextField(controller: _c, autofocus: widget.k == null, maxLength: 120, textCapitalization: TextCapitalization.sentences, onSubmitted: (_) => _kaydet(), decoration: InputDecoration(hintText: gorev ? 'Örneğin: Eczaneye uğra' : 'Örneğin: Islak pamuk', counterText: '')),
      if (gorev) ...[
        const SizedBox(height: 14),
        Secim({'': 'Herkes', for (final u in d.liste('uye')) u.id: d.kimAdi(u.id)}, kim, (x) => setState(() => kim = x)),
        const SizedBox(height: 12),
        ZamanSatiri('Son gün', son, (x) => setState(() => son = x), saatli: false, gelecek: true),
      ],
      const SizedBox(height: 16),
      FilledButton(onPressed: _kaydet, child: const Text('Kaydet')),
    ]);
  }
}

class ListeEkrani extends ConsumerWidget {
  final String tur;
  const ListeEkrani(this.tur, {super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(depoProvider);
    final d = ref.read(depoProvider.notifier);
    final l = d.liste(tur);
    final acik = l.where((x) => !x.evet('bitti')).toList().reversed.toList(), biten = l.where((x) => x.evet('bitti')).toList();
    Future<void> hazirEkle() async {
      final an = DateTime.now().millisecondsSinceEpoch;
      final var_ = l.map((x) => x.metin('ad')).toSet();
      var i = 0;
      for (final m in _hazir[tur]!) {
        if (!var_.contains(m)) await d.kaydet(tur, {'ad': m, 't': an + i++});
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_basliklar[tur]!),
        actions: [
          PopupMenuButton<int>(
            tooltip: 'Seçenekler',
            onSelected: (i) async {
              if (i == 0) return hazirEkle();
              if (await onay(context, 'Tamamlananlar silinsin mi?', '${biten.length} madde listeden kaldırılacak.')) {
                for (final k in biten) {
                  await d.sil(k);
                }
              }
            },
            itemBuilder: (_) => [if (!d.dogdu) const PopupMenuItem(value: 0, child: Text('Hazır listeyi ekle')), PopupMenuItem(value: 1, enabled: biten.isNotEmpty, child: const Text('Tamamlananları sil'))],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(backgroundColor: R.pembe, foregroundColor: Colors.white, onPressed: () => maddeDuzenle(context, ref, tur), icon: const Icon(Icons.add_rounded), label: const Text('Ekle')),
      body: l.isEmpty
          ? BosDurum('ayi', 'Liste boş', d.dogdu ? 'İlk maddeyi ekleyin. Eşiniz de aynı listeyi görür.' : 'Kendiniz yazın ya da hazır listeyle başlayın.', dugme: d.dogdu ? null : 'Hazır listeyle başla', onTap: hazirEkle)
          : ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 100), children: [
              if (acik.isNotEmpty) Kart(ic: const EdgeInsets.symmetric(vertical: 4), child: Column(children: [for (final k in acik) MaddeSatiri(k)])) else const Padding(padding: EdgeInsets.all(24), child: Text('Hepsi tamam!', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Baloo', fontSize: 20, color: R.mint, fontWeight: FontWeight.w700))),
              if (biten.isNotEmpty) ...[Bolum('Tamamlanan (${biten.length})'), Kart(ic: const EdgeInsets.symmetric(vertical: 4), child: Column(children: [for (final k in biten) MaddeSatiri(k)]))],
            ]),
    );
  }
}

// ---------------------------------------------------------------- hatırlatmalar
class HatirlatmaEkrani extends ConsumerStatefulWidget {
  const HatirlatmaEkrani({super.key});
  @override
  ConsumerState<HatirlatmaEkrani> createState() => _HatirlatmaEkraniState();
}

class _HatirlatmaEkraniState extends ConsumerState<HatirlatmaEkrani> {
  @override
  Widget build(BuildContext context) {
    ref.watch(depoProvider);
    final d = ref.read(depoProvider.notifier);
    final an = DateTime.now();
    final kendi = d.liste('hatirlatma').where((h) => h.metin('tekrar') == 'gunluk' || h.t.isAfter(an)).toList();
    final oto = yaklasanlar(d, an).where((h) => !kendi.any((k) => k.id == h.anahtar)).take(12).toList();
    final s = d.ayar.getInt('beslenmeSaat') ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Hatırlatmalar')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: R.pembe,
        foregroundColor: Colors.white,
        onPressed: () async {
          await ref.read(bildirimProvider).izinIste();
          if (context.mounted) await altPanel(context, (_) => const _HatForm(null));
        },
        icon: const Icon(Icons.add_alert_rounded),
        label: const Text('Ekle'),
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 100), children: [
        if (kIsWeb) const WebBildirimKarti(ayrinti: true),
        if (d.dogdu)
          Kart(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Row(children: [Ikon('biberon', boy: 32, zemin: R.pembeAcik), SizedBox(width: 12), Expanded(child: Text('Beslenme hatırlatması', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)))]),
              const SizedBox(height: 4),
              const Text(kIsWeb ? 'Son beslenmeden bu kadar saat sonrası ana sayfadaki “Yaklaşanlar”da görünür. iPhone’a beslenme bildirimi gönderilmez.' : 'Son beslenmeden bu kadar saat sonra haber verir.', style: TextStyle(color: R.soluk)),
              const SizedBox(height: 12),
              Secim(const {'0': 'Kapalı', '2': '2 saat', '3': '3 saat', '4': '4 saat'}, '$s', (x) async {
                await d.ayar.setInt('beslenmeSaat', int.parse(x));
                final b = ref.read(bildirimProvider);
                if (x != '0') await b.izinIste();
                b.planla();
                if (mounted) setState(() {});
              }),
            ]),
          ),
        if (kendi.isNotEmpty) ...[
          const Bolum('Hatırlatmalarım'),
          Kart(
            ic: const EdgeInsets.symmetric(vertical: 4),
            child: Column(children: [
              for (final h in kendi)
                ListTile(
                  leading: const Icon(Icons.notifications_active_rounded, color: R.turuncu),
                  title: Text(h.metin('ad'), style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(h.metin('tekrar') == 'gunluk' ? 'Her gün ${saat(h.t)}' : '${gunAdi(h.t)} ${saat(h.t)}'),
                  trailing: Switch(value: !h.evet('kapali'), onChanged: (x) => d.guncelle(h, {'kapali': !x})),
                  onTap: () => altPanel(context, (_) => _HatForm(h)),
                ),
            ]),
          ),
        ],
        if (oto.isNotEmpty) ...[
          const Bolum('Kendiliğinden gelenler'),
          Kart(ic: const EdgeInsets.symmetric(vertical: 4), child: Column(children: [for (final h in oto) ListTile(leading: Icon(h.anahtar.startsWith('asi') ? Icons.vaccines_rounded : h.anahtar.startsWith('plan') ? Icons.auto_awesome_rounded : Icons.event_rounded, color: R.mavi), title: Text(h.baslik, style: const TextStyle(fontWeight: FontWeight.w700)), subtitle: Text('${gunAdi(h.t)} ${saat(h.t)}\n${h.govde}'))])),
        ],
        if (kendi.isEmpty && oto.isEmpty) const BosDurum('koala', 'Hatırlatma yok', 'Randevu ve aşı hatırlatmaları kendiliğinden eklenir. Dilerseniz kendiniz de ekleyin.'),
      ]),
    );
  }
}

class _HatForm extends ConsumerStatefulWidget {
  final Kayit? k;
  const _HatForm(this.k);
  @override
  ConsumerState<_HatForm> createState() => _HatFormState();
}

class _HatFormState extends ConsumerState<_HatForm> {
  late final _c = TextEditingController(text: widget.k?.metin('ad'));
  late DateTime t = widget.k?.t ?? DateTime.now().add(const Duration(hours: 1));
  late String tekrar = widget.k?.metin('tekrar') == 'gunluk' ? 'gunluk' : 'yok';
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.read(depoProvider.notifier);
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: Text('Hatırlatma', style: Theme.of(context).textTheme.titleLarge)),
        if (widget.k != null)
          IconButton(
            tooltip: 'Sil',
            icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFC93A4E)),
            onPressed: () async {
              await d.sil(widget.k!);
              if (context.mounted) Navigator.pop(context);
            },
          ),
      ]),
      const SizedBox(height: 12),
      TextField(controller: _c, maxLength: 80, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(hintText: 'Örneğin: Doktorun önerdiği damla', counterText: '')),
      const SizedBox(height: 12),
      ZamanSatiri('Zaman', t, (x) => setState(() => t = x), gelecek: true),
      const SizedBox(height: 12),
      Secim(const {'yok': 'Bir kez', 'gunluk': 'Her gün'}, tekrar, (x) => setState(() => tekrar = x)),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: () async {
          if (_c.text.trim().isEmpty) return bilgi(context, 'Ne hatırlatılacağını yazın.');
          if (tekrar == 'yok' && !t.isAfter(DateTime.now())) return bilgi(context, 'İleri bir zaman seçin.');
          await d.kaydet('hatirlatma', {'ad': _c.text.trim(), 't': t.millisecondsSinceEpoch, 'tekrar': tekrar}, id: widget.k?.id);
          if (context.mounted) Navigator.pop(context);
        },
        child: const Text('Kaydet'),
      ),
    ]);
  }
}
