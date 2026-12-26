import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../servis/bildirim.dart';
import '../tema.dart';
import '../veri/depo.dart';
import '../veri/kayit.dart';
import '../veri/plan.dart';
import '../veri/yardim.dart';
import 'gelisim.dart';
import 'ortak.dart';
import 'videolar.dart';

(IconData, Color, Color) _bicim(String g) => switch (g) {
      'anne' => (Icons.favorite_rounded, R.pembeAcik, R.pembe),
      'resmi' => (Icons.description_rounded, R.maviAcik, R.mavi),
      'ev' => (Icons.home_rounded, R.turuncuAcik, R.turuncu),
      _ => (Icons.child_care_rounded, R.mintAcik, R.mint),
    };

Future<void> _isaretle(BuildContext c, Depo d, PlanAdimi p, bool yap) async {
  final k = await d.kaydet('plan', {'yapildi': yap, 't': DateTime.now().millisecondsSinceEpoch, 'ad': p.baslik, if (yap) 'kim': d.benId}, id: 'plan_${p.id}');
  if (c.mounted && yap) bilgi(c, 'Harika, tamamlandı!', eylem: 'Geri al', onTap: () => d.guncelle(k, {'yapildi': false}));
}

String _kalan(PlanAdimi p, int gun) {
  final k = p.son - gun;
  if (k == 0) return 'Son gün bugün';
  return k <= 10 ? '$k gün içinde' : '${(k / 7).round()} hafta içinde';
}

