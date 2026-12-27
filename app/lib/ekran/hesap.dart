import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../servis/bulut.dart';
import '../tema.dart';
import '../veri/depo.dart';
import '../veri/sabitler.dart';
import '../veri/yardim.dart';
import 'ortak.dart';

/// Giriş, üyelik, aile kurma ve davet ekranı.
class HesapEkrani extends ConsumerStatefulWidget {
  final bool kurulumdan;
  const HesapEkrani({super.key, this.kurulumdan = false});
  @override
  ConsumerState<HesapEkrani> createState() => _HesapEkraniState();
}

class _HesapEkraniState extends ConsumerState<HesapEkrani> {
  final _e = TextEditingController(), _s = TextEditingController(), _k = TextEditingController();
  bool _yeni = false, _mesgul = false, _gizli = true;
  String? _hata, _davet;

  @override
  void initState() {
    super.initState();
    _yeni = !widget.kurulumdan;
  }

  @override
  void dispose() {
    _e.dispose();
    _s.dispose();
    _k.dispose();
    super.dispose();
  }

  Future<void> _yap(Future<void> Function() f) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _mesgul = true;
      _hata = null;
    });
    try {
      await f();
    } catch (e) {
      if (mounted) setState(() => _hata = hataMetni(e));
    }
    if (mounted) setState(() => _mesgul = false);
  }

  Bulut get _b => ref.read(bulutProvider.notifier);
  Depo get _d => ref.read(depoProvider.notifier);

  Future<void> _giris() async {
    if (!_e.text.contains('@') || _s.text.length < 6) {
      setState(() => _hata = 'E-posta adresinizi ve en az 6 karakterli şifrenizi yazın.');
      return;
    }
    if (_yeni) {
      return _yap(() async {
        await _b.kayitOl(_e.text, _s.text);
        if (_d.kurulu) await _b.aileKur();
      });
    }
    if (_d.kurulu && _d.liste('takip').isNotEmpty) {
      final t = await onay(context, 'Bu telefonda kayıtlar var', 'Hesabınıza bağlı bir aile varsa bu telefondaki kayıtların yerini ailenizin kayıtları alır.', evet: 'Giriş yap', tehlike: false);
      if (!t) return;
    }
    await _yap(() async {
      final bulundu = await _b.girisYap(_e.text, _s.text);
      if (!bulundu && _d.kurulu) await _b.aileKur();
      if (bulundu && mounted && widget.kurulumdan) await _rolSor();
    });
  }

  /// Aile verisi geldi, ama bu telefonda ebeveyn kimliği yoksa sorulur.
  Future<void> _rolSor() async {
    if (_d.ben == null) {
      final uyeler = _d.liste('uye');
      final s = await altPanel<String>(
        context,
        (x) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Bu telefonu kim kullanacak?', style: Theme.of(x).textTheme.titleLarge),
          const SizedBox(height: 12),
          for (final u in uyeler) ListTile(leading: ProfilResmi(u, varsayilan: rolAvatar(u)), title: Text(_d.kimAdi(u.id)), subtitle: Text(u.metin('rol') == 'baba' ? 'Baba' : 'Anne'), onTap: () => Navigator.pop(x, u.id)),
          if (uyeler.length < 2)
            for (final (r, a) in const [('anne', 'Anne olarak katıl'), ('baba', 'Baba olarak katıl')])
              if (!uyeler.any((u) => u.metin('rol') == r)) ListTile(leading: ClipOval(child: Image.asset('assets/avatar/$r.png', width: 48)), title: Text(a), onTap: () => Navigator.pop(x, r)),
        ]),
      );
      if (s == null) return;
      if (s == 'anne' || s == 'baba') {
        await _d.kaydet('uye', {'rol': s, 'ad': '', 'avatar': s}, id: _d.benId);
      } else {
        await _d.kimlikSec(s);
      }
    }
    if (mounted && widget.kurulumdan) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final b = ref.watch(bulutProvider);
    ref.watch(depoProvider);
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(b.girisli ? 'Aile hesabı' : (_yeni ? 'Hesap aç' : 'Giriş yap'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 40), children: [
        if (!b.hazir)
          const BosDurum('koala', 'Bulut bağlantısı yok', 'İnternet bağlantınızı kontrol edip uygulamayı yeniden açın. Kayıtlarınız telefonda güvende.')
        else if (!b.girisli)
          ..._girisFormu(tt)
        else if (b.aileId.isEmpty)
          ..._aileSecimi(tt)
        else
          ..._aile(b, tt),
        if (_hata != null) Padding(padding: const EdgeInsets.only(top: 16), child: Text(_hata!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFC93A4E), fontWeight: FontWeight.w700))),
        if (_mesgul) const Padding(padding: EdgeInsets.only(top: 18), child: Center(child: CircularProgressIndicator())),
      ]),
    );
  }

  List<Widget> _girisFormu(TextTheme tt) => [
        Center(child: Image.asset('assets/amblem.png', width: 96)),
        const SizedBox(height: 12),
        Text(_yeni ? 'Kayıtlarınız yedeklensin, eşinizle ortak kullanın.' : 'Aile hesabınıza girin. Davet kodunuz varsa önce kendi hesabınızı açın.', textAlign: TextAlign.center, style: const TextStyle(color: R.soluk)),
        const SizedBox(height: 20),
        AutofillGroup(
          child: Column(children: [
            TextField(controller: _e, keyboardType: TextInputType.emailAddress, autocorrect: false, autofillHints: const [AutofillHints.email], decoration: const InputDecoration(labelText: 'E-posta', prefixIcon: Icon(Icons.mail_outline_rounded))),
            const SizedBox(height: 12),
            TextField(
              controller: _s,
              obscureText: _gizli,
              autofillHints: [_yeni ? AutofillHints.newPassword : AutofillHints.password],
              onSubmitted: (_) => _giris(),
              decoration: InputDecoration(labelText: 'Şifre (en az 6 karakter)', prefixIcon: const Icon(Icons.lock_outline_rounded), suffixIcon: IconButton(tooltip: _gizli ? 'Şifreyi göster' : 'Şifreyi gizle', onPressed: () => setState(() => _gizli = !_gizli), icon: Icon(_gizli ? Icons.visibility_rounded : Icons.visibility_off_rounded))),
            ),
          ]),
        ),
        const SizedBox(height: 18),
        FilledButton(onPressed: _mesgul ? null : _giris, child: Text(_yeni ? 'Hesap aç' : 'Giriş yap')),
        TextButton(onPressed: () => setState(() => _yeni = !_yeni), child: Text(_yeni ? 'Zaten hesabım var' : 'Yeni hesap aç')),
        if (!_yeni)
          TextButton(
            onPressed: _mesgul
                ? null
                : () {
                    if (!_e.text.contains('@')) {
                      setState(() => _hata = 'Önce e-posta adresinizi yazın.');
                      return;
                    }
                    _yap(() async {
                      await _b.sifreSifirla(_e.text);
                      if (mounted) bilgi(context, 'Bu adrese ait bir hesap varsa şifre yenileme e-postası gönderildi.');
                    });
                  },
            child: const Text('Şifremi unuttum'),
          ),
      ];

  List<Widget> _aileSecimi(TextTheme tt) => [
        Text('Davet kodunuz var mı?', style: tt.titleLarge),
        const SizedBox(height: 6),
        const Text('Eşiniz uygulamada Aile hesabı bölümünden 8 karakterli kod oluşturabilir.', style: TextStyle(color: R.soluk)),
        const SizedBox(height: 14),
        TextField(controller: _k, textCapitalization: TextCapitalization.characters, autocorrect: false, maxLength: 9, textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, letterSpacing: 4, fontWeight: FontWeight.w700), decoration: const InputDecoration(hintText: 'ABCD2345', counterText: '')),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _mesgul
              ? null
              : () async {
                  if (_d.liste('takip').isNotEmpty && !await onay(context, 'Aileye katıl', 'Bu telefondaki kayıtların yerini eşinizin aile kayıtları alacak.', evet: 'Katıl', tehlike: false)) return;
                  await _yap(() async {
                    await _b.katil(_k.text);
                    if (mounted) await _rolSor();
                  });
                },
          child: const Text('Aileye katıl'),
        ),
        const SizedBox(height: 28),
        if (_d.kurulu)
          OutlinedButton(onPressed: _mesgul ? null : () => _yap(_b.aileKur), child: const Text('Kendi ailemi oluştur'))
        else
          OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Kod yok, bebek bilgilerini gireyim')),
        TextButton(onPressed: _mesgul ? null : () => _yap(_b.cikis), child: const Text('Çıkış yap')),
      ];

  List<Widget> _aile(BulutDurum b, TextTheme tt) => [
        Kart(
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              ProfilResmi(_d.ben, boy: 78, varsayilan: rolAvatar(_d.ben)),
              const Padding(padding: EdgeInsets.symmetric(horizontal: 14), child: Icon(Icons.favorite_rounded, color: R.pembe, size: 30)),
              if (_d.es != null) ProfilResmi(_d.es, boy: 78, varsayilan: rolAvatar(_d.es)) else Container(width: 78, height: 78, decoration: const BoxDecoration(shape: BoxShape.circle, color: R.lavantaAcik), child: const Icon(Icons.person_add_alt_1_rounded, color: R.lavanta, size: 32)),
            ]),
            const SizedBox(height: 12),
            Text(b.eposta, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(b.hata ?? (b.esitleniyor ? 'Eşitleniyor…' : (b.son == null ? 'Bağlanıyor…' : 'Yedeklendi · ${once(b.son!)}')), textAlign: TextAlign.center, style: TextStyle(color: b.hata == null ? R.mint : R.turuncu, fontWeight: FontWeight.w700)),
          ]),
        ),
        if (!b.dogrulandi) ...[
          const SizedBox(height: 14),
          Kart(
            renk: R.turuncuAcik,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('E-postanızı doğrulayın', style: TextStyle(fontWeight: FontWeight.w700)),
              const Text('Gelen kutunuza (gerekirse gereksiz klasörüne) bakın ve bağlantıya dokunun.'),
              Wrap(children: [
                TextButton(onPressed: () => _yap(_b.dogrulamaYenile), child: const Text('Doğruladım')),
                TextButton(onPressed: () => _yap(() async {
                      await _b.dogrulamaGonder();
                      if (mounted) bilgi(context, 'Doğrulama e-postası gönderildi.');
                    }), child: const Text('Yeniden gönder')),
              ]),
            ]),
          ),
        ],
        if (b.uye < 2) ...[
          const Bolum('Eşinizi davet edin'),
          Kart(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (_davet == null) ...[
                const Text('24 saat geçerli, tek ailelik bir kod oluşturun. Eşiniz uygulamayı kurup kendi hesabını açtıktan sonra bu kodu girer.'),
                const SizedBox(height: 14),
                FilledButton(onPressed: _mesgul ? null : () => _yap(() async => _davet = await _b.davetOlustur()), child: const Text('Davet kodu oluştur')),
              ] else ...[
                SelectableText('${_davet!.substring(0, 4)} ${_davet!.substring(4)}', textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Baloo', fontSize: 36, letterSpacing: 4, fontWeight: FontWeight.w700, color: R.pembe)),
                const Text('Bu kodu yalnızca eşinizle paylaşın.', textAlign: TextAlign.center, style: TextStyle(color: R.soluk)),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: _davet!));
                        bilgi(context, 'Kod kopyalandı.');
                      },
                      child: const Text('Kopyala'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: FilledButton(onPressed: () => SharePlus.instance.share(ShareParams(text: 'Bebeğim ve Biz uygulamasında ailemize katıl.\n\niPhone: $webAdresi adresini Safari’de aç.\nAndroid: https://github.com/$depoAdresi/releases/latest/download/BebegimVeBiz.apk\n\nDavet kodu: $_davet (24 saat geçerli)')), child: const Text('Paylaş'))),
                ]),
              ],
            ]),
          ),
        ],
        const Bolum('Hesap'),
        Kart(
          ic: EdgeInsets.zero,
          child: Column(children: [
            ListTile(leading: const Icon(Icons.sync_rounded), title: const Text('Şimdi eşitle'), onTap: _b.esitle),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout_rounded),
              title: const Text('Çıkış yap'),
              subtitle: const Text('Kayıtlar bu telefonda kalır'),
              onTap: () async {
                if (await onay(context, 'Çıkış yapılsın mı?', 'Yeniden giriş yapana kadar yedekleme ve eş ile paylaşım durur.', evet: 'Çıkış yap', tehlike: false)) await _yap(_b.cikis);
              },
            ),
            const Divider(),
            ListTile(leading: const Icon(Icons.delete_forever_rounded, color: Color(0xFFC93A4E)), title: const Text('Hesabımı sil', style: TextStyle(color: Color(0xFFC93A4E))), onTap: _sil),
          ]),
        ),
      ];

  Future<void> _sil() async {
    final s = TextEditingController();
    final tek = ref.read(bulutProvider).uye < 2;
    final t = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Hesap kalıcı olarak silinsin mi?'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(tek ? 'Buluttaki bütün kayıtlar ve fotoğraflar kalıcı olarak silinir, geri alınamaz. Bu telefondaki kopya kalır.' : 'Aileden ayrılırsınız. Ortak kayıtlar eşinizde kalmaya devam eder.'),
          const SizedBox(height: 14),
          TextField(controller: s, obscureText: true, decoration: const InputDecoration(labelText: 'Şifreniz')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Vazgeç')),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: const Color(0xFFC93A4E), minimumSize: const Size(64, 46)), onPressed: () => Navigator.pop(d, true), child: const Text('Kalıcı sil')),
        ],
      ),
    );
    if (t == true) {
      await _yap(() => _b.hesabiSil(s.text));
      if (mounted && _hata == null) bilgi(context, 'Hesabınız silindi.');
    }
    s.dispose();
  }
}
