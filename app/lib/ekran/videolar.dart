import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../servis/bulut.dart';
import '../servis/icerik.dart';
import '../servis/ses_calar.dart';
import '../servis/ses_komut.dart' show kucuk;
import '../tema.dart';
import '../veri/depo.dart';
import '../veri/yardim.dart';
import 'kabuk.dart';
import 'kendi_ninnim.dart';
import 'oynatici.dart';
import 'ortak.dart';
import 'yonetim.dart';

const videoKat = {'uzun': 'Uzun videolar', 'masal': 'Masallar', 'oyun': 'Eğlence', 'ogren': 'Öğrenme', 'uyku': 'Uyku öncesi', 'bakim': 'Bebek bakımı', 'beslenme': 'Beslenme', 'gelisim': 'Çocuk gelişimi', 'ebeveyn': 'Anne–baba eğitimi', 'masaj': 'Masaj ve etkinlik'};
const sesKat = {'ninni': 'Ninniler', 'melodi': 'Melodiler', 'doga': 'Doğa sesleri', 'gurultu': 'Beyaz gürültü'};
const cocukKat = ['uzun', 'masal', 'oyun', 'ogren', 'uyku'];
const uzmanKat = ['bakim', 'beslenme', 'gelisim', 'ebeveyn', 'masaj'];

String dakika(int s) => '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';

class VideolarEkrani extends ConsumerStatefulWidget {
  const VideolarEkrani({super.key});
  @override
  ConsumerState<VideolarEkrani> createState() => _VideolarEkraniState();
}

class _VideolarEkraniState extends ConsumerState<VideolarEkrani> {
  int _s = 0;
  final _ara = TextEditingController();
  int? _yas;
  String _ses = 'ninni', _kat = '';

  static const _sekme = ['Ninniler', 'Çocuk videoları', 'Rehberler', 'Favoriler', 'Uzman videoları'];
  static const _yaslar = {0: 'Tümü', 3: '0–3 ay', 6: '4–6 ay', 9: '7–9 ay', 12: '10–12 ay', 24: '1–2 yaş', 36: '2 yaş +'};

  @override
  void dispose() {
    _ara.dispose();
    super.dispose();
  }

  bool _uyar(String m) => kucuk(m).contains(kucuk(_ara.text.trim()));
  bool _yasUyar(int min, int max) {
    final y = _yas ?? 0;
    if (y == 0) return true;
    final (a, b) = switch (y) { 3 => (0, 3), 6 => (3, 6), 9 => (6, 9), 12 => (9, 12), 24 => (12, 23), _ => (24, 999) };
    return min <= b && max > a;
  }

