import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

import '../servis/foto.dart';
import '../servis/io.dart';
import '../tema.dart';
import '../veri/depo.dart';
import '../veri/kayit.dart';
import '../veri/sabitler.dart';
import '../veri/yardim.dart';
import 'film.dart';
import 'foto_sec.dart';
import 'ortak.dart';

/// Fotoğraf seçip ayrıntı formunu açar.
Future<void> aniEkle(BuildContext c, WidgetRef ref, {String tur = 'genel'}) async {
  final k = await kaynakSor(c);
  if (k == null || !c.mounted) return;
  final b = await resimAl(c, k);
  if (b == null || !c.mounted) return;
  await sayfa(c, AniFormu(resim: b, tur: tur));
}

Future<void> videoAniEkle(BuildContext c, WidgetRef ref) async {
  try {
    final x = await ImagePicker().pickVideo(source: ImageSource.gallery);
    if (x == null || !c.mounted) return;
    final id = await ref.read(fotoProvider).videoEkle(x.path);
    if (c.mounted) await sayfa(c, AniFormu(video: id));
  } catch (_) {
    if (c.mounted) bilgi(c, 'Video eklenemedi. Telefon ayarlarından fotoğraf iznini kontrol edin.');
  }
}

class AniFormu extends ConsumerStatefulWidget {
  final Uint8List? resim;
  final String? video;
  final Kayit? k;
  final String tur;
  const AniFormu({super.key, this.resim, this.video, this.k, this.tur = 'genel'});
  @override
  ConsumerState<AniFormu> createState() => _AniFormuState();
}

class _AniFormuState extends ConsumerState<AniFormu> {
  late String tur = widget.k?.metin('ilk') ?? widget.tur;
  late DateTime t = widget.k?.t ?? DateTime.now();
  late final _a = TextEditingController(text: widget.k?.metin('ad')), _n = TextEditingController(text: widget.k?.metin('metin'));
  bool _m = false;

  @override
  void dispose() {
    _a.dispose();
    _n.dispose();
    super.dispose();
  }

  Future<void> _kaydet() async {
    setState(() => _m = true);
    var foto = widget.k?.metin('foto') ?? '';
    if (widget.resim != null) {
      final id = await ref.read(fotoProvider).ekle(widget.resim!);
      if (id == null) {
        if (mounted) {
          setState(() => _m = false);
          bilgi(context, 'Bu fotoğraf açılamadı.');
        }
        return;
      }
      foto = id;
    }
    await ref.read(depoProvider.notifier).kaydet('ani', {
      'ilk': tur,
      't': t.millisecondsSinceEpoch,
      'ad': _a.text.trim(),
      'metin': _n.text.trim(),
      if (foto.isNotEmpty) 'foto': foto,
      if ((widget.video ?? widget.k?.metin('video') ?? '').isNotEmpty) 'video': widget.video ?? widget.k!.metin('video'),
    }, id: widget.k?.id);
    if (mounted) {
      Navigator.pop(context);
      if (widget.k == null) bilgi(context, 'Anı kaydedildi.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.k == null ? 'Yeni anı' : 'Anıyı düzenle')),
        body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 32), children: [
          if (widget.resim != null) ClipRRect(borderRadius: BorderRadius.circular(26), child: Image.memory(widget.resim!, height: 280, fit: BoxFit.cover)),
          if (widget.video != null) ...[
            ClipRRect(borderRadius: BorderRadius.circular(26), child: SizedBox(height: 240, child: VideoAni(widget.video!))),
            const SizedBox(height: 10),
            const Text('Videolar şimdilik yalnızca bu telefonda saklanır; eşinizin telefonuna gönderilmez.', textAlign: TextAlign.center, style: TextStyle(color: R.turuncu, fontWeight: FontWeight.w700)),
          ],
          const SizedBox(height: 16),
          Secim(ilkler, tur, (x) => setState(() => tur = x)),
          const SizedBox(height: 14),
          ZamanSatiri('Tarih', t, (x) => setState(() => t = x), saatli: false),
          const SizedBox(height: 12),
          TextField(controller: _a, maxLength: 80, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'Başlık (isteğe bağlı)', counterText: '')),
          const SizedBox(height: 12),
          TextField(controller: _n, minLines: 3, maxLines: 8, maxLength: 2000, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'O anı anlatın', alignLabelWithHint: true, counterText: '')),
          const SizedBox(height: 18),
          FilledButton(onPressed: _m ? null : _kaydet, child: Text(_m ? 'Kaydediliyor…' : 'Kaydet')),
        ]),
      );
}

class AnilarEkrani extends ConsumerStatefulWidget {
  const AnilarEkrani({super.key});
  @override
  ConsumerState<AnilarEkrani> createState() => _AnilarEkraniState();
}

