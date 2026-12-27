import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../servis/bulut.dart';
import '../servis/foto.dart';
import '../tema.dart';
import '../veri/depo.dart';
import '../veri/kayit.dart';
import '../veri/yardim.dart';
import 'anilar.dart' show TamFoto;
import 'foto_sec.dart';
import 'hesap.dart';
import 'listeler.dart';
import 'ortak.dart';

class AileEkrani extends ConsumerWidget {
  const AileEkrani({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(depoProvider);
    final b = ref.watch(bulutProvider);
    final d = ref.read(depoProvider.notifier);
    final tt = Theme.of(context).textTheme;
    final okunan = d.ayar.getInt('okunan') ?? 0;
    final yeni = d.liste('mesaj').where((m) => m.yapan != d.benId && m.t.millisecondsSinceEpoch > okunan).length;
    int acik(String t) => d.liste(t).where((x) => !x.evet('bitti')).length;
    Widget kisi(Kayit? u, bool ben) => Expanded(
          child: Column(children: [
            if (u == null)
              InkWell(customBorder: const CircleBorder(), onTap: () => sayfa(context, const HesapEkrani()), child: Container(width: 98, height: 98, decoration: const BoxDecoration(shape: BoxShape.circle, color: R.lavantaAcik), child: const Icon(Icons.person_add_alt_1_rounded, size: 40, color: R.lavanta)))
            else
              InkWell(customBorder: const CircleBorder(), onTap: ben ? () => profilResmiDegistir(context, ref, u) : null, child: ProfilResmi(u, boy: 94, varsayilan: rolAvatar(u), cerceve: true)),
            const SizedBox(height: 10),
            Text(u == null ? 'Eşinizi ekleyin' : d.kimAdi(u.id), maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.titleMedium),
            if (u != null && u.metin('ad').isNotEmpty) Text(u.metin('rol') == 'baba' ? 'Baba' : 'Anne', style: tt.bodySmall),
          ]),
        );
    Widget satir(IconData i, Color z, Color r, String ad, String alt, Widget w, {int rozet = 0}) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Kart(
            onTap: () => sayfa(context, w),
            child: Row(children: [
              IkonKutu(i, z, r, boy: 54),
              const SizedBox(width: 16),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(ad, style: tt.titleMedium), Text(alt, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: R.soluk))])),
              if (rozet > 0) Badge(label: Text('$rozet'), backgroundColor: R.pembe, largeSize: 24, padding: const EdgeInsets.symmetric(horizontal: 8)),
              const Icon(Icons.chevron_right_rounded, color: R.soluk),
            ]),
          ),
        );
    final sonM = d.liste('mesaj').firstOrNull;
    return Scaffold(
      appBar: AppBar(title: const Text('Aile Merkezi'), actions: [IconButton(tooltip: 'Aile hesabı', onPressed: () => sayfa(context, const HesapEkrani()), icon: const Icon(Icons.manage_accounts_outlined, size: 27))]),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 28), children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [kisi(d.ben, true), const Padding(padding: EdgeInsets.only(top: 34), child: Icon(Icons.favorite_rounded, color: Color(0xFFFF9DB8), size: 36)), kisi(d.es, false)]),
        const SizedBox(height: 16),
        // Bağlantı kurulurken, zaten bağlı olan aileye bu öneri gösterilmez.
        if (b.aileId.isEmpty && (d.ayar.getString('aileId') ?? '').isEmpty)
          Padding(padding: const EdgeInsets.only(bottom: 14), child: Kart(renk: R.maviAcik, onTap: () => sayfa(context, const HesapEkrani()), child: const Row(children: [Icon(Icons.link_rounded, color: R.mavi), SizedBox(width: 12), Expanded(child: Text('Eşinizle ortak kullanmak için hesap açıp davet kodu gönderin.', style: TextStyle(fontWeight: FontWeight.w700)))])))
        else
          Padding(padding: const EdgeInsets.only(bottom: 14), child: Text(b.hata ?? (b.uye > 1 ? 'Ortak hesap açık · yalnızca ikiniz görebilirsiniz' : b.uye == 0 ? 'Bağlanıyor…' : 'Eşinizin katılması bekleniyor'), textAlign: TextAlign.center, style: TextStyle(color: b.hata == null ? R.mint : R.turuncu, fontWeight: FontWeight.w700, fontSize: 13.5))),
        satir(Icons.chat_bubble_rounded, R.lavantaAcik, R.lavanta, 'Mesajlaşma', sonM == null ? 'İlk mesajı gönderin' : (sonM.metin('metin').isEmpty ? 'Fotoğraf' : sonM.metin('metin')), const MesajEkrani(), rozet: yeni),
        satir(Icons.task_alt_rounded, R.mintAcik, R.mint, 'Görevler', acik('gorev') == 0 ? 'Açık görev yok' : '${acik('gorev')} açık görev', const ListeEkrani('gorev')),
        satir(Icons.shopping_cart_rounded, R.turuncuAcik, R.turuncu, 'Alışveriş listesi', acik('alisveris') == 0 ? 'Liste boş' : '${acik('alisveris')} ürün', const ListeEkrani('alisveris')),
        satir(Icons.sticky_note_2_rounded, R.maviAcik, R.mavi, 'Aile notları', d.liste('not').isEmpty ? 'Not ekleyin' : '${d.liste('not').length} not', const NotEkrani('not', 'Aile notları')),
      ]),
    );
  }
}

