import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../servis/foto.dart';
import '../tema.dart';
import '../veri/kayit.dart';
import '../veri/yardim.dart';

class Kart extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap, onLongPress;
  final Color renk;
  final EdgeInsets ic;
  final double kose;
  const Kart({super.key, required this.child, this.onTap, this.onLongPress, this.renk = Colors.white, this.ic = const EdgeInsets.all(16), this.kose = 24});
  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(kose), boxShadow: const [BoxShadow(color: Color(0x14704A6B), blurRadius: 18, offset: Offset(0, 6))]),
        child: Material(
          color: renk,
          borderRadius: BorderRadius.circular(kose),
          clipBehavior: Clip.antiAlias,
          child: InkWell(onTap: onTap, onLongPress: onLongPress, child: Padding(padding: ic, child: child)),
        ),
      );
}

class Bolum extends StatelessWidget {
  final String ad;
  final String? eylem;
  final VoidCallback? onTap;
  const Bolum(this.ad, {super.key, this.eylem, this.onTap});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 22, 0, 8),
        child: Row(children: [
          Expanded(child: Text(ad, style: Theme.of(context).textTheme.titleLarge)),
          if (eylem != null) TextButton(onPressed: onTap, child: Text(eylem!)),
        ]),
      );
}

class BosDurum extends StatelessWidget {
  final String resim, baslik, metin;
  final String? dugme;
  final VoidCallback? onTap;
  final double boy;
  const BosDurum(this.resim, this.baslik, this.metin, {super.key, this.dugme, this.onTap, this.boy = 150});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Image.asset('assets/bos_$resim.png', height: boy),
            const SizedBox(height: 14),
            Text(baslik, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(metin, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: R.soluk)),
            if (dugme != null) ...[const SizedBox(height: 18), FilledButton(onPressed: onTap, child: Text(dugme!))],
          ]),
        ),
      );
}

class Ikon extends StatelessWidget {
  final String ad;
  final double boy;
  final Color? zemin;
  const Ikon(this.ad, {super.key, this.boy = 40, this.zemin});
  @override
  Widget build(BuildContext context) {
    final r = Image.asset('assets/ikon/$ad.png', width: boy, height: boy);
    if (zemin == null) return r;
    return Container(padding: EdgeInsets.all(boy * .24), decoration: BoxDecoration(color: zemin, borderRadius: BorderRadius.circular(boy * .42)), child: r);
  }
}

class IkonKutu extends StatelessWidget {
  final IconData ikon;
  final Color zemin, renk;
  final double boy;
  const IkonKutu(this.ikon, this.zemin, this.renk, {super.key, this.boy = 48});
  @override
  Widget build(BuildContext context) => Container(width: boy, height: boy, decoration: BoxDecoration(color: zemin, borderRadius: BorderRadius.circular(boy * .34)), child: Icon(ikon, color: renk, size: boy * .54));
}

/// Yerelde varsa dosyadan, yoksa buluttan gelen özel fotoğraf.
class FotoGorsel extends ConsumerStatefulWidget {
  final String id;
  final BoxFit fit;
  final int? onbellek;
  const FotoGorsel(this.id, {super.key, this.fit = BoxFit.cover, this.onbellek});
  @override
  ConsumerState<FotoGorsel> createState() => _FotoGorselState();
}

class _FotoGorselState extends ConsumerState<FotoGorsel> {
  late Future<File?> _g = ref.read(fotoProvider).getir(widget.id);
  @override
  void didUpdateWidget(FotoGorsel o) {
    super.didUpdateWidget(o);
    if (o.id != widget.id) _g = ref.read(fotoProvider).getir(widget.id);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<File?>(
        future: _g,
        builder: (c, s) {
          if (s.data != null) return Image.file(s.data!, fit: widget.fit, cacheWidth: widget.onbellek, gaplessPlayback: true, errorBuilder: (_, _, _) => const _FotoYok());
          if (s.connectionState != ConnectionState.done) return const ColoredBox(color: Color(0xFFF7EEF3), child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4))));
          return const _FotoYok();
        },
      );
}

class _FotoYok extends StatelessWidget {
  const _FotoYok();
  @override
  Widget build(BuildContext context) => const ColoredBox(color: Color(0xFFF7EEF3), child: Center(child: Icon(Icons.cloud_off_rounded, color: R.soluk)));
}

/// Anne, baba ve bebek için yuvarlak profil resmi.
class ProfilResmi extends StatelessWidget {
  final Kayit? k;
  final double boy;
  final String varsayilan;
  final bool cerceve;
  const ProfilResmi(this.k, {super.key, this.boy = 48, this.varsayilan = 'bebek', this.cerceve = false});
  @override
  Widget build(BuildContext context) {
    final f = k?.metin('foto') ?? '';
    final a = k?.metin('avatar') ?? '';
    final Widget ic = f.isNotEmpty ? FotoGorsel(f, onbellek: (boy * 3).round()) : Image.asset('assets/avatar/${a.isEmpty ? varsayilan : a}.png', fit: BoxFit.cover);
    final daire = ClipOval(child: SizedBox(width: boy, height: boy, child: ic));
    if (!cerceve) return daire;
    return Container(
      padding: EdgeInsets.all(boy * .035 + 2),
      decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white, boxShadow: [BoxShadow(color: Color(0x26B0507A), blurRadius: 24, offset: Offset(0, 8))]),
      child: daire,
    );
  }
}

