import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../servis/bulut.dart';
import '../servis/icerik.dart';
import '../tema.dart';
import 'ortak.dart';
import 'videolar.dart';

/// Yalnızca yöneticiye görünen içerik yönetimi (Firestore `content`).
class YonetimEkrani extends ConsumerWidget {
  const YonetimEkrani({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ref.watch(uzakVideoProvider).value ?? [];
    return Scaffold(
      appBar: AppBar(title: const Text('İçerik yönetimi')),
      floatingActionButton: FloatingActionButton.extended(onPressed: () => sayfa(context, const _Form(null)), backgroundColor: R.pembe, foregroundColor: Colors.white, icon: const Icon(Icons.add_rounded), label: const Text('Video ekle')),
      body: l.isEmpty
          ? const BosDurum('ayi', 'Eklenmiş video yok', 'Eklediğiniz videolar bütün kullanıcılarda hemen görünür. Yalnızca hakkı size ait ya da izinli videoları ekleyin.')
          : ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 100), children: [
              for (final v in l) Padding(padding: const EdgeInsets.only(bottom: 10), child: Kart(kose: 20, ic: const EdgeInsets.symmetric(vertical: 4), child: ListTile(title: Text(v.ad, style: const TextStyle(fontWeight: FontWeight.w700)), subtitle: Text('${videoKat[v.kat] ?? v.kat} · ${dakika(v.sure)}'), onTap: () => sayfa(context, _Form(v)), trailing: IconButton(tooltip: 'Sil', icon: const Icon(Icons.delete_outline_rounded), onPressed: () async {
                if (await onay(context, 'Video silinsin mi?', '“${v.ad}” bütün kullanıcılardan kaldırılır.')) await ref.read(bulutProvider.notifier).icerikSil(v.id);
              })))),
            ]),
    );
  }
}

class _Form extends ConsumerStatefulWidget {
  final VideoOge? v;
  const _Form(this.v);
  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> {
  final _a = GlobalKey<FormState>();
  late String kat = widget.v?.kat ?? 'bakim';
  late final Map<String, TextEditingController> c = {
    'ad': TextEditingController(text: widget.v?.ad),
    'acik': TextEditingController(text: widget.v?.acik),
    'url': TextEditingController(text: widget.v?.url),
    'kapak': TextEditingController(text: widget.v?.kapak),
    'dk': TextEditingController(text: widget.v == null ? '' : dakika(widget.v!.sure)),
    'ay': TextEditingController(text: '${widget.v?.ay ?? 0}'),
    'enCok': TextEditingController(text: '${widget.v?.enCok ?? 12}'),
    'kaynak': TextEditingController(text: widget.v?.kaynak),
    'uzman': TextEditingController(text: widget.v?.uzman),
    'yayin': TextEditingController(text: widget.v?.yayin),
  };
  bool _m = false;

  @override
  void dispose() {
    for (final x in c.values) {
      x.dispose();
    }
    super.dispose();
  }

  Future<void> _kaydet() async {
    if (!_a.currentState!.validate()) return;
    setState(() => _m = true);
    final s = c['dk']!.text.split(':');
    try {
      await ref.read(bulutProvider.notifier).icerikKaydet({
        for (final k in ['ad', 'acik', 'url', 'kapak', 'kaynak', 'uzman', 'yayin']) k: c[k]!.text.trim(),
        'kat': kat,
        'ay': int.parse(c['ay']!.text),
        'enCok': int.parse(c['enCok']!.text),
        'sure': int.parse(s[0]) * 60 + (s.length > 1 ? int.parse(s[1]) : 0),
      }, id: widget.v?.id);
      if (mounted) {
        Navigator.pop(context);
        bilgi(context, 'Video kaydedildi.');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _m = false);
        bilgi(context, hataMetni(e));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final uzman = uzmanKat.contains(kat);
    Widget alan(String k, String ad, {String? ipucu, bool zorunlu = true, int satir = 1, String? Function(String)? kontrol, TextInputType? tip}) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextFormField(controller: c[k], maxLines: satir, keyboardType: tip, decoration: InputDecoration(labelText: ad, hintText: ipucu), validator: (s) {
            final x = (s ?? '').trim();
            if (x.isEmpty) return zorunlu ? 'Bu alan gerekli' : null;
            return kontrol?.call(x);
          }),
        );
    String? adres(String s) => Uri.tryParse(s)?.scheme == 'https' ? null : 'https:// ile başlamalı';
    String? sayi(String s) => int.tryParse(s) == null ? 'Sayı yazın' : null;
    return Scaffold(
      appBar: AppBar(title: Text(widget.v == null ? 'Video ekle' : 'Videoyu düzenle')),
      body: Form(
        key: _a,
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 40), children: [
          Secim(videoKat, kat, (x) => setState(() => kat = x)),
          const SizedBox(height: 16),
          alan('ad', 'Başlık'),
          alan('acik', 'Açıklama', satir: 3),
          alan('url', 'Video dosyasının adresi', ipucu: 'https://…/video.mp4', kontrol: (s) => adres(s) ?? (Uri.parse(s).path.toLowerCase().endsWith('.mp4') || s.contains('firebasestorage') ? null : 'Doğrudan .mp4 dosyası olmalı'), tip: TextInputType.url),
          alan('kapak', 'Kapak görselinin adresi', zorunlu: false, kontrol: adres, tip: TextInputType.url),
          alan('dk', 'Süre (dakika:saniye)', ipucu: '3:45', kontrol: (s) => RegExp(r'^\d+(:\d{1,2})?$').hasMatch(s) ? null : 'Örnek: 3:45'),
          Row(children: [Expanded(child: alan('ay', 'En küçük ay', kontrol: sayi, tip: TextInputType.number)), const SizedBox(width: 12), Expanded(child: alan('enCok', 'En büyük ay', kontrol: sayi, tip: TextInputType.number))]),
          alan('kaynak', 'İçerik sağlayıcı / kaynak'),
          alan('uzman', 'Doktor ya da uzman adı', zorunlu: uzman),
          alan('yayin', 'Yayın tarihi', ipucu: '26.12.2026', zorunlu: uzman),
          const SizedBox(height: 8),
          FilledButton(onPressed: _m ? null : _kaydet, child: const Text('Kaydet')),
        ]),
      ),
    );
  }
}