class MesajEkrani extends ConsumerStatefulWidget {
  const MesajEkrani({super.key});
  @override
  ConsumerState<MesajEkrani> createState() => _MesajEkraniState();
}

class _MesajEkraniState extends ConsumerState<MesajEkrani> {
  final _c = TextEditingController();
  late final Bulut _b = ref.read(bulutProvider.notifier);
  bool _gonderiyor = false;

  @override
  void initState() {
    super.initState();
    _b.acikEkran = 'mesaj';
    WidgetsBinding.instance.addPostFrameCallback((_) => _oku());
  }

  void _oku() => ref.read(ayarProvider).setInt('okunan', DateTime.now().millisecondsSinceEpoch);

  @override
  void dispose() {
    _b.acikEkran = '';
    _c.dispose();
    super.dispose();
  }

  Future<void> _gonder({String? foto}) async {
    final m = _c.text.trim();
    if (m.isEmpty && foto == null) return;
    _c.clear();
    await ref.read(depoProvider.notifier).kaydet('mesaj', {if (m.isNotEmpty) 'metin': m, 'foto': foto, 't': DateTime.now().millisecondsSinceEpoch});
  }

  Future<void> _foto() async {
    final k = await kaynakSor(context);
    if (k == null || !mounted) return;
    final b = await resimAl(context, k);
    if (b == null || !mounted) return;
    setState(() => _gonderiyor = true);
    final id = await ref.read(fotoProvider).ekle(b);
    if (id != null) await _gonder(foto: id);
    if (mounted) setState(() => _gonderiyor = false);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(depoProvider);
    _oku();
    final d = ref.read(depoProvider.notifier);
    final bulut = ref.watch(bulutProvider);
    final l = d.liste('mesaj');
    return Scaffold(
      appBar: AppBar(title: Text(d.es == null ? 'Mesajlar' : d.kimAdi(d.es!.id))),
      body: Column(children: [
        if (bulut.uye < 2) Container(width: double.infinity, color: R.maviAcik, padding: const EdgeInsets.all(12), child: const Text('Eşiniz aileye katıldığında mesajlarınızı görür.', textAlign: TextAlign.center)),
        Expanded(
          child: l.isEmpty
              ? const BosDurum('panda', 'Henüz mesaj yok', 'Bugün bebeğinizle ilgili güzel bir şey yazın.')
              : ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  itemCount: l.length,
                  itemBuilder: (_, i) {
                    final m = l[i];
                    final ben = m.yapan == d.benId;
                    final gun = i == l.length - 1 || gunFarki(l[i + 1].t, m.t) != 0;
                    final f = m.metin('foto');
                    return Column(children: [
                      if (gun) Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text(gunAdi(m.t), style: Theme.of(context).textTheme.bodySmall)),
                      Align(
                        alignment: ben ? Alignment.centerRight : Alignment.centerLeft,
                        child: GestureDetector(
                          onLongPress: ben
                              ? () async {
                                  if (await onay(context, 'Mesaj silinsin mi?', 'Mesaj iki telefondan da silinir.')) {
                                    if (f.isNotEmpty) await ref.read(fotoProvider).sil(f);
                                    await d.sil(m);
                                  }
                                }
                              : null,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 7),
                            padding: EdgeInsets.all(f.isEmpty ? 0 : 5),
                            constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .76),
                            decoration: BoxDecoration(color: ben ? const Color(0xFFFFD6E1) : Colors.white, borderRadius: BorderRadius.only(topLeft: const Radius.circular(20), topRight: const Radius.circular(20), bottomLeft: Radius.circular(ben ? 20 : 5), bottomRight: Radius.circular(ben ? 5 : 20))),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                              if (f.isNotEmpty) GestureDetector(onTap: () => sayfa(context, TamFoto(f)), child: ClipRRect(borderRadius: BorderRadius.circular(16), child: SizedBox(width: 220, height: 220, child: FotoGorsel(f, onbellek: 660)))),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(14, 9, 12, 7),
                                child: Wrap(alignment: WrapAlignment.end, crossAxisAlignment: WrapCrossAlignment.end, spacing: 9, children: [
                                  if (m.metin('metin').isNotEmpty) Text(m.metin('metin'), style: const TextStyle(fontSize: 16, height: 1.35)),
                                  Row(mainAxisSize: MainAxisSize.min, children: [Text(saat(m.t), style: const TextStyle(fontSize: 11.5, color: R.soluk))]),
                                ]),
                              ),
                            ]),
                          ),
                        ),
                      ),
                    ]);
                  },
                ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 12, 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              IconButton(tooltip: 'Fotoğraf gönder', onPressed: _gonderiyor ? null : _foto, icon: _gonderiyor ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.4)) : const Icon(Icons.add_photo_alternate_rounded, color: R.lavanta, size: 29)),
              Expanded(child: TextField(controller: _c, minLines: 1, maxLines: 5, maxLength: 2000, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(hintText: 'Mesaj yazın', counterText: '', contentPadding: EdgeInsets.symmetric(horizontal: 18, vertical: 13)))),
              const SizedBox(width: 8),
              IconButton.filled(tooltip: 'Gönder', style: IconButton.styleFrom(minimumSize: const Size(50, 50)), onPressed: _gonder, icon: const Icon(Icons.send_rounded)),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// Aile notları, sağlık notları ve anne–baba notları aynı ekranı kullanır.
