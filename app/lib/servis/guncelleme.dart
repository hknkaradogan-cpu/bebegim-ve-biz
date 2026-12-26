import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;

import '../veri/depo.dart';
import '../veri/sabitler.dart';
import 'foto.dart';

class Surum {
  final String no, notlar, url, sha;
  final int boyut;
  const Surum(this.no, this.notlar, this.url, this.sha, this.boyut);
}

/// "1.0.12" > "1.0.9"
bool dahaYeni(String uzak, String yerel) {
  List<int>? c(String s) {
    final m = RegExp(r'(\d+)\.(\d+)\.(\d+)').firstMatch(s);
    return m == null ? null : [for (var i = 1; i < 4; i++) int.parse(m[i]!)];
  }

  final a = c(uzak), b = c(yerel);
  if (a == null || b == null) return false;
  for (var i = 0; i < 3; i++) {
    if (a[i] != b[i]) return a[i] > b[i];
  }
  return false;
}

/// GitHub "latest release" yanıtını okur. APK ya da özet (sha256) yoksa null döner.
Surum? surumOku(Map j) {
  for (final a in (j['assets'] as List? ?? [])) {
    if (a['name'] == 'BebegimVeBiz.apk') {
      final d = (a['digest'] ?? '').toString();
      final govde = (j['body'] ?? '').toString();
      final sha = d.startsWith('sha256:') ? d.substring(7) : (RegExp(r'\b[a-f0-9]{64}\b').firstMatch(govde)?[0] ?? '');
      if (sha.isEmpty) return null;
      return Surum((j['tag_name'] ?? '').toString().replaceFirst('v', ''), govde.split('---').first.trim(), a['browser_download_url'], sha, a['size'] ?? 0);
    }
  }
  return null;
}

class GuncellemeDurum {
  final Surum? yeni;
  final double? ilerleme;
  final String? hata;
  final bool bakiyor;
  const GuncellemeDurum({this.yeni, this.ilerleme, this.hata, this.bakiyor = false});
}

final guncellemeProvider = NotifierProvider<Guncelleme, GuncellemeDurum>(Guncelleme.new);

/// Uygulama içi güncelleme (Android). Yeni sürüm eskisinin üzerine kurulur, veriler silinmez.
class Guncelleme extends Notifier<GuncellemeDurum> {
  static const _kanal = MethodChannel('bebegim/guncelleme');

  @override
  GuncellemeDurum build() => const GuncellemeDurum();

  Future<void> bak({bool sessiz = true}) async {
    if (!Platform.isAndroid || state.ilerleme != null) return;
    final ayar = ref.read(ayarProvider);
    final an = DateTime.now().millisecondsSinceEpoch;
    if (sessiz && an - (ayar.getInt('guncellemeBakis') ?? 0) < const Duration(hours: 3).inMilliseconds) return;
    state = const GuncellemeDurum(bakiyor: true);
    try {
      final r = await http.get(Uri.parse('https://api.github.com/repos/$depoAdresi/releases/latest'), headers: {'Accept': 'application/vnd.github+json'}).timeout(const Duration(seconds: 15));
      if (r.statusCode != 200) throw HttpException('${r.statusCode}');
      ayar.setInt('guncellemeBakis', an);
      final s = surumOku(jsonDecode(utf8.decode(r.bodyBytes)) as Map);
      final yerel = (await PackageInfo.fromPlatform()).version;
      state = GuncellemeDurum(yeni: s != null && dahaYeni(s.no, yerel) ? s : null);
    } catch (_) {
      state = GuncellemeDurum(hata: sessiz ? null : 'Güncelleme kontrol edilemedi. İnternet bağlantınızı kontrol edin.');
    }
  }

  Future<void> kur() async {
    final s = state.yeni;
    if (s == null || state.ilerleme != null) return;
    final f = File(p.join(ref.read(klasorProvider).path, 'guncelleme', 'BebegimVeBiz.apk'));
    try {
      if (!(await _kanal.invokeMethod<bool>('izinVar') ?? false)) {
        await _kanal.invokeMethod('izinIste');
        state = GuncellemeDurum(yeni: s, hata: 'Açılan ekranda “Bu kaynağa izin ver” seçeneğini açın, sonra yeniden “Güncelle”ye dokunun.');
        return;
      }
      await f.parent.create(recursive: true);
      if (!await f.exists() || (await sha256.bind(f.openRead()).first).toString() != s.sha) {
        state = GuncellemeDurum(yeni: s, ilerleme: 0);
        final c = http.Client();
        try {
          final r = await c.send(http.Request('GET', Uri.parse(s.url))).timeout(const Duration(seconds: 30));
          if (r.statusCode != 200) throw HttpException('${r.statusCode}');
          final toplam = r.contentLength ?? s.boyut;
          var n = 0;
          final o = f.openWrite();
          try {
            await for (final b in r.stream.timeout(const Duration(seconds: 40))) {
              o.add(b);
              n += b.length;
              if (toplam > 0) state = GuncellemeDurum(yeni: s, ilerleme: n / toplam);
            }
          } finally {
            await o.close();
          }
        } finally {
          c.close();
        }
        if ((await sha256.bind(f.openRead()).first).toString() != s.sha) {
          await f.delete();
          throw const FormatException('özet uyuşmuyor');
        }
      }
      state = GuncellemeDurum(yeni: s);
      await _kanal.invokeMethod('kur', {'yol': f.path});
    } catch (_) {
      state = GuncellemeDurum(yeni: s, hata: 'Güncelleme indirilemedi. Bağlantınızı kontrol edip yeniden deneyin.');
    }
  }
}
