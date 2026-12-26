import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../servis/bildirim.dart';
import '../servis/bulut.dart';
import '../tema.dart';
import '../veri/depo.dart';
import '../veri/sabitler.dart';
import '../veri/yardim.dart';
import 'anilar.dart';
import 'araclar.dart';
import 'ayarlar.dart';
import 'foto_sec.dart';
import 'gelisim.dart';
import 'hesap.dart';
import 'kayit_paneli.dart';
import 'listeler.dart';
import 'ortak.dart';
import 'plan.dart';
import 'web_bildirim.dart';

class AnaEkran extends ConsumerWidget {
  const AnaEkran({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(depoProvider);
    final d = ref.read(depoProvider.notifier);
    final b = d.bebek;
    if (b == null) return const SizedBox.shrink();
    final tt = Theme.of(context).textTheme;
    final ben = d.ben;
    final ad = b.metin('ad');
    final an = DateTime.now();
    final hat = yaklasanlar(d, an).take(3).toList();
    final gorev = d.liste('gorev').where((g) => !g.evet('bitti')).take(3).toList();
    final ani = d.liste('ani').where((a) => a.metin('foto').isNotEmpty).take(8).toList();
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 28), children: [
          Row(children: [
            Semantics(button: true, label: 'Profil resmimi değiştir', child: InkWell(customBorder: const CircleBorder(), onTap: ben == null ? null : () => profilResmiDegistir(context, ref, ben), child: ProfilResmi(ben, boy: 50, varsayilan: rolAvatar(ben), cerceve: true))),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(an.hour < 6 ? 'İyi geceler' : an.hour < 12 ? 'Günaydın' : an.hour < 18 ? 'İyi günler' : 'İyi akşamlar', style: const TextStyle(color: R.soluk, fontSize: 13.5)),
                Text(ben == null ? '' : d.kimAdi(ben.id), maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.titleLarge),
              ]),
            ),
            IconButton(tooltip: 'Hatırlatmalar', onPressed: () => sayfa(context, const HatirlatmaEkrani()), icon: const Icon(Icons.notifications_none_rounded, size: 28)),
            IconButton(tooltip: 'Ayarlar', onPressed: () => sayfa(context, const AyarlarEkrani()), icon: const Icon(Icons.settings_outlined, size: 27)),
          ]),
          const SizedBox(height: 14),
          Column(children: [
            Semantics(button: true, label: 'Bebeğin fotoğrafını değiştir', child: InkWell(customBorder: const CircleBorder(), onTap: () => profilResmiDegistir(context, ref, b), child: ProfilResmi(b, boy: 128, cerceve: true))),
            const SizedBox(height: 10),
            Text(ad.isEmpty ? 'Bebeğimiz' : ad, textAlign: TextAlign.center, style: tt.headlineMedium),
            if (d.dogdu) Text(yasMetni(d.dogum!, an), style: const TextStyle(color: R.soluk, fontSize: 16, fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 18),
          if (kIsWeb) const WebBildirimKarti(),
          if (d.dogdu) ..._dogumSonrasi(context, ref, d) else ..._dogumOncesi(context, ref, d),
          const Bolum('Yaklaşanlar'),
          if (hat.isEmpty)
            Kart(onTap: () => sayfa(context, const HatirlatmaEkrani()), child: const Row(children: [IkonKutu(Icons.add_alert_rounded, R.turuncuAcik, R.turuncu), SizedBox(width: 14), Expanded(child: Text('Hatırlatma ya da randevu ekleyin.'))]))
          else
            Kart(
              ic: const EdgeInsets.symmetric(vertical: 6),
              child: Column(children: [
                for (final h in hat) ListTile(leading: IkonKutu(h.anahtar.startsWith('asi') ? Icons.vaccines_rounded : h.anahtar.startsWith('plan') ? Icons.auto_awesome_rounded : Icons.notifications_active_rounded, R.turuncuAcik, R.turuncu, boy: 44), title: Text(h.baslik, style: const TextStyle(fontWeight: FontWeight.w700)), subtitle: Text('${gunAdi(h.t)} ${saat(h.t)}${h.govde.isEmpty || h.govde == 'Hatırlatma' || h.govde == 'Günlük hatırlatma' ? '' : '\n${h.govde}'}', maxLines: 3, overflow: TextOverflow.ellipsis), onTap: () => sayfa(context, h.anahtar.startsWith('asi') ? const AsiEkrani() : h.anahtar.startsWith('plan') ? const PlanEkrani() : const HatirlatmaEkrani())),
              ]),
            ),
          Bolum('Anne–baba görevleri', eylem: 'Tümü', onTap: () => sayfa(context, const ListeEkrani('gorev'))),
          if (gorev.isEmpty)
            Kart(onTap: () => sayfa(context, const ListeEkrani('gorev')), child: const Row(children: [IkonKutu(Icons.task_alt_rounded, R.mintAcik, R.mint), SizedBox(width: 14), Expanded(child: Text('Açık görev yok. Yeni görev ekleyin.'))]))
          else
            Kart(ic: const EdgeInsets.symmetric(vertical: 4), child: Column(children: [for (final g in gorev) MaddeSatiri(g)])),
          Bolum('Son anılar', eylem: 'Tümü', onTap: () => sayfa(context, const AnilarEkrani())),
          if (ani.isEmpty)
            Kart(onTap: () => aniEkle(context, ref), child: const Row(children: [Ikon('foto', boy: 38, zemin: R.mintAcik), SizedBox(width: 14), Expanded(child: Text('İlk fotoğrafınızı ekleyin. Yalnızca siz ve eşiniz görür.'))]))
          else
            SizedBox(
              height: 122,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: ani.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (_, i) => GestureDetector(onTap: () => sayfa(context, AniDetay(ani[i].id)), child: ClipRRect(borderRadius: BorderRadius.circular(22), child: SizedBox(width: 108, child: FotoGorsel(ani[i].metin('foto'), onbellek: 330)))),
              ),
            ),
          const _YedekKarti(),
        ]),
      ),
    );
  }

  List<Widget> _dogumSonrasi(BuildContext context, WidgetRef ref, Depo d) {
    final an = DateTime.now();
    final bas = gunBasi(an);
    final o = d.ozet(bas, bas.add(const Duration(days: 1)));
    final bes = d.sonTakip(beslenmeTipleri), uyku = d.sonTakip({'uyku'}), suren = d.suruyorUyku;
    Widget hizli(String ad, String ikon, Color z, Color r, VoidCallback f, {VoidCallback? uzun, bool vurgu = false}) => Kart(
          renk: z,
          ic: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          onTap: f,
          onLongPress: uzun,
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Ikon(ikon, boy: 46), const SizedBox(height: 6), FittedBox(child: Text(ad, style: TextStyle(fontFamily: 'Baloo', fontSize: 16, fontWeight: FontWeight.w700, color: r)))]),
        );
    return [
      const PlanKarti(),
      const SizedBox(height: 14),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: _SonKart('Son beslenme', bes == null ? 'Henüz kayıt yok' : once(bes.t), bes == null ? '' : '${tipler[bes.metin('tip')]?.ad ?? ''} ${kayitAyrinti(bes)}'.trim(), const Color(0xFFFFEEF3), R.pembe)),
        const SizedBox(width: 12),
        Expanded(child: _SonKart(suren != null ? 'Şu an uyuyor' : 'Son uyku', suren != null ? sureMetni(an.difference(suren.t)) : (uyku == null ? 'Henüz kayıt yok' : once(uyku.zaman('bitis') ?? uyku.t)), suren != null ? '${saat(suren.t)} itibarıyla' : (uyku?.zaman('bitis') == null ? '' : '${sureMetni(uyku!.zaman('bitis')!.difference(uyku.t))} uyudu'), const Color(0xFFEAEEFF), R.mavi)),
      ]),
      const SizedBox(height: 14),
      Izgara(
        sutun: 3,
        boy: 108,
        children: [
          hizli('Beslenme', 'biberon', const Color(0xFFFFDDE7), R.pembe, () => beslenmeSec(context, ref), uzun: () => kayitPaneli(context, ref, tip: 'anne_sutu')),
          hizli(suren == null ? 'Uyudu' : 'Uyandı', 'uyku', const Color(0xFFDDE5FF), R.mavi, () => hizliKayit(context, ref, 'uyku'), uzun: () => kayitPaneli(context, ref, tip: 'uyku')),
          hizli('Bez', 'bez', const Color(0xFFD8F2E5), R.mint, () => hizliKayit(context, ref, 'bez'), uzun: () => kayitPaneli(context, ref, tip: 'bez')),
          hizli('Bakım', 'bakim', const Color(0xFFFFE6CC), R.turuncu, () => hizliKayit(context, ref, 'bakim'), uzun: () => kayitPaneli(context, ref, tip: 'bakim')),
          hizli(kIsWeb ? 'Hızlı kayıt' : 'Sesli kayıt', 'ses', const Color(0xFFE9DFFF), R.lavanta, () => sesliKayit(context, ref)),
          hizli('Fotoğraf', 'foto', const Color(0xFFD9F3EC), R.mint, () => aniEkle(context, ref)),
        ],
      ),
      const SizedBox(height: 14),
      Kart(
        onTap: () => context.go('/takip'),
        child: Row(children: [
          const IkonKutu(Icons.today_rounded, R.lavantaAcik, R.lavanta),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Bugünün özeti', style: Theme.of(context).textTheme.titleMedium), Text('${o.beslenme} beslenme · ${sureMetni(o.uyku)} uyku · ${o.bez} bez', style: const TextStyle(color: R.soluk))])),
          const Icon(Icons.chevron_right_rounded, color: R.soluk),
        ]),
      ),
      const Bolum('Araçlar'),
      const AracIzgara(),
    ];
  }

  List<Widget> _dogumOncesi(BuildContext context, WidgetRef ref, Depo d) {
    final t = d.bebek!.zaman('tahmini');
    final kalan = t == null ? null : gunFarki(DateTime.now(), t);
    final tt = Theme.of(context).textTheme;
    (int, int) say(String tur) {
      final l = d.liste(tur);
      return (l.where((x) => x.evet('bitti')).length, l.length);
    }

    Widget kutu(String ad, IconData i, Color z, Color r, String alt, Widget w) => Kart(onTap: () => sayfa(context, w), child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [IkonKutu(i, z, r), const SizedBox(height: 10), Text(ad, maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.titleMedium), Text(alt, maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.bodySmall)]));
    String oran(String tur) {
      final (a, b) = say(tur);
      return b == 0 ? 'Listeyi başlatın' : '$a / $b hazır';
    }

    final rnd = d.liste('randevu').where((r) => r.t.isAfter(DateTime.now())).toList();
    return [
      Kart(
        renk: const Color(0xFFFFE3EB),
        child: Column(children: [
          if (kalan == null)
            const Text('Tahmini doğum tarihini ayarlardan girin.')
          else if (kalan > 0) ...[
            Text('$kalan', style: tt.headlineMedium?.copyWith(fontSize: 58, height: 1, color: R.pembe)),
            Text('gün kaldı', style: tt.titleLarge),
            Text('Tahmini doğum: ${tarih(t!)}', style: const TextStyle(color: R.soluk)),
          ] else ...[
            Text(kalan == 0 ? 'Beklenen gün bugün' : 'Beklenen günü ${-kalan} gün geçti', style: tt.titleLarge),
            const Text('Her bebek kendi zamanında gelir. Takip için doktorunuzla görüşmeyi unutmayın.', textAlign: TextAlign.center, style: TextStyle(color: R.soluk)),
          ],
          const SizedBox(height: 14),
          SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: () => dogumOnayla(context, ref), icon: const Icon(Icons.celebration_rounded), label: const Text('Bebeğimiz doğdu'))),
        ]),
      ),
      const SizedBox(height: 14),
      Izgara(sutun: 2, boy: 146, children: [
        kutu('Hastane çantası', Icons.luggage_rounded, R.lavantaAcik, R.lavanta, oran('canta'), const ListeEkrani('canta')),
        kutu('Bebek alışverişi', Icons.shopping_bag_rounded, R.turuncuAcik, R.turuncu, oran('alisveris'), const ListeEkrani('alisveris')),
        kutu('Randevular', Icons.event_available_rounded, R.maviAcik, R.mavi, rnd.isEmpty ? 'Randevu ekleyin' : '${kisaTarih(rnd.last.t)} ${saat(rnd.last.t)}', const RandevuEkrani()),
        kutu('Hazırlıklar', Icons.checklist_rounded, R.mintAcik, R.mint, oran('gorev'), const ListeEkrani('gorev')),
        kutu('Acil durum', Icons.emergency_rounded, const Color(0xFFFFDDE1), const Color(0xFFC93A4E), '112 ve belirtiler', const AcilEkrani()),
        kutu('Doğumdan sonra', Icons.auto_awesome_rounded, R.pembeAcik, R.pembe, 'Adım adım rehber', const PlanEkrani()),
      ]),
    ];
  }
}