String rolAvatar(Kayit? k) => k?.metin('rol') == 'baba' ? 'baba' : 'anne';

void bilgi(BuildContext c, String m, {String? eylem, VoidCallback? onTap}) {
  final s = ScaffoldMessenger.of(c);
  s.clearSnackBars();
  s.showSnackBar(SnackBar(content: Text(m), duration: Duration(seconds: eylem == null ? 3 : 5), persist: false, action: eylem == null ? null : SnackBarAction(label: eylem, onPressed: onTap ?? () {})));
}

Future<bool> onay(BuildContext c, String baslik, String metin, {String evet = 'Sil', bool tehlike = true}) async =>
    await showDialog<bool>(
      context: c,
      builder: (d) => AlertDialog(
        title: Text(baslik),
        content: Text(metin),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Vazgeç')),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: tehlike ? const Color(0xFFC93A4E) : R.pembe, minimumSize: const Size(64, 46)), onPressed: () => Navigator.pop(d, true), child: Text(evet)),
        ],
      ),
    ) ??
    false;

Future<T?> sayfa<T>(BuildContext c, Widget w) => Navigator.of(c, rootNavigator: true).push<T>(MaterialPageRoute(builder: (_) => w));

Future<T?> altPanel<T>(BuildContext c, Widget Function(BuildContext) b) => showModalBottomSheet<T>(
      context: c,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (x) => Padding(padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(x).bottom), child: SingleChildScrollView(child: b(x))),
    );

Future<DateTime?> tarihSec(BuildContext c, DateTime ilk, {DateTime? enAz, DateTime? enCok}) => showDatePicker(
      context: c,
      initialDate: ilk,
      firstDate: enAz ?? DateTime(2015),
      lastDate: enCok ?? DateTime(DateTime.now().year + 6),
    );

Future<DateTime?> zamanSec(BuildContext c, DateTime ilk, {DateTime? enAz, DateTime? enCok}) async {
  final g = await tarihSec(c, ilk, enAz: enAz, enCok: enCok);
  if (g == null || !c.mounted) return null;
  final s = await showTimePicker(context: c, initialTime: TimeOfDay.fromDateTime(ilk));
  return s == null ? null : DateTime(g.year, g.month, g.day, s.hour, s.minute);
}

/// Dokununca tarih/saat seçtiren satır.
class ZamanSatiri extends StatelessWidget {
  final String etiket;
  final DateTime? t;
  final bool saatli, gelecek;
  final void Function(DateTime) degisti;
  const ZamanSatiri(this.etiket, this.t, this.degisti, {super.key, this.saatli = true, this.gelecek = false});
  @override
  Widget build(BuildContext context) => Kart(
        ic: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        kose: 18,
        onTap: () async {
          final an = DateTime.now();
          final ilk = t ?? an;
          final enCok = gelecek ? null : an;
          final s = saatli ? await zamanSec(context, ilk, enCok: enCok) : await tarihSec(context, ilk, enCok: enCok);
          if (s == null) return;
          degisti(!gelecek && s.isAfter(an) ? an : s);
        },
        child: Row(children: [
          const Icon(Icons.schedule_rounded, color: R.pembe),
          const SizedBox(width: 12),
          Expanded(child: Text(etiket, style: const TextStyle(fontWeight: FontWeight.w700))),
          Text(t == null ? 'Seçin' : (saatli ? tarihSaat(t!) : tarih(t!)), style: const TextStyle(color: R.pembe, fontWeight: FontWeight.w700)),
        ]),
      );
}

class Secim extends StatelessWidget {
  final Map<String, String> secenek;
  final String? secili;
  final void Function(String) degisti;
  const Secim(this.secenek, this.secili, this.degisti, {super.key});
  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, runSpacing: 8, children: [for (final e in secenek.entries) ChoiceChip(label: Text(e.value), selected: secili == e.key, onSelected: (_) => degisti(e.key))]);
}

/// Yatay kayan sekme çipleri.
class Cipler extends StatelessWidget {
  final List<String> ad;
  final int secili;
  final void Function(int) degisti;
  const Cipler(this.ad, this.secili, this.degisti, {super.key});
  @override
  Widget build(BuildContext context) => SizedBox(
        height: 48,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          itemCount: ad.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, i) => Center(child: ChoiceChip(label: Text(ad[i]), selected: i == secili, onSelected: (_) => degisti(i))),
        ),
      );
}

/// Yazı boyutu büyütüldüğünde taşmayan, sabit yükseklikli ızgara.
class Izgara extends StatelessWidget {
  final int sutun;
  final double boy;
  final List<Widget> children;
  const Izgara({super.key, required this.sutun, required this.boy, required this.children});
  @override
  Widget build(BuildContext context) => GridView(
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: sutun, mainAxisSpacing: 12, crossAxisSpacing: 12, mainAxisExtent: boy * .55 + MediaQuery.textScalerOf(context).scale(boy * .45)),
        children: children,
      );
}