  @override
  Widget build(BuildContext context) {
    final k = ref.watch(katalogProvider);
    final uzak = ref.watch(uzakVideoProvider).value ?? const <VideoOge>[];
    ref.watch(izlemeProvider);
    final yonetici = ref.watch(bulutProvider.select((b) => b.yonetici));
    return Scaffold(
      appBar: AppBar(title: const Text('Videolar ve Ninniler'), actions: [if (yonetici) IconButton(tooltip: 'İçerik yönetimi', onPressed: () => sayfa(context, const YonetimEkrani()), icon: const Icon(Icons.video_settings_rounded))]),
      body: k.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const BosDurum('koala', 'İçerik açılamadı', 'Uygulamayı kapatıp yeniden açın.'),
        data: (k) {
          final tum = [...uzak, ...k.video];
          // Uzman sekmesi, doktor onaylı bir video eklenene kadar gösterilmez.
          final uzman = uzak.where((v) => uzmanKat.contains(v.kat)).toList();
          final sekme = uzman.isEmpty ? _sekme.sublist(0, 4) : _sekme;
          final sec = _s < sekme.length ? _s : 0;
          return Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
              child: TextField(controller: _ara, onChanged: (_) => setState(() {}), textInputAction: TextInputAction.search, decoration: InputDecoration(hintText: 'Video, ninni ya da rehber ara', prefixIcon: const Icon(Icons.search_rounded), suffixIcon: _ara.text.isEmpty ? null : IconButton(tooltip: 'Aramayı temizle', onPressed: () => setState(_ara.clear), icon: const Icon(Icons.close_rounded)))),
            ),
            Cipler(sekme, sec, (i) => setState(() => _s = i)),
            Expanded(
              child: _ara.text.trim().isNotEmpty
                  ? _arama(k, tum)
                  : switch (sec) { 0 => _ninniler(k), 1 => _videolar(tum.where((v) => !uzmanKat.contains(v.kat)).toList()), 2 => _rehberler(k), 3 => _favori(k, tum), _ => _uzman(uzman) },
            ),
          ]);
        },
      ),
    );
  }

  Widget _arama(Katalog k, List<VideoOge> tum) {
    final s = k.ses.where((x) => _uyar('${x.ad} ${sesKat[x.kat]}')).toList();
    final v = tum.where((x) => _uyar('${x.ad} ${x.acik} ${videoKat[x.kat]}')).toList();
    final r = k.rehber.where((x) => _uyar('${x.ad} ${x.ozet} ${videoKat[x.kat]}')).toList();
    if (s.isEmpty && v.isEmpty && r.isEmpty) return const BosDurum('baykus', 'Sonuç bulunamadı', 'Daha kısa bir sözcükle deneyin.');
    return ListView(padding: const EdgeInsets.fromLTRB(18, 0, 18, 24), children: [
      if (v.isNotEmpty) ...[const Bolum('Videolar'), for (final x in v) VideoSatir(x)],
      if (s.isNotEmpty) ...[const Bolum('Ninniler ve sesler'), for (final x in s) SesSatir(x)],
      if (r.isNotEmpty) ...[const Bolum('Rehberler'), for (final x in r) RehberSatir(x)],
    ]);
  }

  Widget _ninniler(Katalog k) {
    final l = k.ses.where((x) => x.kat == _ses).toList();
    final c = ref.read(sesProvider.notifier);
    final kat = sesKat.keys.toList();
    return Column(children: [
      Cipler([for (final e in sesKat.entries) '${e.value} · ${k.ses.where((x) => x.kat == e.key).length}'], kat.indexOf(_ses), (i) => setState(() => _ses = kat[i])),
      Expanded(
        child: ListView(key: ValueKey(_ses), padding: const EdgeInsets.fromLTRB(18, 8, 18, 24), children: [
        Kart(
          renk: const Color(0xFF3B3566),
          onTap: () => zamanlayiciSec(context, ref),
          child: const Row(children: [
            Icon(Icons.bedtime_rounded, color: Color(0xFFFFE08A), size: 34),
            SizedBox(width: 14),
            Expanded(child: Text(kIsWeb ? 'Ekran kilitlenince ses durabilir. Uyku zamanlayıcısını kurmak için dokunun.' : 'Ekranı kapatsanız da çalmaya devam eder. Uyku zamanlayıcısını kurmak için dokunun.', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700))),
          ]),
        ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: FilledButton.icon(style: FilledButton.styleFrom(minimumSize: const Size(64, 48), padding: const EdgeInsets.symmetric(horizontal: 10)), onPressed: () => c.sirayla(l), icon: const Icon(Icons.playlist_play_rounded), label: const FittedBox(child: Text('Sırayla çal')))),
            const SizedBox(width: 12),
            Expanded(child: OutlinedButton.icon(style: OutlinedButton.styleFrom(minimumSize: const Size(64, 48), padding: const EdgeInsets.symmetric(horizontal: 10)), onPressed: () => c.sirayla(l, karisik: true), icon: const Icon(Icons.shuffle_rounded), label: const FittedBox(child: Text('Karışık çal')))),
          ]),
          if (_ses == 'ninni' && !kIsWeb) const KendiNinniBolumu(),
          Bolum(sesKat[_ses]!),
          for (final x in l) SesSatir(x),
        const Padding(padding: EdgeInsets.only(top: 14), child: Text('Telefonu bebeğin yatağından uzağa koyun ve sesi kısık tutun.', textAlign: TextAlign.center, style: TextStyle(color: R.soluk, fontSize: 13.5))),
        ]),
      ),
    ]);
  }

  Widget _videolar(List<VideoOge> l) {
    final iz = ref.read(izlemeProvider.notifier);
    final devam = [for (final id in iz.son) for (final v in l) if (v.id == id && iz.yer(id) > 0) v];
    final son = [for (final id in iz.son) for (final v in l) if (v.id == id) v];
    final yeni = l.where((v) => v.uzaktan).take(10).toList();
    final ay = ref.read(depoProvider.notifier).dogum;
    final kucukBebek = ay == null || tamAy(ay, DateTime.now()) < 24;
    final var_ = [for (final e in cocukKat) if (l.any((v) => v.kat == e)) e];
    final kat = var_.contains(_kat) ? _kat : '';
    Widget cip() => Cipler(['Tümü · ${l.length}', for (final e in var_) '${videoKat[e]} · ${l.where((v) => v.kat == e).length}'], kat.isEmpty ? 0 : var_.indexOf(kat) + 1, (i) => setState(() => _kat = i == 0 ? '' : var_[i - 1]));
    if (kat.isNotEmpty) {
      return ListView(key: ValueKey(kat), padding: const EdgeInsets.only(bottom: 24), children: [
        cip(),
        if (kat == 'uzun') const Padding(padding: EdgeInsets.fromLTRB(18, 10, 18, 0), child: Text('2–4 yaş için günde en çok 1 saat ekran önerilir. Oynatıcıdaki ay simgesiyle kapanma süresi kurabilirsiniz.', style: TextStyle(color: R.soluk))),
        if (kat == 'masal') const Padding(padding: EdgeInsets.fromLTRB(18, 10, 18, 0), child: Text('Yazıları siz okuyun, çocuğunuz resimlere baksın.', style: TextStyle(color: R.soluk))),
        _Serit(videoKat[kat]!, l.where((v) => v.kat == kat).toList(), izgara: true),
      ]);
    }
    return ListView(key: const ValueKey('tum'), padding: const EdgeInsets.only(bottom: 24), children: [
      cip(),
      const SizedBox(height: 10),
      if (kucukBebek)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Kart(
            renk: R.turuncuAcik,
            onTap: () => rehberAc(context, ref, 'r12'),
            child: const Row(children: [Icon(Icons.info_rounded, color: R.turuncu), SizedBox(width: 12), Expanded(child: Text('Bu videolar 2 yaş ve üzeri içindir. Uzmanlar 2 yaşından önce ekran önermiyor; daha küçükler için Ninniler bölümünü kullanın.'))]),
          ),
        ),
      if (devam.isNotEmpty) _Serit('İzlemeye devam et', devam),
      if (yeni.isNotEmpty) _Serit('Yeni videolar', yeni),
      for (final e in var_) _Serit(videoKat[e]!, l.where((v) => v.kat == e).take(6).toList(), izgara: true, tumu: () => setState(() => _kat = e)),
      if (son.length > 2) _Serit('Son izlenenler', son.take(12).toList()),
    ]);
  }

  Widget _yasSuz() => Cipler(_yaslar.values.toList(), _yaslar.keys.toList().indexOf(_yas ?? 0), (i) => setState(() => _yas = _yaslar.keys.elementAt(i)));

  Widget _rehberler(Katalog k) {
    final l = k.rehber.where((r) => _yasUyar(r.min, r.max)).toList();
    return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
      _yasSuz(),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final e in const ['bakim', 'beslenme', 'gelisim', 'ebeveyn']) if (l.any((r) => r.kat == e)) ...[Bolum(videoKat[e]!), for (final r in l.where((r) => r.kat == e)) RehberSatir(r)],
          const SizedBox(height: 12),
          const Text('Rehberler resmî sağlık kurumlarının yayınlarından özetlenmiştir. Doktor tavsiyesinin yerine geçmez.', textAlign: TextAlign.center, style: TextStyle(color: R.soluk, fontSize: 13)),
        ]),
      ),
    ]);
  }

  Widget _uzman(List<VideoOge> l) {
    if (l.isEmpty) return const BosDurum('baykus', 'Henüz uzman videosu yok', 'Bakım, beslenme ve gelişim videoları yalnızca doktor ya da uzman onayıyla ve kaynağıyla birlikte yayınlanır. Bu konularda şimdilik Rehberler bölümünü okuyabilirsiniz.');
    final s = l.where((v) => _yasUyar(v.ay, v.enCok)).toList();
    return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
      _yasSuz(),
      if (s.isEmpty) const BosDurum('kedi', 'Bu yaşa uygun video yok', 'Başka bir yaş aralığı seçin.'),
      for (final k in uzmanKat) if (s.any((v) => v.kat == k)) _Serit(videoKat[k]!, s.where((v) => v.kat == k).toList(), izgara: true),
    ]);
  }

  Widget _favori(Katalog k, List<VideoOge> tum) {
    final f = ref.read(izlemeProvider.notifier).favoriler;
    final v = tum.where((x) => f.contains(x.id)).toList(), s = k.ses.where((x) => f.contains(x.id)).toList();
    if (v.isEmpty && s.isEmpty) return const BosDurum('tavsan', 'Favoriniz yok', 'Bir ninni ya da videodaki kalbe dokunun, burada görünsün.');
    return ListView(padding: const EdgeInsets.fromLTRB(18, 0, 18, 24), children: [
      if (s.isNotEmpty) ...[const Bolum('Ninniler ve sesler'), for (final x in s) SesSatir(x)],
      if (v.isNotEmpty) ...[const Bolum('Videolar'), for (final x in v) VideoSatir(x)],
    ]);
  }
}

