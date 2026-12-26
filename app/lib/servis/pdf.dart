import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../veri/depo.dart';
import '../veri/kayit.dart';
import '../veri/sabitler.dart';
import '../veri/yardim.dart';
import 'foto.dart';

/// Doktora gösterilecek özet: yalnızca kaydedilenleri yazar, yorum yapmaz.
Future<File> doktorOzeti(WidgetRef ref, {required int gun, required bool notlar, String sorular = ''}) async {
  final b = await ozetPdf(ref.read(depoProvider.notifier), DateTime.now(), gun: gun, notlar: notlar, sorular: sorular);
  final f = File(p.join(ref.read(klasorProvider).path, 'Bebek-takip-ozeti.pdf'));
  return f.writeAsBytes(b, flush: true);
}

Future<List<int>> ozetPdf(Depo d, DateTime an, {required int gun, required bool notlar, String sorular = ''}) async {
  Future<pw.Font> yazi(String y) async => pw.Font.ttf(await rootBundle.load('assets/yazi/$y'));
  final ince = await yazi('Nunito_500Medium.ttf'), kalin = await yazi('Nunito_700Bold.ttf'), bas = await yazi('Baloo2_700Bold.ttf');
  final doc = pw.Document(title: 'Bebek takip özeti', theme: pw.ThemeData.withFont(base: ince, bold: kalin));
  const pembe = PdfColor.fromInt(0xFFD9527A), soluk = PdfColor.fromInt(0xFF7A6A85), cizgi = PdfColor.fromInt(0xFFE8DCE4), zemin = PdfColor.fromInt(0xFFFFF1F5);
  final dogum = d.dogum!, ad = d.bebek?.metin('ad') ?? '';
  final bugun = gunBasi(an);
  // Bugün bitmediği için ortalamalar tam günlerden hesaplanır; kayıt olmayan günler sayılmaz.
  DateTime g(int n) => DateTime(bugun.year, bugun.month, bugun.day - n);
  final gunler = [for (var i = gun; i >= 1; i--) (g(i), d.ozet(g(i), g(i - 1)))].where((x) => x.$2.beslenme + x.$2.bez + x.$2.uyku.inMinutes > 0).toList();
  final n = gunler.length;
  String ort(num t, [String b = '']) => n == 0 ? '–' : '${ondalikMetin((t / n * 10).round() / 10)}$b';
  final toplam = GunOzeti();
  for (final (_, o) in gunler) {
    toplam
      ..beslenme += o.beslenme
      ..bez += o.bez
      ..ml += o.ml
      ..uyku += o.uyku;
  }
  final olcum = d.liste('olcum').take(6).toList();
  final ates = d.liste('ates').where((k) => k.t.isAfter(g(gun))).take(20).toList();
  final asi = [for (final a in asiTakvimi) if (d.bul('asi', a.id)?.evet('yapildi') == true) (a, d.bul('asi', a.id)!)];
  final not = notlar ? d.liste('saglik_not').take(12).toList() : const <Kayit>[];
  final gida = d.liste('gida').where((k) => k.metin('tepki') == 'dokundu').toList();

  pw.Widget baslik(String s) => pw.Padding(padding: const pw.EdgeInsets.only(top: 14, bottom: 5), child: pw.Text(s, style: pw.TextStyle(font: bas, fontSize: 13.5, color: pembe)));
  pw.Widget tablo(List<String> b, List<List<String>> r) => pw.TableHelper.fromTextArray(
        headers: b,
        data: r,
        border: const pw.TableBorder(horizontalInside: pw.BorderSide(color: cizgi, width: .6)),
        headerStyle: pw.TextStyle(font: kalin, fontSize: 9.5, color: soluk),
        cellStyle: const pw.TextStyle(fontSize: 10.5),
        cellPadding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 5),
        headerAlignment: pw.Alignment.centerLeft,
        cellAlignment: pw.Alignment.centerLeft,
      );
  pw.Widget kutu(String a, String v) => pw.Expanded(
        child: pw.Container(
          margin: const pw.EdgeInsets.only(right: 7),
          padding: const pw.EdgeInsets.all(9),
          decoration: pw.BoxDecoration(color: zemin, borderRadius: pw.BorderRadius.circular(8)),
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [pw.Text(a, style: const pw.TextStyle(fontSize: 9, color: soluk)), pw.Text(v, style: pw.TextStyle(font: bas, fontSize: 14))]),
        ),
      );
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.fromLTRB(40, 36, 40, 36),
    footer: (c) => pw.Padding(padding: const pw.EdgeInsets.only(top: 8), child: pw.Text('Bebeğim ve Biz · ailenin kendi kayıtlarından ${tarihSaat(an)} tarihinde hazırlandı · tıbbi belge değildir · ${c.pageNumber}/${c.pagesCount}', style: const pw.TextStyle(fontSize: 8, color: soluk))),
    build: (_) => [
      pw.Text(ad.isEmpty ? 'Bebek takip özeti' : ad, style: pw.TextStyle(font: bas, fontSize: 22)),
      pw.Text('${yasMetni(dogum, an)} · Doğum: ${tarih(dogum)} · Dönem: son $gun gün', style: const pw.TextStyle(fontSize: 10.5, color: soluk)),
      baslik('Günlük ortalama ($n günün kaydı)'),
      pw.Row(children: [kutu('Beslenme', ort(toplam.beslenme, ' kez')), kutu('Mama / sağılmış süt', toplam.ml == 0 ? 'yazılmamış' : ort(toplam.ml, ' ml')), kutu('Uyku', n == 0 ? '–' : sureMetni(toplam.uyku ~/ n)), kutu('Bez', ort(toplam.bez, ' kez'))]),
      if (gunler.isNotEmpty) ...[baslik('Gün gün'), tablo(const ['Gün', 'Beslenme', 'ml', 'Uyku', 'Bez'], [for (final (t, o) in gunler.reversed) [kisaTarih(t), '${o.beslenme}', o.ml == 0 ? '–' : '${o.ml}', sureMetni(o.uyku), '${o.bez}']])],
      if (olcum.isNotEmpty) ...[baslik('Büyüme ölçümleri'), tablo(const ['Tarih', 'Kilo (kg)', 'Boy (cm)', 'Baş (cm)'], [for (final k in olcum) [tarih(k.t), for (final a in const ['kilo', 'boy', 'bas']) k.ondalik(a) == null ? '–' : ondalikMetin(k.ondalik(a)!)]])],
      if (ates.isNotEmpty) ...[baslik('Ateş ölçümleri'), tablo(const ['Zaman', '°C'], [for (final k in ates) [tarihSaat(k.t), ondalikMetin(k.ondalik('derece') ?? 0)]])],
      if (asi.isNotEmpty) ...[baslik('Yapıldı olarak işaretlenen aşılar'), tablo(const ['Dönem', 'Aşılar', 'Tarih'], [for (final (a, k) in asi) [a.donem, a.asilar.join(', '), tarih(k.t)]])],
      if (gida.isNotEmpty) ...[baslik('Dokunduğu yazılan besinler'), for (final k in gida) pw.Text('• ${k.metin('ad')} (${tarih(k.t)}) ${k.metin('not')}', style: const pw.TextStyle(fontSize: 10.5))],
      if (not.isNotEmpty) ...[baslik('Sağlık notları'), for (final k in not) pw.Padding(padding: const pw.EdgeInsets.only(bottom: 4), child: pw.Text('${kisaTarih(k.t)}: ${[k.metin('ad'), k.metin('metin')].where((x) => x.isNotEmpty).join(' – ')}', style: const pw.TextStyle(fontSize: 10.5)))],
      if (sorular.isNotEmpty) ...[baslik('Doktora sorularımız'), for (final s in sorular.split('\n')) if (s.trim().isNotEmpty) pw.Text('• ${s.trim()}', style: const pw.TextStyle(fontSize: 11))],
    ],
  ));
  return doc.save();
}
