import 'package:intl/intl.dart';

DateTime gunBasi(DateTime t) => DateTime(t.year, t.month, t.day);

/// Yaz/kış saati geçişlerinden etkilenmeyen gün farkı.
int gunFarki(DateTime a, DateTime b) =>
    DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

/// Ay ekler; hedef ayda o gün yoksa ayın son gününe çeker.
DateTime ayEkle(DateTime t, int ay) {
  final y = t.year + (t.month - 1 + ay) ~/ 12;
  final m = (t.month - 1 + ay) % 12 + 1;
  final son = DateTime(y, m + 1, 0).day;
  return DateTime(y, m, t.day > son ? son : t.day);
}

int tamAy(DateTime dogum, DateTime an) {
  var a = (an.year - dogum.year) * 12 + an.month - dogum.month;
  if (ayEkle(dogum, a).isAfter(gunBasi(an))) a--;
  return a < 0 ? 0 : a;
}

String yasMetni(DateTime dogum, DateTime an) {
  final gun = gunFarki(dogum, an);
  if (gun < 0) return 'Henüz doğmadı';
  if (gun == 0) return 'Bugün doğdu';
  if (gun < 61) return '$gun günlük';
  final ay = tamAy(dogum, an);
  final artan = gunFarki(ayEkle(dogum, ay), an);
  if (ay >= 24) {
    final y = ay ~/ 12, m = ay % 12;
    return m == 0 ? '$y yaşında' : '$y yaş $m aylık';
  }
  return artan == 0 ? '$ay aylık' : '$ay ay $artan günlük';
}

String sureMetni(Duration d) {
  final s = d.inHours, dk = d.inMinutes % 60;
  if (s == 0) return '$dk dk';
  return dk == 0 ? '$s sa' : '$s sa $dk dk';
}

String once(DateTime t, {DateTime? simdi}) {
  final d = (simdi ?? DateTime.now()).difference(t);
  if (d.inMinutes < 1) return 'az önce';
  if (d.inHours < 24) return '${sureMetni(d)} önce';
  return '${d.inDays} gün önce';
}

String saat(DateTime t) => DateFormat('HH:mm', 'tr').format(t);
String tarih(DateTime t) => DateFormat('d MMMM yyyy', 'tr').format(t);
String kisaTarih(DateTime t) => DateFormat('d MMM', 'tr').format(t);
String tarihSaat(DateTime t) => DateFormat('d MMMM, HH:mm', 'tr').format(t);
String gunAdi(DateTime t, {DateTime? simdi}) {
  final f = gunFarki(t, simdi ?? DateTime.now());
  if (f == 0) return 'Bugün';
  if (f == 1) return 'Dün';
  if (f == -1) return 'Yarın';
  return DateFormat('d MMMM EEEE', 'tr').format(t);
}

String ondalikMetin(double v) {
  final s = v.toStringAsFixed(v == v.roundToDouble() ? 0 : (v * 10 == (v * 10).roundToDouble() ? 1 : 2));
  return s.replaceAll('.', ',');
}

double? ondalikOku(String s) => double.tryParse(s.trim().replaceAll(',', '.'));