class Kapak extends StatelessWidget {
  final VideoOge v;
  const Kapak(this.v, {super.key});
  @override
  Widget build(BuildContext context) {
    const yedek = ColoredBox(color: R.lavantaAcik, child: Center(child: Icon(Icons.play_circle_rounded, color: R.lavanta, size: 40)));
    if (!v.uzaktan) return Image.asset('assets/kapak/${v.id}.jpg', fit: BoxFit.cover, errorBuilder: (_, _, _) => Image.network('$_kapakAdresi/${v.id}.jpg', fit: BoxFit.cover, errorBuilder: (_, _, _) => yedek));
    return v.kapak.isEmpty ? yedek : Image.network(v.kapak, fit: BoxFit.cover, errorBuilder: (_, _, _) => yedek);
  }
}

const _kapakAdresi = 'https://raw.githubusercontent.com/hknkaradogan-cpu/bebegim-ve-biz/main/icerik/kapak';

class VideoKart extends ConsumerWidget {
  final VideoOge v;
  const VideoKart(this.v, {super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(izlemeProvider);
    final iz = ref.read(izlemeProvider.notifier);
    final yer = iz.yer(v.id);
    return Kart(
      ic: EdgeInsets.zero,
      kose: 20,
      onTap: () => sayfa(context, Oynatici(v)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AspectRatio(
          aspectRatio: 16 / 9,
          child: Stack(fit: StackFit.expand, children: [
            Kapak(v),
            Positioned(right: 7, bottom: 7, child: Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2), decoration: BoxDecoration(color: const Color(0xCC2B2233), borderRadius: BorderRadius.circular(8)), child: Text(v.dongu ? 'Kesintisiz' : dakika(v.sure), style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)))),
            if (yer > 0 && v.sure > 0) Align(alignment: Alignment.bottomCenter, child: LinearProgressIndicator(value: yer / v.sure, minHeight: 4, backgroundColor: Colors.white54)),
          ]),
        ),
        Padding(padding: const EdgeInsets.fromLTRB(11, 8, 11, 9), child: Text(v.ad, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700))),
      ]),
    );
  }
}

