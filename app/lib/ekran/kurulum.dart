import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../servis/bildirim.dart';
import '../servis/bulut.dart';
import '../tema.dart';
import '../veri/depo.dart';
import '../veri/yardim.dart';
import 'hesap.dart';
import 'ortak.dart';

/// İlk açılış: üç kısa adım. Hesap açmadan da kullanılabilir.
class KurulumEkrani extends ConsumerStatefulWidget {
  const KurulumEkrani({super.key});
  @override
  ConsumerState<KurulumEkrani> createState() => _KurulumEkraniState();
}

class _KurulumEkraniState extends ConsumerState<KurulumEkrani> {
  int _adim = 0;
  String _rol = 'anne';
  final _ad = TextEditingController(), _bebek = TextEditingController();
  bool? _dogdu;
  DateTime? _t;

  @override
  void dispose() {
    _ad.dispose();
    _bebek.dispose();
    super.dispose();
  }

  Future<void> _bitir() async {
    final d = ref.read(depoProvider.notifier);
    final b = ref.read(bildirimProvider);
    await d.kaydet('uye', {'rol': _rol, 'ad': _ad.text.trim(), 'avatar': _rol}, id: d.benId);
    await d.kaydet('profil', {'ad': _bebek.text.trim(), 'dogdu': _dogdu, _dogdu! ? 'dogum' : 'tahmini': _t!.millisecondsSinceEpoch, 'avatar': 'bebek'}, id: 'bebek');
    b.izinIste();
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final hazir = ref.watch(bulutProvider.select((b) => b.hazir));
    return PopScope(
      canPop: _adim == 0,
      onPopInvokedWithResult: (p, _) {
        if (!p) setState(() => _adim--);
      },
      child: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFEAF0), Color(0xFFFFF8F4), Color(0xFFEEF3FF)])),
          child: SafeArea(
            child: LayoutBuilder(
              builder: (c, k) => SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: k.maxHeight - 48),
                  child: IntrinsicHeight(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      if (_adim > 0) Align(alignment: Alignment.centerLeft, child: IconButton(tooltip: 'Geri', onPressed: () => setState(() => _adim--), icon: const Icon(Icons.arrow_back_rounded))),
                      ...switch (_adim) {
                        0 => [
                            const Spacer(),
                            Center(child: Image.asset('assets/amblem.png', width: 190)),
                            const SizedBox(height: 22),
                            Text('Bebeğim ve Biz', textAlign: TextAlign.center, style: tt.headlineMedium?.copyWith(fontSize: 36, color: R.pembe)),
                            const SizedBox(height: 4),
                            const Text('Birlikte büyüyoruz, her anı saklıyoruz.', textAlign: TextAlign.center, style: TextStyle(fontSize: 17, color: R.soluk)),
                            const Spacer(),
                            FilledButton(onPressed: () => setState(() => _adim = 1), child: const Text('Başlayalım')),
                            const SizedBox(height: 10),
                            OutlinedButton(onPressed: hazir ? () => sayfa(context, const HesapEkrani(kurulumdan: true)) : null, child: const Text('Hesabım ya da davet kodum var')),
                          ],
                        1 => [
                            const SizedBox(height: 12),
                            Text('Siz kimsiniz?', style: tt.headlineMedium),
                            const SizedBox(height: 20),
                            Row(children: [
                              for (final (r, a) in const [('anne', 'Anne'), ('baba', 'Baba')]) ...[
                                Expanded(
                                  child: Kart(
                                    renk: _rol == r ? R.pembeAcik : Colors.white,
                                    onTap: () => setState(() => _rol = r),
                                    child: Column(children: [ClipOval(child: Image.asset('assets/avatar/$r.png', height: 104)), const SizedBox(height: 10), Text(a, style: tt.titleLarge?.copyWith(color: _rol == r ? R.pembe : R.metin))]),
                                  ),
                                ),
                                if (r == 'anne') const SizedBox(width: 14),
                              ],
                            ]),
                            const SizedBox(height: 22),
                            TextField(controller: _ad, textCapitalization: TextCapitalization.words, maxLength: 30, decoration: const InputDecoration(labelText: 'Adınız (isteğe bağlı)', counterText: '')),
                            const Spacer(),
                            const SizedBox(height: 24),
                            FilledButton(onPressed: () => setState(() => _adim = 2), child: const Text('Devam')),
                          ],
                        _ => [
                            const SizedBox(height: 12),
                            Text('Bebeğiniz doğdu mu?', style: tt.headlineMedium),
                            const SizedBox(height: 20),
                            Row(children: [
                              for (final (v, a, i) in const [(false, 'Bekliyoruz', 'bebek_uyku'), (true, 'Doğdu', 'bebek')]) ...[
                                Expanded(
                                  child: Kart(
                                    renk: _dogdu == v ? R.lavantaAcik : Colors.white,
                                    onTap: () => setState(() {
                                      _dogdu = v;
                                      _t = null;
                                    }),
                                    child: Column(children: [ClipOval(child: Image.asset('assets/avatar/$i.png', height: 92)), const SizedBox(height: 10), Text(a, style: tt.titleLarge?.copyWith(color: _dogdu == v ? R.lavanta : R.metin))]),
                                  ),
                                ),
                                if (!v) const SizedBox(width: 14),
                              ],
                            ]),
                            const SizedBox(height: 22),
                            TextField(controller: _bebek, textCapitalization: TextCapitalization.words, maxLength: 30, decoration: InputDecoration(labelText: _dogdu == true ? 'Bebeğinizin adı' : 'Bebeğinizin adı ya da takma adı', counterText: '')),
                            const SizedBox(height: 14),
                            if (_dogdu != null)
                              Kart(
                                onTap: () async {
                                  final an = DateTime.now();
                                  final s = _dogdu!
                                      ? await tarihSec(context, _t ?? an, enCok: an)
                                      : await tarihSec(context, _t ?? an.add(const Duration(days: 60)), enAz: an.subtract(const Duration(days: 21)), enCok: an.add(const Duration(days: 300)));
                                  if (s != null) setState(() => _t = s);
                                },
                                child: Row(children: [
                                  const Icon(Icons.cake_rounded, color: R.pembe),
                                  const SizedBox(width: 12),
                                  Expanded(child: Text(_dogdu! ? 'Doğum tarihi' : 'Tahmini doğum tarihi', style: const TextStyle(fontWeight: FontWeight.w700))),
                                  Text(_t == null ? 'Seçin' : tarih(_t!), style: const TextStyle(color: R.pembe, fontWeight: FontWeight.w700)),
                                ]),
                              ),
                            const Spacer(),
                            const SizedBox(height: 24),
                            FilledButton(onPressed: _dogdu == null || _t == null ? null : _bitir, child: const Text('Uygulamayı aç')),
                          ],
                      },
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