/// Ana sayfadaki “Bugün ne yapmalı?” kartı. Doğum onaylanınca kendiliğinden başlar.
class PlanKarti extends ConsumerWidget {
  const PlanKarti({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(depoProvider);
    final d = ref.read(depoProvider.notifier);
    final dogum = d.dogum;
    if (dogum == null) return const SizedBox.shrink();
    final gun = gunFarki(dogum, DateTime.now());
    final l = bugunkuPlan(d, gun);
    void ac() => sayfa(context, const PlanEkrani());
    return Kart(
      renk: const Color(0xFFF1EBFF),
      ic: const EdgeInsets.fromLTRB(16, 12, 8, 10),
      onTap: ac,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Icon(Icons.auto_awesome_rounded, color: R.lavanta, size: 22),
          const SizedBox(width: 8),
          Expanded(child: Text('Bugün ne yapmalı?', style: Theme.of(context).textTheme.titleMedium?.copyWith(color: R.lavanta))),
          const Icon(Icons.chevron_right_rounded, color: R.lavanta),
        ]),
        if (l.isEmpty)
          Padding(padding: const EdgeInsets.only(top: 6, right: 8, bottom: 4), child: Text(gununOnerisi(tamAy(dogum, DateTime.now()), gun)))
        else
          for (final p in l.take(2))
            Row(children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(p.baslik, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
                    Text(_kalan(p, gun), style: const TextStyle(color: R.soluk, fontSize: 13)),
                  ]),
                ),
              ),
              TextButton(onPressed: () => _isaretle(context, d, p, true), child: const Text('Yaptım')),
            ]),
        if (l.length > 2) Text('ve ${l.length - 2} öneri daha', style: const TextStyle(color: R.lavanta, fontSize: 13, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

class PlanEkrani extends ConsumerStatefulWidget {
  const PlanEkrani({super.key});
  @override
  ConsumerState<PlanEkrani> createState() => _PlanEkraniState();
}

class _PlanEkraniState extends ConsumerState<PlanEkrani> {
  String? _acik;

  @override
  Widget build(BuildContext context) {
    ref.watch(depoProvider);
    final d = ref.read(depoProvider.notifier);
    final dogum = d.dogum;
    if (dogum == null) return const _OnIzleme();
    final gun = gunFarki(dogum, DateTime.now()), ay = tamAy(dogum, DateTime.now());
    final g = <PlanDurum, List<PlanAdimi>>{};
    for (final p in dogumPlani) {
      (g[planDurumu(p, gun, planYapildi(d, p))] ??= []).add(p);
    }
    g[PlanDurum.simdi] = bugunkuPlan(d, gun);
    final kapali = d.ayar.getBool('planKapali') == true;
    Widget satirlar(List<PlanAdimi> l, PlanDurum du) => Column(children: [for (final p in l) _satir(d, p, du, dogum, gun)]);
    return Scaffold(
      appBar: AppBar(title: const Text('Bugün ne yapmalı?')),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 36), children: [
        Kart(
          renk: const Color(0xFFFFF3D9),
          onTap: () => launchUrl(Uri.parse(oneriKaynak), mode: LaunchMode.externalApplication),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const IkonKutu(Icons.toys_rounded, Colors.white, R.turuncu),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Günün önerisi', style: Theme.of(context).textTheme.titleMedium), Text(gununOnerisi(ay, gun)), const SizedBox(height: 4), const Text('CDC gelişim önerilerinden uyarlanmıştır.', style: TextStyle(fontSize: 12.5, color: R.soluk))])),
          ]),
        ),
        const Bolum('Şimdi'),
        if (g[PlanDurum.simdi]!.isEmpty) const Kart(child: Text('Şu an yapılacak bir iş yok. Sıradaki adımın günü gelince haber veririz.')) else satirlar(g[PlanDurum.simdi]!, PlanDurum.simdi),
        if ((g[PlanDurum.ileride] ?? []).isNotEmpty) ...[const Bolum('Sırada'), satirlar(g[PlanDurum.ileride]!.take(6).toList(), PlanDurum.ileride)],
        if ((g[PlanDurum.gecti] ?? []).isNotEmpty) ...[
          const Bolum('Zamanı geçenler'),
          const Padding(padding: EdgeInsets.only(bottom: 10), child: Text('Yaptıysanız işaretleyin. Yapılmadıysa aile hekiminize sorun; çoğu sonradan da tamamlanabilir.', style: TextStyle(color: R.soluk))),
          satirlar(g[PlanDurum.gecti]!, PlanDurum.gecti),
        ],
        if ((g[PlanDurum.yapildi] ?? []).isNotEmpty) ...[Bolum('Tamamlanan (${g[PlanDurum.yapildi]!.length})'), satirlar(g[PlanDurum.yapildi]!, PlanDurum.yapildi)],
        const SizedBox(height: 14),
        Kart(
          ic: const EdgeInsets.symmetric(horizontal: 6),
          child: SwitchListTile(
            value: !kapali,
            title: const Text('Günü gelince bildir', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('Saat 10.00’da haber verir'),
            onChanged: (x) async {
              await d.ayar.setBool('planKapali', !x);
              final b = ref.read(bildirimProvider);
              if (x) await b.izinIste();
              b.planla();
              if (mounted) setState(() {});
            },
          ),
        ),
        const SizedBox(height: 14),
        const Text('Günler Sağlık Bakanlığı izlem takvimine göre hesaplanır. Bebeğiniz erken doğduysa ya da özel bir durumu varsa doktorunuzun takvimi geçerlidir. Bu rehber doktor tavsiyesinin yerine geçmez.', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: R.soluk)),
      ]),
    );
  }

  Widget _satir(Depo d, PlanAdimi p, PlanDurum du, DateTime dogum, int gun) {
    final (i, z, r) = _bicim(p.grup);
    final y = du == PlanDurum.yapildi;
    final kay = d.bul('plan', 'plan_${p.id}');
    final acik = _acik == p.id;
    final alt = switch (du) {
      PlanDurum.simdi => _kalan(p, gun),
      PlanDurum.ileride => '${tarih(planGunu(dogum, p.ilk))} · ${p.ilk - gun} gün sonra',
      PlanDurum.gecti => 'Son gün ${tarih(planGunu(dogum, p.son))} idi',
      PlanDurum.yapildi => '${tarih(kay!.t)}${d.es != null && kay.metin('kim').isNotEmpty ? ' · ${d.kimAdi(kay.metin('kim'))}' : ''}',
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Kart(
        kose: 20,
        ic: const EdgeInsets.fromLTRB(12, 10, 10, 10),
        onTap: () => setState(() => _acik = acik ? null : p.id),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            IkonKutu(y ? Icons.check_rounded : i, y ? R.mintAcik : z, y ? R.mint : r, boy: 44),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(p.baslik, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5, color: y ? R.soluk : R.metin)), Text(alt, style: TextStyle(fontSize: 13, color: du == PlanDurum.simdi && p.son - gun <= 3 ? R.turuncu : R.soluk))])),
            Icon(acik ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: R.soluk),
          ]),
          if (acik) ...[
            const SizedBox(height: 10),
            Text(p.metin, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 6),
            Wrap(spacing: 4, children: [
              TextButton.icon(onPressed: () => launchUrl(Uri.parse(p.url), mode: LaunchMode.externalApplication), icon: const Icon(Icons.open_in_new_rounded, size: 18), label: Text('Kaynak: ${p.kaynak}')),
              if (p.rehber != null) TextButton.icon(onPressed: () => rehberAc(context, ref, p.rehber!), icon: const Icon(Icons.menu_book_rounded, size: 18), label: const Text('Rehberi aç')),
              if (p.baslik.contains('aşı')) TextButton.icon(onPressed: () => sayfa(context, const AsiEkrani()), icon: const Icon(Icons.vaccines_rounded, size: 18), label: const Text('Aşı takvimi')),
              if (!y && p.grup != 'ev') TextButton.icon(onPressed: () => sayfa(context, const RandevuEkrani()), icon: const Icon(Icons.event_rounded, size: 18), label: const Text('Randevu ekle')),
            ]),
          ],
          if (acik || du == PlanDurum.simdi)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: y ? OutlinedButton(onPressed: () => _isaretle(context, d, p, false), child: const Text('İşareti kaldır')) : FilledButton.tonal(style: FilledButton.styleFrom(minimumSize: const Size(64, 44), backgroundColor: R.mintAcik, foregroundColor: R.mint), onPressed: () => _isaretle(context, d, p, true), child: const Text('Yaptım')),
            ),
        ]),
      ),
    );
  }
}