class _AnilarEkraniState extends ConsumerState<AnilarEkrani> {
  int _s = 0;
  @override
  Widget build(BuildContext context) {
    ref.watch(depoProvider);
    final d = ref.read(depoProvider.notifier);
    final l = d.liste('ani');
    return Scaffold(
      appBar: AppBar(title: const Text('Anılar')),
      floatingActionButton: _s == 4 || (_s == 1 && kIsWeb)
          ? null
          : FloatingActionButton.extended(
              backgroundColor: R.pembe,
              foregroundColor: Colors.white,
              onPressed: () => switch (_s) { 1 => videoAniEkle(context, ref), 3 => sayfa(context, const AniFormu()), _ => aniEkle(context, ref) },
              icon: Icon(const [Icons.add_a_photo_rounded, Icons.video_call_rounded, Icons.add_a_photo_rounded, Icons.edit_rounded, Icons.add][_s]),
              label: Text(const ['Fotoğraf ekle', 'Video ekle', 'Fotoğraf ekle', 'Not yaz', ''][_s]),
            ),
      body: Column(children: [
        Cipler(const ['Fotoğraflar', 'Videolar', 'İlkler', 'Notlar', 'Birinci yaş filmi'], _s, (i) => setState(() => _s = i)),
        Expanded(child: switch (_s) { 0 => _izgara(l.where((a) => a.metin('foto').isNotEmpty).toList(), 'kedi', 'Albüm boş', 'İlk fotoğrafınızı ekleyin. Fotoğraflar telefonun galerisinde görünmez.'), 1 => _izgara(l.where((a) => a.metin('video').isNotEmpty).toList(), 'panda', 'Video yok', kIsWeb ? 'Video anılar şimdilik yalnızca Android uygulamasından eklenir ve o telefonda kalır.' : 'Galerinizden kısa bir video ekleyin.'), 2 => _ilkler(l), 3 => _notlar(l.where((a) => a.metin('metin').isNotEmpty || (a.metin('foto').isEmpty && a.metin('video').isEmpty)).toList(), d), _ => const FilmSekmesi() }),
      ]),
    );
  }

  Widget _izgara(List<Kayit> l, String r, String b, String m) {
    if (l.isEmpty) return BosDurum(r, b, m);
    final g = <String, List<Kayit>>{};
    for (final a in l) {
      (g['${const ['', 'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'][a.t.month]} ${a.t.year}'] ??= []).add(a);
    }
    return CustomScrollView(slivers: [
      for (final e in g.entries) ...[
        SliverPadding(padding: const EdgeInsets.symmetric(horizontal: 18), sliver: SliverToBoxAdapter(child: Bolum(e.key))),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 8, crossAxisSpacing: 8),
            itemCount: e.value.length,
            itemBuilder: (_, i) {
              final a = e.value[i];
              return GestureDetector(onTap: () => sayfa(context, AniDetay(a.id)), child: ClipRRect(borderRadius: BorderRadius.circular(18), child: a.metin('foto').isNotEmpty ? FotoGorsel(a.metin('foto'), onbellek: 360) : const ColoredBox(color: Color(0xFF4A4354), child: Center(child: Icon(Icons.play_circle_rounded, color: Colors.white, size: 40)))));
            },
          ),
        ),
      ],
      const SliverToBoxAdapter(child: SizedBox(height: 100)),
    ]);
  }

  Widget _ilkler(List<Kayit> l) => ListView(padding: const EdgeInsets.fromLTRB(18, 10, 18, 100), children: [
        for (final e in ilkler.entries.where((e) => e.key != 'genel'))
          Builder(builder: (_) {
            final a = l.where((x) => x.metin('ilk') == e.key).toList();
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Kart(
                onTap: () => a.isEmpty ? aniEkle(context, ref, tur: e.key) : sayfa(context, AniDetay(a.last.id)),
                child: Row(children: [
                  ClipRRect(borderRadius: BorderRadius.circular(18), child: SizedBox(width: 64, height: 64, child: a.isNotEmpty && a.last.metin('foto').isNotEmpty ? FotoGorsel(a.last.metin('foto'), onbellek: 200) : const ColoredBox(color: R.lavantaAcik, child: Icon(Icons.favorite_rounded, color: R.lavanta)))),
                  const SizedBox(width: 14),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(e.value, style: Theme.of(context).textTheme.titleMedium), Text(a.isEmpty ? 'Henüz eklenmedi' : [tarih(a.last.t), if (a.length > 1) '${a.length} anı'].join(' · '), style: const TextStyle(color: R.soluk))])),
                  Icon(a.isEmpty ? Icons.add_circle_outline_rounded : Icons.chevron_right_rounded, color: R.pembe),
                ]),
              ),
            );
          }),
      ]);

  Widget _notlar(List<Kayit> l, Depo d) => l.isEmpty
      ? const BosDurum('baykus', 'Not yok', 'Bebeğinize ilerde okuyacağı bir not yazın.')
      : ListView.separated(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 100),
          itemCount: l.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, i) => Kart(
            onTap: () => sayfa(context, AniDetay(l[i].id)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(l[i].metin('ad').isEmpty ? (ilkler[l[i].metin('ilk')] ?? 'Anı') : l[i].metin('ad'), style: Theme.of(context).textTheme.titleMedium),
              if (l[i].metin('metin').isNotEmpty) Text(l[i].metin('metin'), maxLines: 4, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 6),
              Text([d.kimAdi(l[i].yapan), tarih(l[i].t)].where((x) => x.isNotEmpty).join(' · '), style: Theme.of(context).textTheme.bodySmall),
            ]),
          ),
        );
}

