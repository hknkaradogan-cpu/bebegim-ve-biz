import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import '../veri/depo.dart';
import '../veri/sabitler.dart';
import 'bulut.dart';
import 'foto.dart';
import 'io.dart';

class SesOge {
  final String id, ad, kat, acik, kaynak, soz;

  /// Ebeveynin kendi kaydıysa telefondaki dosyanın yolu.
  final String yol;
  final int sure;
  final bool gomulu, dongu;
  SesOge(Map j, {this.yol = ''})
      : id = j['id'],
        ad = j['ad'],
        kat = j['kat'],
        acik = j['acik'],
        kaynak = j['kaynak'],
        soz = j['soz'] ?? '',
        sure = j['sure'],
        gomulu = j['gomulu'] == true,
        dongu = j['dongu'] == true;
}

class VideoOge {
  final String id, ad, kat, acik, kaynak, uzman, yayin, url, kapak;
  final int ay, enCok, sure, boyut;
  final bool uzaktan;

  /// Başı ve sonu birleşen sahne; kapatılana kadar yinelenir.
  final bool dongu;
  VideoOge(Map j, {this.uzaktan = false})
      : id = j['id'],
        ad = j['ad'] ?? '',
        kat = j['kat'] ?? 'oyun',
        acik = j['acik'] ?? '',
        kaynak = j['kaynak'] ?? '',
        uzman = j['uzman'] ?? '',
        yayin = j['yayin'] ?? '',
        url = j['url'] ?? '$icerikAdresi/video/${j['id']}.mp4',
        kapak = j['kapak'] ?? '',
        dongu = j['dongu'] == true,
        boyut = ((j['boyut'] ?? 0) as num).toInt(),
        ay = ((j['ay'] ?? 0) as num).toInt(),
        enCok = ((j['enCok'] ?? 72) as num).toInt(),
        sure = ((j['sure'] ?? 0) as num).toInt();
}

class Rehber {
  final String id, kat, ad, ozet, doktor, kontrol;
  final int min, max;
  final List<String> maddeler;
  final List<(String, String)> kaynak;
  Rehber(Map j)
      : id = j['id'],
        kat = j['kat'],
        ad = j['ad'],
        ozet = j['ozet'],
        doktor = j['doktor'] ?? '',
        kontrol = j['kontrol'] ?? '',
        min = j['min'],
        max = j['max'],
        maddeler = List<String>.from(j['maddeler']),
        kaynak = [for (final k in j['kaynak']) (k[0] as String, k[1] as String)];
}

class Katalog {
  final List<SesOge> ses;
  final List<VideoOge> video;
  final List<Rehber> rehber;

  /// İnternetteki katalog uygulamayla gelenden eskiyse kullanılmaz.
  final int surum;
  Katalog(this.ses, this.video, this.rehber, {this.surum = 1});
  factory Katalog.oku(String s) {
    final j = jsonDecode(s) as Map;
    return Katalog([for (final x in j['ses']) SesOge(x)], [for (final x in j['video']) VideoOge(x), for (final x in j['uzun'] ?? const []) VideoOge(x)], [for (final x in j['rehber']) Rehber(x)], surum: ((j['surum'] ?? 1) as num).toInt());
  }

  /// Bu katalog [paket] yerine kullanılabilir mi?
  bool guncelMi(Katalog paket) => video.isNotEmpty && surum >= paket.surum;
}

/// Paketle gelen katalog hemen açılır; internet varsa güncel katalog arkadan indirilir.
/// Bu sayede yeni video eklemek için uygulamayı güncellemek gerekmez.
final katalogProvider = StreamProvider<Katalog>((ref) async* {
  final kls = ref.watch(klasorProvider);
  final onbellek = File(p.join(kls.path, 'katalog.json'));
  Katalog? k;
  if (await onbellek.exists()) {
    try {
      k = Katalog.oku(await onbellek.readAsString());
    } catch (_) {}
  }
  final paket = Katalog.oku(await rootBundle.loadString('assets/icerik/katalog.json', cache: false));
  if (k == null || !k.guncelMi(paket)) k = paket;
  yield k;
  if (Platform.environment.containsKey('FLUTTER_TEST')) return;
  try {
    final r = await http.get(Uri.parse('$icerikAdresi/katalog.json')).timeout(const Duration(seconds: 12));
    if (r.statusCode == 200) {
      final metin = utf8.decode(r.bodyBytes);
      final yeni = Katalog.oku(metin);
      if (yeni.guncelMi(paket)) {
        await onbellek.writeAsString(metin);
        yield yeni;
      }
    }
  } catch (_) {}
});