class _Serit extends StatelessWidget {
  final String ad;
  final List<VideoOge> l;
  final bool izgara;
  final VoidCallback? tumu;
  const _Serit(this.ad, this.l, {this.izgara = false, this.tumu});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(padding: const EdgeInsets.symmetric(horizontal: 18), child: Bolum(ad, eylem: tumu == null ? null : 'Tümü', onTap: tumu)),
        if (izgara)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: LayoutBuilder(builder: (c, k) => GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), padding: EdgeInsets.zero, itemCount: l.length, gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, mainAxisExtent: (k.maxWidth - 12) / 2 * 9 / 16 + 18 + MediaQuery.textScalerOf(c).scale(24)), itemBuilder: (_, i) => VideoKart(l[i]))),
          )
        else
          SizedBox(height: 134 + MediaQuery.textScalerOf(context).scale(24), child: ListView.separated(clipBehavior: Clip.none, scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 18), itemCount: l.length, separatorBuilder: (_, _) => const SizedBox(width: 12), itemBuilder: (_, i) => SizedBox(width: 190, child: VideoKart(l[i])))),
      ]);
}

class VideoSatir extends StatelessWidget {
  final VideoOge v;
  const VideoSatir(this.v, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Kart(
          ic: const EdgeInsets.all(8),
          kose: 20,
          onTap: () => sayfa(context, Oynatici(v)),
          child: Row(children: [
            ClipRRect(borderRadius: BorderRadius.circular(14), child: SizedBox(width: 118, height: 66, child: Kapak(v))),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(v.ad, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)), Text('${videoKat[v.kat] ?? ''} · ${dakika(v.sure)}', style: Theme.of(context).textTheme.bodySmall)])),
          ]),
        ),
      );
}

