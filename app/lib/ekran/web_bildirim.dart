import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../servis/bulut.dart';
import '../servis/io.dart';
import '../servis/itme.dart';
import '../tema.dart';
import '../veri/depo.dart';
import 'ortak.dart';

/// Ana ekrandan açılan web uygulamasında bildirim izni ister.
/// [ayrinti] açıksa izin verilmiş ya da kapatılmış durumlar da anlatılır.
class WebBildirimKarti extends ConsumerStatefulWidget {
  final bool ayrinti;
  const WebBildirimKarti({super.key, this.ayrinti = false});
  @override
  ConsumerState<WebBildirimKarti> createState() => _WebBildirimKartiState();
}

class _WebBildirimKartiState extends ConsumerState<WebBildirimKarti> {
  bool _mesgul = false;

  /// İzin penceresi yalnızca dokunma anında açılabildiği için önce beklenen hiçbir iş yapılmaz.
  void _ac() {
    final f = ref.read(itmeProvider).webAc();
    setState(() => _mesgul = true);
    f.then((ok) {
      if (!mounted) return;
      setState(() => _mesgul = false);
      bilgi(context, ok ? 'Bildirimler açıldı.' : 'Bildirimler açılamadı. iPhone Ayarlar → Bildirimler bölümünü kontrol edin.');
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(depoProvider);
    final aile = ref.watch(bulutProvider.select((b) => b.aileId.isNotEmpty));
    final i = ref.read(itmeProvider);
    final durum = webBildirimDurumu();
    final acik = durum == 'acik' && i.webAbone;
    if (!widget.ayrinti && (!aile || acik || (durum != 'sor' && durum != 'acik') || !i.webHazir)) return const SizedBox.shrink();
    const not = 'Eşinizin mesajları ve görevleri hemen gelir. Randevu, aşı ve hatırlatmaları eşinizin Android telefonu gönderir; onun telefonu açık ve internete bağlı olmalıdır.';
    final (baslik, metin) = !aile
        ? ('Bildirimler', 'Bildirim almak için önce aile hesabınıza girin.')
        : acik
            ? ('Bildirimler açık', not)
            : switch (durum) {
                'yok' => ('Bildirimler', 'Bildirim almak için uygulamayı Safari’de Paylaş → Ana Ekrana Ekle ile ekleyip oradan açın.'),
                'kapali' => ('Bildirimler kapalı', 'iPhone’da Ayarlar → Bildirimler → Bebeğim ve Biz bölümünden izin verin.'),
                _ => ('Bildirimleri açın', not),
              };
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 14),
      child: Kart(
        renk: R.turuncuAcik,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [Icon(acik ? Icons.notifications_active_rounded : Icons.notifications_none_rounded, color: R.turuncu, size: 30), const SizedBox(width: 12), Expanded(child: Text(baslik, style: Theme.of(context).textTheme.titleMedium))]),
          const SizedBox(height: 6),
          Text(metin),
          if (aile && !acik && (durum == 'sor' || durum == 'acik') && i.webHazir) ...[
            const SizedBox(height: 12),
            FilledButton(onPressed: _mesgul ? null : _ac, child: Text(_mesgul ? 'Açılıyor…' : 'Bildirimleri aç')),
          ],
        ]),
      ),
    );
  }
}