/// Yöneticinin Firebase üzerinden eklediği videolar.
final uzakVideoProvider = StreamProvider<List<VideoOge>>((ref) {
  ref.watch(bulutProvider.select((b) => b.girisli));
  return ref.read(bulutProvider.notifier).icerikler();
});

class SunucuHatasi implements Exception {
  final int kod;
  const SunucuHatasi(this.kod);
  @override
  String toString() => 'Sunucu yanıtı: $kod';
}

final medyaProvider = Provider<Medya>(Medya.new);

/// Ses ve videoları telefona indirir; ikinci açılışta internet gerekmez.
class Medya {
  final Ref ref;
  Medya(this.ref);

  File _yer(String id, String uz) => File(p.join(ref.read(klasorProvider).path, 'medya', '$id.$uz'));
  bool indi(String id, String uz) => _yer(id, uz).existsSync();

  /// Geçici sunucu hatasında kısa aralarla kendiliğinden yeniden dener.
  Future<File> indir(String id, String uz, String url, void Function(double) ilerleme) async {
    for (var i = 0; ; i++) {
      try {
        return await _indir(id, uz, url, ilerleme);
      } on SunucuHatasi {
        if (i == 2) rethrow;
        await Future<void>.delayed(Duration(seconds: 1 + 2 * i));
      }
    }
  }

  Future<File> _indir(String id, String uz, String url, void Function(double) ilerleme) async {
    final f = _yer(id, uz);
    if (await f.exists()) return f;
    await f.parent.create(recursive: true);
    final gecici = File('${f.path}.${DateTime.now().microsecondsSinceEpoch}.part');
    final c = http.Client();
    try {
      final r = await c.send(http.Request('GET', Uri.parse(url))).timeout(const Duration(seconds: 20));
      if (r.statusCode >= 500 || r.statusCode == 429) throw SunucuHatasi(r.statusCode);
      if (r.statusCode != 200) throw HttpException('Sunucu yanıtı: ${r.statusCode}');
      final toplam = r.contentLength ?? 0;
      var n = 0;
      final s = gecici.openWrite();
      try {
        await for (final b in r.stream.timeout(const Duration(seconds: 30))) {
          s.add(b);
          n += b.length;
          if (toplam > 0) ilerleme(n / toplam);
        }
      } finally {
        await s.close();
      }
      if (toplam > 0 && n != toplam) throw const HttpException('İndirme yarım kaldı');
      return await gecici.rename(f.path);
    } finally {
      c.close();
      if (await gecici.exists()) await gecici.delete();
    }
  }

  Future<int> boyut() async {
    final d = _yer('x', 'x').parent;
    if (!await d.exists()) return 0;
    var n = 0;
    await for (final f in d.list()) {
      if (f is File) n += await f.length();
    }
    return n;
  }

  Future<void> temizle() async {
    final d = _yer('x', 'x').parent;
    if (await d.exists()) await d.delete(recursive: true);
  }
}

// ---- favoriler, son izlenenler, kalınan yer (yalnızca bu telefonda)
final izlemeProvider = NotifierProvider<Izleme, int>(Izleme.new);

class Izleme extends Notifier<int> {
  @override
  int build() => 0;
  List<String> _l(String k) => ref.read(ayarProvider).getStringList(k) ?? [];
  List<String> get favoriler => _l('favori');
  List<String> get son => _l('son');
  bool favori(String id) => favoriler.contains(id);

  void favoriDegis(String id) {
    final l = [...favoriler];
    l.contains(id) ? l.remove(id) : l.insert(0, id);
    ref.read(ayarProvider).setStringList('favori', l);
    state++;
  }

  void izlendi(String id) {
    final l = [...son]..remove(id);
    l.insert(0, id);
    ref.read(ayarProvider).setStringList('son', l.take(30).toList());
    state++;
  }

  int yer(String id) => ref.read(ayarProvider).getInt('yer_$id') ?? 0;
  void yerYaz(String id, int sn) {
    sn <= 0 ? ref.read(ayarProvider).remove('yer_$id') : ref.read(ayarProvider).setInt('yer_$id', sn);
    state++;
  }
}