class NotEkrani extends ConsumerWidget {
  final String tur, baslik;
  const NotEkrani(this.tur, this.baslik, {super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(depoProvider);
    final d = ref.read(depoProvider.notifier);
    final l = d.liste(tur);
    return Scaffold(
      appBar: AppBar(title: Text(baslik)),
      floatingActionButton: FloatingActionButton.extended(backgroundColor: R.pembe, foregroundColor: Colors.white, onPressed: () => sayfa(context, _NotYaz(tur, null)), icon: const Icon(Icons.edit_rounded), label: const Text('Not yaz')),
      body: l.isEmpty
          ? BosDurum('baykus', 'Henüz not yok', tur == 'saglik_not' ? 'Doktora sormak istediklerinizi ve muayene notlarını buraya yazın.' : 'Aklınızda kalsın istediklerinizi yazın.')
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 100),
              itemCount: l.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, i) {
                final n = l[i];
                return Kart(
                  onTap: () => sayfa(context, _NotYaz(tur, n)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    if (n.metin('ad').isNotEmpty) Text(n.metin('ad'), style: Theme.of(context).textTheme.titleMedium),
                    Text(n.metin('metin'), maxLines: 5, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 8),
                    Text([d.kimAdi(n.yapan), tarih(n.t)].where((x) => x.isNotEmpty).join(' · '), style: Theme.of(context).textTheme.bodySmall),
                  ]),
                );
              },
            ),
    );
  }
}

class _NotYaz extends ConsumerStatefulWidget {
  final String tur;
  final Kayit? k;
  const _NotYaz(this.tur, this.k);
  @override
  ConsumerState<_NotYaz> createState() => _NotYazState();
}

class _NotYazState extends ConsumerState<_NotYaz> {
  late final _a = TextEditingController(text: widget.k?.metin('ad'));
  late final _m = TextEditingController(text: widget.k?.metin('metin'));
  @override
  void dispose() {
    _a.dispose();
    _m.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.read(depoProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: Text(widget.k == null ? 'Yeni not' : 'Not'), actions: [
        if (widget.k != null)
          IconButton(
            tooltip: 'Sil',
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () async {
              if (!await onay(context, 'Not silinsin mi?', 'Not iki telefondan da silinir.')) return;
              await d.sil(widget.k!);
              if (context.mounted) Navigator.pop(context);
            },
          ),
      ]),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextField(controller: _a, maxLength: 80, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(hintText: 'Başlık (isteğe bağlı)', counterText: '')),
            const SizedBox(height: 12),
            Expanded(child: TextField(controller: _m, expands: true, maxLines: null, textAlignVertical: TextAlignVertical.top, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(hintText: 'Notunuz'))),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () async {
                if (_m.text.trim().isEmpty && _a.text.trim().isEmpty) return bilgi(context, 'Önce bir şey yazın.');
                await d.kaydet(widget.tur, {'t': widget.k?.sayi('t') ?? DateTime.now().millisecondsSinceEpoch, 'ad': _a.text.trim(), 'metin': _m.text.trim()}, id: widget.k?.id);
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Kaydet'),
            ),
          ]),
        ),
      ),
    );
  }
}