/// Doğum yalnızca anne ya da baba onayıyla kaydedilir; tahmini tarih geçince kendiliğinden değişmez.
Future<void> dogumOnayla(BuildContext c, WidgetRef ref) async {
  final an = DateTime.now();
  final t = await tarihSec(c, an, enAz: an.subtract(const Duration(days: 365)), enCok: an);
  if (t == null || !c.mounted) return;
  if (!await onay(c, 'Hoş geldin bebek!', 'Doğum tarihi ${tarih(t)} olarak kaydedilsin mi? Uygulama doğum sonrası moda geçecek.', evet: 'Onayla', tehlike: false)) return;
  final d = ref.read(depoProvider.notifier);
  await d.guncelle(d.bebek!, {'dogdu': true, 'dogum': t.millisecondsSinceEpoch});
  // Doğum sonrası rehber kendiliğinden başlar; bildirim izni burada istenir.
  await ref.read(bildirimProvider).izinIste();
  if (c.mounted) await sayfa(c, const PlanEkrani());
}

class _SonKart extends StatelessWidget {
  final String ad, deger, alt;
  final Color z, r;
  const _SonKart(this.ad, this.deger, this.alt, this.z, this.r);
  @override
  Widget build(BuildContext context) => Kart(
        renk: z,
        ic: const EdgeInsets.fromLTRB(16, 13, 12, 13),
        child: SizedBox(
          height: MediaQuery.textScalerOf(context).scale(70),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(ad, maxLines: 1, style: TextStyle(color: r, fontWeight: FontWeight.w700, fontSize: 13)),
            const Spacer(),
            FittedBox(child: Text(deger, style: const TextStyle(fontFamily: 'Baloo', fontWeight: FontWeight.w700, fontSize: 18, height: 1.15))),
            Text(alt.isEmpty ? ' ' : alt, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: R.soluk)),
          ]),
        ),
      );
}

class _YedekKarti extends ConsumerWidget {
  const _YedekKarti();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = ref.watch(bulutProvider);
    if (!b.hazir || b.aileId.isNotEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Kart(renk: R.maviAcik, onTap: () => sayfa(context, const HesapEkrani()), child: const Row(children: [IkonKutu(Icons.cloud_upload_rounded, Colors.white, R.mavi), SizedBox(width: 14), Expanded(child: Text('Hesap açın: kayıtlar yedeklensin, eşinizle ortak kullanın.', style: TextStyle(fontWeight: FontWeight.w700))), Icon(Icons.chevron_right_rounded, color: R.mavi)])),
    );
  }
}