/// Doğumdan önce: ne zaman ne yapılacağını tarihsiz gösterir.
class _OnIzleme extends StatelessWidget {
  const _OnIzleme();
  static String _gun(int g) => g <= 60 ? (g == 0 ? 'Doğumda' : '$g. günden itibaren') : '${(g / 30.4).round()}. aydan itibaren';
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Doğumdan sonra')),
        body: ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 36), children: [
          const Kart(renk: R.lavantaAcik, child: Row(children: [Icon(Icons.auto_awesome_rounded, color: R.lavanta), SizedBox(width: 12), Expanded(child: Text('Siz “Bebeğimiz doğdu” deyip tarihi onaylayınca bu adımlar gerçek tarihlerle başlar ve günü gelince bildirim gönderilir.'))])),
          const SizedBox(height: 14),
          Kart(
            ic: const EdgeInsets.symmetric(vertical: 4),
            child: Column(children: [for (final p in dogumPlani) ListTile(leading: IkonKutu(_bicim(p.grup).$1, _bicim(p.grup).$2, _bicim(p.grup).$3, boy: 42), title: Text(p.baslik, style: const TextStyle(fontWeight: FontWeight.w700)), subtitle: Text(_gun(p.ilk)), onTap: () => altPanel<void>(context, (x) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [Text(p.baslik, style: Theme.of(x).textTheme.titleLarge), const SizedBox(height: 10), Text(p.metin, style: Theme.of(x).textTheme.bodyLarge), TextButton.icon(onPressed: () => launchUrl(Uri.parse(p.url), mode: LaunchMode.externalApplication), icon: const Icon(Icons.open_in_new_rounded, size: 18), label: Text('Kaynak: ${p.kaynak}'))])))]),
          ),
        ]),
      );
}

