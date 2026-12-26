import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../servis/guncelleme.dart';
import '../servis/ses_calar.dart';
import '../tema.dart';
import '../veri/yardim.dart';
import 'guncelleme_ekrani.dart';
import 'ortak.dart';
import 'videolar.dart' show sozGoster;

class Kabuk extends ConsumerWidget {
  final StatefulNavigationShell k;
  const Kabuk(this.k, {super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(guncellemeProvider.select((g) => g.yeni), (_, y) {
      if (y != null) guncellemeGoster(context);
    });
    return Scaffold(
      body: k,
      bottomNavigationBar: Column(mainAxisSize: MainAxisSize.min, children: [
        const MiniCalar(),
        MediaQuery.withClampedTextScaling(maxScaleFactor: 1.05, child: NavigationBar(
          selectedIndex: k.currentIndex,
          onDestinationSelected: (i) => k.goBranch(i, initialLocation: i == k.currentIndex),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Ana Sayfa'),
            NavigationDestination(icon: Icon(Icons.edit_calendar_outlined), selectedIcon: Icon(Icons.edit_calendar_rounded), label: 'Takip'),
            NavigationDestination(icon: Icon(Icons.play_circle_outline_rounded), selectedIcon: Icon(Icons.play_circle_rounded), label: 'Videolar'),
            NavigationDestination(icon: Icon(Icons.favorite_border_rounded), selectedIcon: Icon(Icons.favorite_rounded), label: 'Aile'),
            NavigationDestination(icon: Icon(Icons.auto_graph_rounded), selectedIcon: Icon(Icons.auto_graph_rounded), label: 'Gelişim'),
          ],
        )),
      ]),
    );
  }
}

/// Çalan ninni her sekmede altta görünür.
class MiniCalar extends ConsumerWidget {
  const MiniCalar({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sesProvider);
    final o = s.oge;
    if (o == null) return const SizedBox.shrink();
    final c = ref.read(sesProvider.notifier);
    return Material(
      color: const Color(0xFF3B3566),
      child: SizedBox(
        height: 62,
        child: Row(children: [
          const SizedBox(width: 14),
          const Icon(Icons.nightlight_round, color: Color(0xFFFFE08A)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(o.ad, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              Text(
                s.hata ?? (s.indirme != null ? 'İndiriliyor %${(s.indirme! * 100).round()}' : [if (s.sira != null) '${s.sira!.$1}/${s.sira!.$2}', if (s.kalan != null) '${sureMetni(s.kalan! + const Duration(seconds: 59))} sonra kapanacak' else if (s.sira != null) 'sırayla çalıyor' else kIsWeb ? 'Ninni' : 'Ekran kapalıyken de çalar'].join(' · ')),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white70, fontSize: 12.5),
              ),
            ]),
          ),
          if (o.soz.isNotEmpty && s.sira == null) IconButton(tooltip: 'Sözlerini aç', onPressed: () => sozGoster(context, o), icon: const Icon(Icons.lyrics_outlined, color: Colors.white70)),
          IconButton(tooltip: 'Uyku zamanlayıcısı', onPressed: () => zamanlayiciSec(context, ref), icon: Icon(Icons.timer_outlined, color: s.kalan == null ? Colors.white70 : const Color(0xFFFFE08A))),
          if (s.indirme != null)
            const SizedBox(width: 48, child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))))
          else
            IconButton(tooltip: s.caliyor ? 'Duraklat' : 'Çal', onPressed: () => c.cal(o), icon: Icon(s.caliyor ? Icons.pause_rounded : Icons.play_arrow_rounded, color: Colors.white, size: 32)),
          if (s.sira != null) IconButton(tooltip: 'Sıradaki', onPressed: c.sonraki, icon: const Icon(Icons.skip_next_rounded, color: Colors.white, size: 28)),
          IconButton(tooltip: 'Kapat', onPressed: c.kapat, icon: const Icon(Icons.close_rounded, color: Colors.white70)),
        ]),
      ),
    );
  }
}

Future<void> zamanlayiciSec(BuildContext context, WidgetRef ref) async {
  final d = await altPanel<int>(
    context,
    (x) => Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Text('Uyku zamanlayıcısı', style: Theme.of(x).textTheme.titleLarge),
      const SizedBox(height: 4),
      const Text('Süre dolunca ses yavaşça kısılır ve kapanır.', style: TextStyle(color: R.soluk)),
      const SizedBox(height: 16),
      Wrap(spacing: 10, runSpacing: 10, children: [
        for (final m in const [10, 15, 30, 45, 60, 90]) ActionChip(label: Text('$m dakika'), onPressed: () => Navigator.pop(x, m)),
        ActionChip(label: const Text('Kapalı'), onPressed: () => Navigator.pop(x, 0)),
      ]),
    ]),
  );
  if (d != null) ref.read(sesProvider.notifier).zamanla(d == 0 ? null : Duration(minutes: d));
}