class SesSatir extends ConsumerWidget {
  final SesOge o;
  final VoidCallback? sil;
  const SesSatir(this.o, {super.key, this.sil});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sesProvider);
    ref.watch(izlemeProvider);
    final iz = ref.read(izlemeProvider.notifier);
    final bu = s.oge?.id == o.id;
    final (z, r, i) = switch (o.kat) { 'ninni' => (R.lavantaAcik, R.lavanta, Icons.nightlight_round), 'melodi' => (R.pembeAcik, R.pembe, Icons.music_note_rounded), 'doga' => (R.mintAcik, R.mint, Icons.forest_rounded), 'kendi' => (R.pembeAcik, R.pembe, Icons.mic_rounded), _ => (R.maviAcik, R.mavi, Icons.graphic_eq_rounded) };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Kart(
        renk: bu ? z : Colors.white,
        kose: 20,
        ic: const EdgeInsets.fromLTRB(12, 9, 4, 9),
        onTap: () => ref.read(sesProvider.notifier).cal(o),
        child: Row(children: [
          IkonKutu(bu && s.caliyor ? Icons.pause_rounded : i, bu ? Colors.white : z, r, boy: 46),
          const SizedBox(width: 13),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(o.ad, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
              Text(bu && s.hata != null ? s.hata! : (bu && s.indirme != null ? 'İndiriliyor %${(s.indirme! * 100).round()}' : o.acik), maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
            ]),
          ),
          if (o.soz.isNotEmpty) IconButton(tooltip: 'Sözlerini aç', onPressed: () => sozGoster(context, o), icon: const Icon(Icons.lyrics_outlined, color: R.lavanta)),
          if (!o.gomulu && o.yol.isEmpty && !ref.read(medyaProvider).indi(o.id, 'm4a')) const Icon(Icons.cloud_download_outlined, size: 20, color: R.soluk),
          if (sil != null)
            IconButton(tooltip: 'Kaydı sil', onPressed: sil, icon: const Icon(Icons.delete_outline_rounded, color: R.soluk))
          else
            IconButton(tooltip: iz.favori(o.id) ? 'Favorilerden çıkar' : 'Favorilere ekle', onPressed: () => iz.favoriDegis(o.id), icon: Icon(iz.favori(o.id) ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: iz.favori(o.id) ? R.pembe : R.soluk)),
        ]),
      ),
    );
  }
}

