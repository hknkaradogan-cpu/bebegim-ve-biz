import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../servis/bulut.dart';
import '../servis/guncelleme.dart';
import '../servis/icerik.dart';
import '../servis/io.dart';
import '../tema.dart';
import '../veri/depo.dart';
import '../veri/sabitler.dart';
import '../veri/yardim.dart';
import 'ana.dart';
import 'foto_sec.dart';
import 'gelisim.dart' show metinSor;
import 'guncelleme_ekrani.dart';
import 'hesap.dart';
import 'listeler.dart';
import 'ortak.dart';

class AyarlarEkrani extends ConsumerStatefulWidget {
  const AyarlarEkrani({super.key});
  @override
  ConsumerState<AyarlarEkrani> createState() => _AyarlarEkraniState();
}

class _AyarlarEkraniState extends ConsumerState<AyarlarEkrani> {
  late Future<int> _boyut = ref.read(medyaProvider).boyut();
  late final Future<PackageInfo> _surum = PackageInfo.fromPlatform();

  Widget _grup(List<Widget> l) => Kart(ic: const EdgeInsets.symmetric(vertical: 4), child: Column(children: l));
  Widget _satir(IconData i, String ad, String alt, VoidCallback? f, {Color renk = R.pembe, Widget? son}) => ListTile(leading: Icon(i, color: renk), title: Text(ad, style: const TextStyle(fontWeight: FontWeight.w700)), subtitle: alt.isEmpty ? null : Text(alt), onTap: f, trailing: son ?? (f == null ? null : const Icon(Icons.chevron_right_rounded, color: R.soluk)));

  @override
  Widget build(BuildContext context) {
    ref.watch(depoProvider);
    final d = ref.read(depoProvider.notifier);
    final b = ref.watch(bulutProvider);
    final g = ref.watch(guncellemeProvider);
    final ben = d.ben, bebek = d.bebek;
    if (ben == null || bebek == null) return const Scaffold();
    return Scaffold(
      appBar: AppBar(title: const Text('Ayarlar')),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 36), children: [
        const Bolum('Profiller'),
        _grup([
          ListTile(
            leading: ProfilResmi(ben, boy: 48, varsayilan: rolAvatar(ben)),
            title: Text(d.kimAdi(ben.id), style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(ben.metin('rol') == 'baba' ? 'Baba · resmi değiştirmek için dokunun' : 'Anne · resmi değiştirmek için dokunun'),
            onTap: () => profilResmiDegistir(context, ref, ben),
            trailing: IconButton(tooltip: 'Adı değiştir', icon: const Icon(Icons.edit_outlined), onPressed: () async {
              final m = await metinSor(context, 'Adınız', 'Adınız', ilk: ben.metin('ad'));
              if (m != null) await d.guncelle(ben, {'ad': m});
            }),
          ),
          ListTile(
            leading: ProfilResmi(bebek, boy: 48),
            title: Text(bebek.metin('ad').isEmpty ? 'Bebeğimiz' : bebek.metin('ad'), style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('Resmi değiştirmek için dokunun'),
            onTap: () => profilResmiDegistir(context, ref, bebek),
            trailing: IconButton(tooltip: 'Adı değiştir', icon: const Icon(Icons.edit_outlined), onPressed: () async {
              final m = await metinSor(context, 'Bebeğinizin adı', 'Bebeğinizin adı', ilk: bebek.metin('ad'));
              if (m != null) await d.guncelle(bebek, {'ad': m});
            }),
          ),
          if (d.dogdu)
            _satir(Icons.cake_rounded, 'Doğum tarihi', tarih(d.dogum!), () async {
              final s = await tarihSec(context, d.dogum!, enCok: DateTime.now());
              if (s != null) await d.guncelle(bebek, {'dogum': s.millisecondsSinceEpoch});
            })
          else ...[
            _satir(Icons.event_rounded, 'Tahmini doğum tarihi', bebek.zaman('tahmini') == null ? 'Seçin' : tarih(bebek.zaman('tahmini')!), () async {
              final an = DateTime.now();
              final s = await tarihSec(context, bebek.zaman('tahmini') ?? an, enAz: an.subtract(const Duration(days: 60)), enCok: an.add(const Duration(days: 300)));
              if (s != null) await d.guncelle(bebek, {'tahmini': s.millisecondsSinceEpoch});
            }),
            _satir(Icons.celebration_rounded, 'Bebeğimiz doğdu', 'Doğum tarihini onaylayın', () => dogumOnayla(context, ref)),
          ],
        ]),
        const Bolum('Aile ve yedekleme'),
        _grup([
          _satir(Icons.cloud_done_rounded, 'Aile hesabı', !b.girisli ? 'Hesap açın, eşinizi davet edin' : (b.hata ?? '${b.eposta}${b.son == null ? '' : ' · yedeklendi ${once(b.son!)}'}'), () => sayfa(context, const HesapEkrani()), renk: R.mavi),
          _satir(Icons.notifications_active_rounded, 'Hatırlatmalar', 'Beslenme, randevu, aşı ve rehber', () => sayfa(context, const HatirlatmaEkrani()), renk: R.turuncu),
        ]),
        const Bolum('Uygulama'),
        _grup([
          if (Platform.isAndroid)
            _satir(
              Icons.system_update_rounded,
              g.yeni != null ? 'Yeni sürüm: ${g.yeni!.no}' : 'Güncellemeleri denetle',
              g.hata ?? (g.bakiyor ? 'Denetleniyor…' : 'Uygulamayı silmeden, buradan güncellenir'),
              () async {
                final n = ref.read(guncellemeProvider.notifier);
                if (g.yeni == null) await n.bak(sessiz: false);
                if (!context.mounted) return;
                final s = ref.read(guncellemeProvider);
                if (s.yeni != null) {
                  await guncellemeGoster(context);
                } else if (s.hata == null) {
                  bilgi(context, 'En son sürümü kullanıyorsunuz.');
                }
              },
              renk: R.mint,
            ),
          FutureBuilder<int>(
            future: _boyut,
            builder: (_, s) => _satir(Icons.download_done_rounded, 'İndirilen video ve ninniler', s.data == null ? '' : '${(s.data! / 1048576).toStringAsFixed(0)} MB', (s.data ?? 0) == 0
                ? null
                : () async {
                    if (!await onay(context, 'İndirilenler silinsin mi?', 'İstediğinizde yeniden indirebilirsiniz. Anılarınız etkilenmez.')) return;
                    await ref.read(medyaProvider).temizle();
                    if (mounted) setState(() => _boyut = ref.read(medyaProvider).boyut());
                  }, renk: R.lavanta),
          ),
          _satir(Icons.privacy_tip_rounded, 'Gizlilik', 'Verileriniz nerede durur, kim görür', () => sayfa(context, const GizlilikEkrani()), renk: R.mavi),
          _satir(Icons.code_rounded, 'Açık kaynak lisansları', '', () => showLicensePage(context: context, applicationName: 'Bebeğim ve Biz'), renk: R.soluk),
        ]),
        const SizedBox(height: 24),
        Center(child: Image.asset('assets/amblem.png', width: 56)),
        FutureBuilder<PackageInfo>(future: _surum, builder: (_, s) => Text('Bebeğim ve Biz ${s.data?.version ?? ''}', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall)),
      ]),
    );
  }
}