// ---------------------------------------------------------------- acil durum
Future<void> ara(BuildContext c, String no) async {
  final ok = await launchUrl(Uri(scheme: 'tel', path: no.replaceAll(RegExp(r'[^0-9+]'), ''))).catchError((_) => false);
  if (!ok && c.mounted) bilgi(c, 'Arama ekranı açılamadı. $no numarasını elle arayın.');
}

class AcilEkrani extends ConsumerStatefulWidget {
  const AcilEkrani({super.key});
  @override
  ConsumerState<AcilEkrani> createState() => _AcilEkraniState();
}

class _AcilEkraniState extends ConsumerState<AcilEkrani> {
  Widget _no(String no, String ad, IconData i, Color z) => Kart(
        renk: z,
        onTap: () => ara(context, no),
        child: Row(children: [
          Icon(i, color: Colors.white, size: 34),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(no == '114' ? '114’ü ara' : '112’yi ara', style: const TextStyle(fontFamily: 'Baloo', fontSize: 22, height: 1.15, color: Colors.white, fontWeight: FontWeight.w700)), Text(ad, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700))])),
          const Icon(Icons.phone_rounded, color: Colors.white, size: 28),
        ]),
      );

  Widget _liste(List<String> l, List<(String, String)> k) => Kart(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final m in l) Padding(padding: const EdgeInsets.only(bottom: 9), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Padding(padding: EdgeInsets.only(top: 2), child: Icon(Icons.error_rounded, size: 18, color: Color(0xFFC93A4E))), const SizedBox(width: 10), Expanded(child: Text(m))])),
          for (final (a, u) in k) InkWell(onTap: () => launchUrl(Uri.parse(u), mode: LaunchMode.externalApplication), child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text('Kaynak: $a', style: const TextStyle(color: R.mavi, fontSize: 13, fontWeight: FontWeight.w700)))),
        ]),
      );

  Future<void> _yaz(Depo d, String anahtar, String baslik, String ipucu) async {
    final m = await metinSor(context, baslik, ipucu, ilk: d.ayar.getString(anahtar) ?? '');
    if (m == null) return;
    await d.ayar.setString(anahtar, m);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.read(depoProvider.notifier);
    final adres = d.ayar.getString('acilAdres') ?? '', dr = d.ayar.getString('acilDoktor') ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('Acil durum')),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 36), children: [
        _no('112', 'Acil Çağrı Merkezi', Icons.emergency_rounded, const Color(0xFFC93A4E)),
        const SizedBox(height: 12),
        _no('114', 'Zehir Danışma Merkezi (7/24)', Icons.science_rounded, const Color(0xFF8A5BB5)),
        const SizedBox(height: 12),
        Kart(
          ic: const EdgeInsets.symmetric(vertical: 4),
          child: Column(children: [
            ListTile(leading: const Icon(Icons.home_rounded, color: R.mavi), title: Text(adres.isEmpty ? 'Ev adresinizi yazın' : adres, style: const TextStyle(fontWeight: FontWeight.w700)), subtitle: const Text('Ararken panikle unutmamak için. Yalnızca bu telefonda.'), trailing: const Icon(Icons.edit_outlined), onTap: () => _yaz(d, 'acilAdres', 'Ev adresi', 'Mahalle, sokak, kapı no, kat')),
            ListTile(leading: const Icon(Icons.medical_services_rounded, color: R.mint), title: Text(dr.isEmpty ? 'Doktorunuzun telefonunu yazın' : 'Doktoru ara: $dr', style: const TextStyle(fontWeight: FontWeight.w700)), trailing: IconButton(tooltip: 'Doktor telefonunu düzenle', icon: const Icon(Icons.edit_outlined), onPressed: () => _yaz(d, 'acilDoktor', 'Doktor telefonu', '05…')), onTap: () => dr.isEmpty ? _yaz(d, 'acilDoktor', 'Doktor telefonu', '05…') : ara(context, dr)),
          ]),
        ),
        const Bolum('Bebekte beklemeyin'),
        _liste(bebekAcil, bebekAcilKaynak),
        const Bolum('Doğumdan sonra annede beklemeyin'),
        _liste(anneAcil, anneAcilKaynak),
        const SizedBox(height: 14),
        const Text('Listede olmasa bile bir şeylerin ters gittiğini düşünüyorsanız yardım isteyin. Bu sayfa tanı koymaz.', textAlign: TextAlign.center, style: TextStyle(color: R.soluk)),
      ]),
    );
  }
}