/// Birlikte söylemek için ninninin sözleri.
void sozGoster(BuildContext c, SesOge o) => altPanel<void>(
      c,
      (x) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(o.ad, textAlign: TextAlign.center, style: Theme.of(x).textTheme.titleLarge),
        const SizedBox(height: 14),
        Text(o.soz, textAlign: TextAlign.center, style: const TextStyle(fontSize: 21, height: 1.65, fontWeight: FontWeight.w700)),
        const SizedBox(height: 14),
        const Text('Sözler Bebeğim ve Biz için yazıldı. Ezgiyi açıp siz söyleyin.', textAlign: TextAlign.center, style: TextStyle(color: R.soluk, fontSize: 13)),
      ]),
    );

class RehberSatir extends StatelessWidget {
  final Rehber r;
  const RehberSatir(this.r, {super.key});
  @override
  Widget build(BuildContext context) {
    final (z, c, i) = switch (r.kat) { 'bakim' => (R.maviAcik, R.mavi, Icons.spa_rounded), 'beslenme' => (R.turuncuAcik, R.turuncu, Icons.restaurant_rounded), 'gelisim' => (R.mintAcik, R.mint, Icons.toys_rounded), _ => (R.lavantaAcik, R.lavanta, Icons.family_restroom_rounded) };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Kart(
        kose: 20,
        ic: const EdgeInsets.all(12),
        onTap: () => sayfa(context, RehberEkrani(r)),
        child: Row(children: [
          IkonKutu(i, z, c),
          const SizedBox(width: 13),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(r.ad, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)), Text(r.ozet, style: Theme.of(context).textTheme.bodySmall)])),
          const Icon(Icons.chevron_right_rounded, color: R.soluk),
        ]),
      ),
    );
  }
}

void rehberAc(BuildContext c, WidgetRef ref, String id) {
  final k = ref.read(katalogProvider).value;
  if (k == null) return;
  for (final r in k.rehber) {
    if (r.id == id) sayfa(c, RehberEkrani(r));
  }
}

class RehberEkrani extends StatelessWidget {
  final Rehber r;
  const RehberEkrani(this.r, {super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(videoKat[r.kat] ?? 'Rehber')),
        body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 40), children: [
          Text(r.ad, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 6),
          Text(r.ozet, style: const TextStyle(fontSize: 17, color: R.soluk)),
          const SizedBox(height: 18),
          for (final m in r.maddeler) Padding(padding: const EdgeInsets.only(bottom: 14), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Padding(padding: EdgeInsets.only(top: 2), child: Icon(Icons.favorite_rounded, size: 18, color: R.pembe)), const SizedBox(width: 12), Expanded(child: Text(m, style: Theme.of(context).textTheme.bodyLarge))])),
          if (r.doktor.isNotEmpty)
            Kart(renk: R.turuncuAcik, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Row(children: [Icon(Icons.medical_services_rounded, color: R.turuncu), SizedBox(width: 10), Text('Ne zaman yardım almalı?', style: TextStyle(fontWeight: FontWeight.w700))]), const SizedBox(height: 8), Text(r.doktor, style: Theme.of(context).textTheme.bodyLarge)])),
          const Bolum('Kaynaklar'),
          for (final (a, u) in r.kaynak) Padding(padding: const EdgeInsets.only(bottom: 8), child: Kart(kose: 18, ic: const EdgeInsets.symmetric(horizontal: 14, vertical: 12), onTap: () => launchUrl(Uri.parse(u), mode: LaunchMode.externalApplication), child: Row(children: [Expanded(child: Text(a, style: const TextStyle(fontWeight: FontWeight.w700))), const Icon(Icons.open_in_new_rounded, size: 20, color: R.mavi)]))),
          const SizedBox(height: 10),
          Text('Kaynaklar ${r.kontrol} tarihinde kontrol edildi. Bu özet bir uzman tarafından ayrıca incelenmedi ve doktor tavsiyesinin yerine geçmez.', style: Theme.of(context).textTheme.bodySmall),
        ]),
      );
}