class AniDetay extends ConsumerWidget {
  final String id;
  const AniDetay(this.id, {super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(depoProvider);
    final d = ref.read(depoProvider.notifier);
    final a = d.bul('ani', id);
    if (a == null) return const Scaffold(body: BosDurum('koala', 'Bu anı silinmiş', 'Anılar sayfasına dönebilirsiniz.'));
    final f = a.metin('foto'), v = a.metin('video');
    final s = ref.read(fotoProvider);
    return Scaffold(
      appBar: AppBar(title: Text(ilkler[a.metin('ilk')] ?? 'Anı'), actions: [
        if (f.isNotEmpty || v.isNotEmpty)
          IconButton(
            tooltip: 'Paylaş',
            icon: const Icon(Icons.ios_share_rounded),
            onPressed: () async {
              final File? x = f.isNotEmpty ? await s.getir(f) : s.video(v);
              if (x != null && await x.exists()) await SharePlus.instance.share(ShareParams(files: [await paylasilacak(x)]));
            },
          ),
        IconButton(tooltip: 'Düzenle', icon: const Icon(Icons.edit_outlined), onPressed: () => sayfa(context, AniFormu(k: a))),
        IconButton(
          tooltip: 'Sil',
          icon: const Icon(Icons.delete_outline_rounded),
          onPressed: () async {
            if (!await onay(context, 'Anı silinsin mi?', 'Fotoğraf ve notlar iki telefondan ve buluttan kalıcı olarak silinir.')) return;
            if (f.isNotEmpty) await s.sil(f);
            if (v.isNotEmpty && await s.video(v).exists()) await s.video(v).delete();
            await d.sil(a);
            if (context.mounted) Navigator.pop(context);
          },
        ),
      ]),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 32), children: [
        if (f.isNotEmpty) GestureDetector(onTap: () => sayfa(context, TamFoto(f)), child: ClipRRect(borderRadius: BorderRadius.circular(28), child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 200, maxHeight: 460), child: FotoGorsel(f)))),
        if (v.isNotEmpty) ClipRRect(borderRadius: BorderRadius.circular(28), child: SizedBox(height: 380, child: VideoAni(v))),
        const SizedBox(height: 18),
        if (a.metin('ad').isNotEmpty) Text(a.metin('ad'), style: Theme.of(context).textTheme.headlineSmall),
        Text([tarih(a.t), if (d.dogum != null && !a.t.isBefore(gunBasi(d.dogum!))) yasMetni(d.dogum!, a.t)].join(' · '), style: const TextStyle(color: R.pembe, fontWeight: FontWeight.w700)),
        if (a.metin('metin').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Text(a.metin('metin'), style: Theme.of(context).textTheme.bodyLarge)),
        if (d.kimAdi(a.yapan).isNotEmpty) Padding(padding: const EdgeInsets.only(top: 14), child: Text('Ekleyen: ${d.kimAdi(a.yapan)}', style: Theme.of(context).textTheme.bodySmall)),
      ]),
    );
  }
}

class VideoAni extends ConsumerStatefulWidget {
  final String id;
  const VideoAni(this.id, {super.key});
  @override
  ConsumerState<VideoAni> createState() => _VideoAniState();
}

class _VideoAniState extends ConsumerState<VideoAni> {
  VideoPlayerController? _c;
  bool _yok = false;
  @override
  void initState() {
    super.initState();
    () async {
      final f = ref.read(fotoProvider).video(widget.id);
      if (!await f.exists()) {
        if (mounted) setState(() => _yok = true);
        return;
      }
      final c = dosyaVideosu(f);
      try {
        await c.initialize();
        await c.setLooping(true);
      } catch (_) {
        await c.dispose();
        if (mounted) setState(() => _yok = true);
        return;
      }
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() => _c = c);
    }();
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    return ColoredBox(
      color: const Color(0xFF2B2233),
      child: c == null
          ? Center(child: _yok ? const Padding(padding: EdgeInsets.all(20), child: Text('Bu video eklendiği telefonda saklanıyor.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white))) : const CircularProgressIndicator(color: Colors.white))
          : GestureDetector(
              onTap: () => setState(() => c.value.isPlaying ? c.pause() : c.play()),
              child: Stack(alignment: Alignment.center, children: [AspectRatio(aspectRatio: c.value.aspectRatio, child: VideoPlayer(c)), if (!c.value.isPlaying) const Icon(Icons.play_circle_rounded, color: Colors.white, size: 70)]),
            ),
    );
  }
}

class TamFoto extends StatelessWidget {
  final String id, baslik;
  const TamFoto(this.id, {super.key, this.baslik = ''});
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white, title: Text(baslik, style: const TextStyle(color: Colors.white, fontFamily: 'Baloo', fontSize: 19))),
        body: SizedBox.expand(child: InteractiveViewer(maxScale: 6, child: FotoGorsel(id, fit: BoxFit.contain))),
      );
}
