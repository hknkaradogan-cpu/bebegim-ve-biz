import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzd;
import 'package:timezone/timezone.dart' as tz;

import '../veri/depo.dart';
import '../veri/kayit.dart';
import '../veri/plan.dart';
import '../veri/sabitler.dart';
import '../veri/yardim.dart';
import 'io.dart';
import 'itme.dart';

class Hatirlatma {
  final String anahtar, baslik, govde;
  final DateTime t;
  final bool gunluk;
  const Hatirlatma(this.anahtar, this.t, this.baslik, this.govde, {this.gunluk = false});
}

/// Kayıtlardan yaklaşan hatırlatmaları çıkarır (saf işlev, test edilir).
List<Hatirlatma> yaklasanlar(Depo d, DateTime an, {int? beslenmeSaat, bool? planKapali}) {
  final l = <Hatirlatma>[];
  for (final h in d.liste('hatirlatma')) {
    if (h.evet('kapali')) continue;
    if (h.metin('tekrar') == 'gunluk') {
      var t = DateTime(an.year, an.month, an.day, h.t.hour, h.t.minute);
      if (!t.isAfter(an)) t = DateTime(an.year, an.month, an.day + 1, h.t.hour, h.t.minute);
      l.add(Hatirlatma(h.id, t, h.metin('ad'), 'Günlük hatırlatma', gunluk: true));
    } else if (h.t.isAfter(an)) {
      l.add(Hatirlatma(h.id, h.t, h.metin('ad'), 'Hatırlatma'));
    }
  }
  for (final r in d.liste('randevu')) {
    if (r.t.isAfter(an)) {
      final yer = r.metin('yer');
      l.add(Hatirlatma('${r.id}-g', r.t.subtract(const Duration(days: 1)), 'Yarın randevu var', '${r.metin('ad')} · ${saat(r.t)}${yer.isEmpty ? '' : ' · $yer'}'));
      l.add(Hatirlatma('${r.id}-s', r.t.subtract(const Duration(hours: 2)), 'Randevuya 2 saat kaldı', r.metin('ad')));
    }
  }
  final dogum = d.dogum;
  if (dogum != null) {
    for (final a in asiTakvimi) {
      if (a.ay == 0 || a.ay > 48 || d.bul('asi', a.id)?.evet('yapildi') == true) continue;
      final g = ayEkle(dogum, a.ay);
      l.add(Hatirlatma('asi-${a.id}', DateTime(g.year, g.month, g.day - 3, 10), 'Aşı zamanı yaklaşıyor', '${a.donem}: ${tarih(g)}. Aile hekiminizden randevu alın.'));
    }
  }
  if (dogum != null && (planKapali ?? d.ayar.getBool('planKapali') ?? false) == false) {
    for (final p in dogumPlani) {
      if (planYapildi(d, p)) continue;
      l.add(Hatirlatma('plan-${p.id}', planGunu(dogum, p.ilk).add(const Duration(hours: 10)), p.baslik, p.metin));
      if (p.sonTarih) l.add(Hatirlatma('plans-${p.id}', planGunu(dogum, p.son - 5).add(const Duration(hours: 10)), 'Son 5 gün: ${p.baslik}', 'Son gün: ${tarih(planGunu(dogum, p.son))}'));
    }
  }
  final aralik = beslenmeSaat ?? d.ayar.getInt('beslenmeSaat') ?? 0;
  if (aralik > 0) {
    final s = d.sonTakip(beslenmeTipleri);
    if (s != null) l.add(Hatirlatma('beslenme', s.t.add(Duration(hours: aralik)), 'Beslenme zamanı', 'Son beslenmenin üzerinden $aralik saat geçti.'));
  }
  return l.where((h) => h.t.isAfter(an)).toList()..sort((a, b) => a.t.compareTo(b.t));
}

final bildirimProvider = Provider<Bildirim>(Bildirim.new);

class Bildirim {
  final Ref ref;
  Bildirim(this.ref);
  final _p = FlutterLocalNotificationsPlugin();
  bool _hazir = false;
  Timer? _bekle;
  void Function(String)? tiklandi;

  static const _hatirlatma = NotificationDetails(
    android: AndroidNotificationDetails('hatirlatma', 'Hatırlatmalar', channelDescription: 'Beslenme, randevu, aşı ve doğum sonrası rehber', importance: Importance.high, priority: Priority.high, icon: 'ic_bildirim'),
    iOS: DarwinNotificationDetails(),
  );
  static const _aile = NotificationDetails(
    android: AndroidNotificationDetails('aile', 'Aile merkezi', channelDescription: 'Eşinizden gelen mesaj ve görevler', importance: Importance.high, priority: Priority.high, icon: 'ic_bildirim'),
    iOS: DarwinNotificationDetails(),
  );

  Future<void> baslat() async {
    // Tarayıcıda bildirimi eşin telefonu gönderir, bkz. [Itme].
    if (_hazir || kIsWeb) return;
    try {
      tzd.initializeTimeZones();
      try {
        tz.setLocalLocation(tz.getLocation((await FlutterTimezone.getLocalTimezone()).identifier));
      } catch (_) {
        tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
      }
      await _p.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_bildirim'),
          iOS: DarwinInitializationSettings(requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
        ),
        onDidReceiveNotificationResponse: (r) => tiklandi?.call(r.payload ?? ''),
      );
      _hazir = true;
      planla();
    } catch (e) {
      debugPrint('Bildirim başlatılamadı: $e');
    }
  }

  Future<bool> izinIste() async {
    if (!_hazir) return false;
    if (Platform.isAndroid) {
      return await _p.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission() ?? false;
    }
    return await _p.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()?.requestPermissions(alert: true, badge: true, sound: true) ?? false;
  }

  void planla() {
    _bekle?.cancel();
    _bekle = Timer(const Duration(seconds: 2), () {
      if (!ref.mounted) return;
      _planla();
      ref.read(itmeProvider).planla();
    });
  }

  Future<void> _planla() async {
    if (!_hazir) return;
    try {
      await _p.cancelAllPendingNotifications();
      for (final h in yaklasanlar(ref.read(depoProvider.notifier), DateTime.now()).take(50)) {
        await _p.zonedSchedule(
          id: h.anahtar.hashCode & 0x3fffffff,
          scheduledDate: tz.TZDateTime.from(h.t, tz.local),
          notificationDetails: _hatirlatma,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: h.baslik,
          body: h.govde,
          payload: h.anahtar.startsWith('plan') ? 'plan' : 'hatirlatma',
          matchDateTimeComponents: h.gunluk ? DateTimeComponents.time : null,
        );
      }
    } catch (e) {
      debugPrint('Hatırlatma planlanamadı: $e');
    }
  }

  Future<void> goster(Kayit k, String baslik, String govde, String hedef) async {
    if (!_hazir) return;
    await _p.show(id: (k.id.hashCode & 0x3fffffff) | 0x40000000, title: baslik, body: govde, notificationDetails: _aile, payload: hedef);
  }
}
