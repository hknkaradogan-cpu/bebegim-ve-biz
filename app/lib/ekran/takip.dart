import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../tema.dart';
import '../veri/depo.dart';
import '../veri/kayit.dart';
import '../veri/sabitler.dart';
import '../veri/yardim.dart';
import 'kayit_paneli.dart';
import 'ortak.dart';

class TakipEkrani extends ConsumerStatefulWidget {
  const TakipEkrani({super.key});
  @override
  ConsumerState<TakipEkrani> createState() => _TakipEkraniState();
}

class _TakipEkraniState extends ConsumerState<TakipEkrani> {
  int _d = 0;
  int _sinir = 60;

  @override
  Widget build(BuildContext context) {
    ref.watch(depoProvider);
    final d = ref.read(depoProvider.notifier);
    if (!d.dogdu) {
      return Scaffold(appBar: AppBar(title: const Text('Günlük Takip')), body: const BosDurum('tavsan', 'Bebeğinizi bekliyoruz', 'Beslenme, uyku ve bez takibi, doğumu ana sayfadan onayladığınızda açılır.'));
    }
    final bugun = gunBasi(DateTime.now());
    final bit = DateTime(bugun.year, bugun.month, bugun.day + 1);
    final gun = const [1, 7, 30][_d];
    final bas = DateTime(bugun.year, bugun.month, bugun.day - gun + 1);
    final o = d.ozet(bas, bit);
    final l = d.liste('takip').where((k) => (k.zaman('bitis') ?? k.t).isAfter(bas) && k.t.isBefore(bit)).toList();
    Widget kutu(String ad, String ikon, String deger, String alt, Color z, Color r, VoidCallback f) => Kart(
          renk: z,
          onTap: f,
          ic: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Row(children: [Ikon(ikon, boy: 40), const Spacer(), Icon(Icons.add_circle_rounded, color: r)]),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(ad, style: TextStyle(color: r, fontWeight: FontWeight.w700)),
              FittedBox(child: Text(deger, style: const TextStyle(fontFamily: 'Baloo', fontSize: 22, height: 1.15, fontWeight: FontWeight.w700))),
              if (alt.isNotEmpty) Text(alt, maxLines: 1, style: const TextStyle(fontSize: 12.5, color: R.soluk)),
            ]),
          ]),
        );
    String ort(num x, String b) => gun == 1 ? '' : 'günde ort. ${ondalikMetin((x / gun * 10).round() / 10)}$b';
    final gruplar = <DateTime, List<Kayit>>{};
    for (final k in l.take(_sinir)) {
      (gruplar[gunBasi(k.t)] ??= []).add(k);
    }
    final suren = d.suruyorUyku;
    return Scaffold(
      appBar: AppBar(title: const Text('Günlük Takip'), actions: [IconButton(tooltip: 'Sesli kayıt', onPressed: () => sesliKayit(context, ref), icon: const Icon(Icons.mic_none_rounded, size: 27))]),
      floatingActionButton: FloatingActionButton.extended(heroTag: 'takip', backgroundColor: R.pembe, foregroundColor: Colors.white, onPressed: () => kayitPaneli(context, ref), icon: const Icon(Icons.add_rounded), label: const Text('Yeni kayıt', style: TextStyle(fontFamily: 'Baloo', fontSize: 16, fontWeight: FontWeight.w600))),
      body: ListView(padding: const EdgeInsets.only(bottom: 96), children: [
        Cipler(const ['Bugün', 'Son 7 gün', 'Son 30 gün'], _d, (i) => setState(() {
              _d = i;
              _sinir = 60;
            })),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
          child: GridView.count(crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.18, children: [
            kutu('Beslenme', 'biberon', '${o.beslenme} kez', gun == 1 ? (o.ml > 0 ? 'toplam ${o.ml} ml' : '') : ort(o.beslenme, ' kez'), const Color(0xFFFFE3EB), R.pembe, () => beslenmeSec(context, ref)),
            kutu(suren == null ? 'Uyku' : 'Uyku · uyuyor', 'uyku', sureMetni(o.uyku), ort(o.uyku.inMinutes / 60, ' sa'), const Color(0xFFE4E9FF), R.mavi, () => hizliKayit(context, ref, 'uyku')),
            kutu('Bez', 'bez', '${o.bez} kez', ort(o.bez, ' kez'), const Color(0xFFDFF5EA), R.mint, () => hizliKayit(context, ref, 'bez')),
            kutu('Bakım ve banyo', 'banyo', '${o.bakim} kez', ort(o.bakim, ' kez'), const Color(0xFFFFEBD6), R.turuncu, () => kayitPaneli(context, ref, tip: 'bakim')),
          ]),
        ),
        if (l.isEmpty)
          const Padding(padding: EdgeInsets.only(top: 12), child: BosDurum('kedi', 'Bu dönemde kayıt yok', 'Yukarıdaki kutulardan birine dokunun; tarih ve saat kendiliğinden eklenir.', boy: 120))
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final g in gruplar.entries) ...[
                Bolum(gunAdi(g.key)),
                Kart(ic: const EdgeInsets.symmetric(vertical: 6), child: Column(children: [for (final k in g.value) _Satir(k, d)])),
              ],
              if (l.length > _sinir) TextButton(onPressed: () => setState(() => _sinir += 100), child: const Text('Daha fazla göster')),
            ]),
          ),
      ]),
    );
  }
}

class _Satir extends ConsumerWidget {
  final Kayit k;
  final Depo d;
  const _Satir(this.k, this.d);
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = tipler[k.metin('tip')] ?? tipler['bakim']!;
    final a = kayitAyrinti(k);
    final kim = d.bul('uye', k.yapan);
    return ListTile(
      onTap: () => kayitPaneli(context, ref, k: k),
      leading: Ikon(t.ikon, boy: 30, zemin: t.zemin),
      title: Text(t.ad, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: a.isEmpty ? null : Text(a, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(saat(k.t), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
        if (kim != null && d.es != null) ...[const SizedBox(width: 10), ProfilResmi(kim, boy: 30, varsayilan: rolAvatar(kim))],
      ]),
    );
  }
}