// ---------------------------------------------------------------- anne bölümü
const _ruh = {5: ('Çok iyi', Icons.sentiment_very_satisfied_rounded, R.mint), 4: ('İyi', Icons.sentiment_satisfied_rounded, R.mint), 3: ('İdare eder', Icons.sentiment_neutral_rounded, R.turuncu), 2: ('Kötü', Icons.sentiment_dissatisfied_rounded, R.lavanta), 1: ('Çok kötü', Icons.sentiment_very_dissatisfied_rounded, Color(0xFFC93A4E))};

/// Son iki haftada en az üç günü kötü geçen anneye destek önerilir (tanı değildir).
bool destekOner(List<Kayit> l, DateTime an) => l.where((k) => an.difference(k.t).inDays < 14 && (k.sayi('ruh') ?? 3) <= 2).length >= 3;

class AnneEkrani extends ConsumerWidget {
  const AnneEkrani({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(depoProvider);
    final d = ref.read(depoProvider.notifier);
    final an = DateTime.now();
    final l = d.liste('anne');
    final id = 'anne_${an.year}${an.month.toString().padLeft(2, '0')}${an.day.toString().padLeft(2, '0')}';
    final bugun = d.bul('anne', id);
    final dogum = d.dogum;
    final gun = dogum == null ? null : gunFarki(dogum, an);
    Future<void> yaz(Map<String, dynamic> f) => d.kaydet('anne', {'t': an.millisecondsSinceEpoch, ...?bugun?.veri, ...f}, id: id);
    Widget sayac(String ad, String birim, String k, IconData i, Color r, {int en = 20}) {
      final v = bugun?.sayi(k) ?? 0;
      return Kart(
        kose: 20,
        ic: const EdgeInsets.fromLTRB(14, 8, 6, 8),
        child: Row(children: [
          Icon(i, color: r),
          const SizedBox(width: 12),
          Expanded(child: Text(ad, style: const TextStyle(fontWeight: FontWeight.w700))),
          IconButton(tooltip: '$ad azalt', onPressed: v > 0 ? () => yaz({k: v - 1}) : null, icon: const Icon(Icons.remove_circle_outline_rounded)),
          Text('$v $birim', style: const TextStyle(fontFamily: 'Baloo', fontWeight: FontWeight.w700, fontSize: 17)),
          IconButton(tooltip: '$ad artır', onPressed: v < en ? () => yaz({k: v + 1}) : null, icon: const Icon(Icons.add_circle_outline_rounded, color: R.pembe)),
        ]),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Anne bölümü')),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 36), children: [
        Kart(
          renk: R.pembeAcik,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Bugün kendini nasıl hissediyorsun?', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              for (final e in _ruh.entries)
                Semantics(
                  button: true,
                  selected: bugun?.sayi('ruh') == e.key,
                  label: e.value.$1,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => yaz({'ruh': e.key}),
                    child: Container(padding: const EdgeInsets.all(5), decoration: BoxDecoration(shape: BoxShape.circle, color: bugun?.sayi('ruh') == e.key ? Colors.white : Colors.transparent), child: Icon(e.value.$2, size: 42, color: bugun?.sayi('ruh') == e.key ? e.value.$3 : R.soluk)),
                  ),
                ),
            ]),
            if (bugun?.sayi('ruh') != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(bugun!.sayi('ruh')! <= 2 ? 'Zor bir gün olabilir. Eşine ya da güvendiğin birine “bugün iyi değilim” de; yardım istemek iyi bir adımdır.' : 'Kaydedildi: ${_ruh[bugun.sayi('ruh')]!.$1}')),
          ]),
        ),
        if (destekOner(l, an)) ...[
          const SizedBox(height: 12),
          Kart(
            renk: R.lavantaAcik,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('Son iki haftada birkaç gün zor geçmiş görünüyor. Doğumdan sonraki uzun süren üzüntü ve kaygı sık görülür ve tedavi edilir. Aile hekiminle konuşmanı öneririz. Kendine ya da bebeğe zarar verme düşüncen olursa hemen 112’yi ara.', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              FilledButton.icon(onPressed: () => sayfa(context, const RandevuEkrani()), icon: const Icon(Icons.event_available_rounded), label: const Text('Randevu ekle')),
            ]),
          ),
        ],
        const Bolum('Bugün kendim için'),
        sayac('Su', 'bardak', 'su', Icons.local_drink_rounded, R.mavi),
        const SizedBox(height: 10),
        sayac('Öğün', 'öğün', 'ogun', Icons.restaurant_rounded, R.turuncu, en: 8),
        const SizedBox(height: 10),
        sayac('Dinlenme', 'kez', 'dinlen', Icons.bed_rounded, R.lavanta),
        if (gun != null && gun <= 60) ...[
          const Bolum('Lohusalık kontrolleri'),
          Kart(
            ic: const EdgeInsets.symmetric(vertical: 4),
            child: Column(children: [
              for (final p in dogumPlani.where((p) => p.grup == 'anne'))
                Builder(builder: (_) {
                  final y = planYapildi(d, p);
                  return ListTile(
                    onTap: () => _isaretle(context, d, p, !y),
                    leading: Icon(y ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, color: y ? R.mint : R.soluk, size: 28),
                    title: Text(p.baslik, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${kisaTarih(planGunu(dogum!, p.ilk))} – ${kisaTarih(planGunu(dogum, p.son))}\n${p.metin}'),
                  );
                }),
            ]),
          ),
        ],
        const Bolum('İyi gelen küçük şeyler'),
        const Kart(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('• Bebek uyurken sen de uzan; işler bekleyebilir.'),
            SizedBox(height: 6),
            Text('• Eşine tek bir somut iş söyle: “Bu gece bez değişimi sende.”'),
            SizedBox(height: 6),
            Text('• Emzirirken yanında su ve atıştırmalık bulundur.'),
            SizedBox(height: 6),
            Text('• Ziyaretleri kısa tut. Hayır demek hakkın.'),
            SizedBox(height: 6),
            Text('• Doktorun izin verince kısa yürüyüşlere çık.'),
          ]),
        ),
        if (l.length > 1) ...[
          const Bolum('Son günler'),
          Kart(ic: const EdgeInsets.symmetric(vertical: 4), child: Column(children: [for (final k in l.take(14)) ListTile(leading: Icon(_ruh[k.sayi('ruh') ?? 3]!.$2, color: k.sayi('ruh') == null ? R.soluk : _ruh[k.sayi('ruh')]!.$3), title: Text(gunAdi(k.t), style: const TextStyle(fontWeight: FontWeight.w700)), subtitle: Text([if (k.sayi('ruh') != null) _ruh[k.sayi('ruh')]!.$1, if ((k.sayi('su') ?? 0) > 0) '${k.sayi('su')} bardak su', if ((k.sayi('ogun') ?? 0) > 0) '${k.sayi('ogun')} öğün'].join(' · ')))])),
        ],
        const SizedBox(height: 14),
        OutlinedButton.icon(onPressed: () => sayfa(context, const AcilEkrani()), icon: const Icon(Icons.emergency_rounded), label: const Text('Ne zaman beklememeli?')),
        const SizedBox(height: 10),
        const Text('Bu bölümdeki kayıtları eşin de görür.', textAlign: TextAlign.center, style: TextStyle(color: R.soluk, fontSize: 13)),
      ]),
    );
  }
}
