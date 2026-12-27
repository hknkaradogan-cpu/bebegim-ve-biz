import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'ekran/aile.dart';
import 'ekran/ana.dart';
import 'ekran/gelisim.dart';
import 'ekran/kabuk.dart';
import 'ekran/kurulum.dart';
import 'ekran/plan.dart';
import 'ekran/takip.dart';
import 'ekran/videolar.dart';
import 'servis/bildirim.dart';
import 'servis/io.dart';
import 'tema.dart';
import 'veri/depo.dart';

GoRouter yonlendirici(WidgetRef ref, {String ilk = '/'}) {
  final tazele = ValueNotifier(0);
  ref.listenManual(depoProvider, (_, _) => tazele.value++);
  StatefulShellBranch dal(String yol, Widget w) => StatefulShellBranch(routes: [GoRoute(path: yol, builder: (_, _) => w)]);
  return GoRouter(
    initialLocation: ilk,
    refreshListenable: tazele,
    redirect: (_, s) {
      final d = ref.read(depoProvider.notifier);
      if (d.geciste) return null;
      final kurulu = d.kurulu;
      final kurulumda = s.matchedLocation == '/kurulum';
      if (!kurulu) return kurulumda ? null : '/kurulum';
      return kurulumda ? '/' : null;
    },
    routes: [
      GoRoute(path: '/kurulum', builder: (_, _) => const KurulumEkrani()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, k) => Kabuk(k),
        branches: [
          dal('/', const AnaEkran()),
          dal('/takip', const TakipEkrani()),
          dal('/videolar', const VideolarEkrani()),
          dal('/aile', const AileEkrani()),
          dal('/gelisim', const GelisimEkrani()),
        ],
      ),
    ],
  );
}

class Uygulama extends ConsumerStatefulWidget {
  final String ilk;
  const Uygulama({super.key, this.ilk = '/'});
  @override
  ConsumerState<Uygulama> createState() => _UygulamaState();
}

class _UygulamaState extends ConsumerState<Uygulama> {
  late final GoRouter _r = yonlendirici(ref, ilk: widget.ilk);

  @override
  void initState() {
    super.initState();
    ref.read(bildirimProvider).tiklandi = (h) {
      // Üstte açık kalan sayfa, açılacak sekmeyi örtmesin.
      _r.routerDelegate.navigatorKey.currentState?.popUntil((r) => r.isFirst);
      _r.go(h == 'mesaj' || h == 'aile' ? '/aile' : '/');
      if (h == 'plan') _r.routerDelegate.navigatorKey.currentState?.push(MaterialPageRoute<void>(builder: (_) => const PlanEkrani()));
    };
    webBildirimDinle((h) => ref.read(bildirimProvider).tiklandi?.call(h));
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        title: 'Bebeğim ve Biz',
        debugShowCheckedModeBanner: false,
        theme: tema(),
        locale: const Locale('tr'),
        supportedLocales: const [Locale('tr')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        routerConfig: _r,
        builder: (c, w) => MediaQuery.withClampedTextScaling(maxScaleFactor: 1.35, child: w!),
      );
}
