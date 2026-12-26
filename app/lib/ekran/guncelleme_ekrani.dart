import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../servis/guncelleme.dart';
import '../tema.dart';
import 'ortak.dart';

bool _acik = false;
Future<void> guncellemeGoster(BuildContext c) async {
  if (_acik) return;
  _acik = true;
  await altPanel<void>(c, (_) => const GuncellemePaneli());
  _acik = false;
}

class GuncellemePaneli extends ConsumerWidget {
  const GuncellemePaneli({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(guncellemeProvider);
    final y = g.yeni;
    if (y == null) return const SizedBox(height: 40);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Image.asset('assets/bos_panda.png', height: 120),
      Text('Yeni sürüm hazır', style: Theme.of(context).textTheme.headlineSmall),
      Text('Sürüm ${y.no}${y.boyut > 0 ? ' · ${(y.boyut / 1048576).round()} MB' : ''}', style: const TextStyle(color: R.soluk)),
      if (y.notlar.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Text(y.notlar, textAlign: TextAlign.center, maxLines: 10, overflow: TextOverflow.ellipsis)),
      const SizedBox(height: 12),
      const Text('Uygulamayı silmenize gerek yok. Kayıtlarınız ve fotoğraflarınız korunur.', textAlign: TextAlign.center, style: TextStyle(color: R.mint, fontWeight: FontWeight.w700)),
      const SizedBox(height: 16),
      if (g.hata != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(g.hata!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFC93A4E), fontWeight: FontWeight.w700))),
      if (g.ilerleme != null) ...[
        ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: g.ilerleme, minHeight: 12, backgroundColor: R.pembeAcik)),
        const SizedBox(height: 8),
        Text('İndiriliyor %${(g.ilerleme! * 100).round()}'),
      ] else
        SizedBox(width: double.infinity, child: FilledButton(onPressed: () => ref.read(guncellemeProvider.notifier).kur(), child: const Text('Güncelle'))),
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Daha sonra')),
    ]);
  }
}