class GizlilikEkrani extends StatelessWidget {
  const GizlilikEkrani({super.key});
  static const _m = [
    ('Telefonunuzda', 'Bütün kayıtlar ve fotoğraflar uygulamanın özel alanında saklanır. Hesap açmadan da kullanabilirsiniz; bu durumda hiçbir kayıt telefondan çıkmaz.'),
    ('Bulutta', 'Hesap açarsanız kayıtlar ve fotoğraflar Google Firebase’in Avrupa sunucularında yedeklenir. Güvenlik kuralları yalnızca aileye katılmış iki ebeveynin okumasına izin verir. Uygulamanın sahibi teknik olarak Firebase projesini yönetir.'),
    ('iPhone bildirimleri', 'Eşiniz uygulamayı iPhone’da ana ekrandan kullanıyorsa mesaj, görev ve hatırlatma bildirimlerini sizin telefonunuz gönderir. Metin telefonunuzda şifrelenir ve yalnızca eşinizin telefonunda açılır; aradaki Apple hizmeti içeriği okuyamaz.'),
    ('Fotoğraflar', 'Eklenen fotoğraflardan konum bilgisi silinir. Bir anıyı sildiğinizde fotoğraf telefondan ve buluttan da silinir. Video anılar yalnızca eklendiği telefonda kalır.'),
    ('Sesli kayıt', 'Konuşmanız telefonunuzun konuşma tanıma hizmetiyle (Google ya da Apple) metne çevrilir. Bu konuşmalar saklanmaz. Android’de “kendi sesinizle” kaydettiğiniz ninniler ise yalnızca bu telefonda durur, buluta gönderilmez.'),
    ('Reklam ve izleme', 'Uygulamada reklam, reklam kimliği ya da kullanım takibi yoktur.'),
    ('Silme hakkı', 'Aile hesabı ekranındaki “Hesabımı sil” seçeneği hesabınızı, son üye sizseniz buluttaki bütün aile verisini kalıcı olarak siler.'),
    ('Sağlık bilgileri', 'Uygulama tanı koymaz ve tedavi önermez. Acil durumda 112’yi arayın.'),
  ];
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Gizlilik')),
        body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 36), children: [
          for (final (b, m) in _m) ...[Bolum(b), Text(m, style: Theme.of(context).textTheme.bodyLarge)],
          const SizedBox(height: 20),
          OutlinedButton(onPressed: () => launchUrl(Uri.parse('https://github.com/$depoAdresi/issues'), mode: LaunchMode.externalApplication), child: const Text('Sorun bildir')),
        ]),
      );
}
