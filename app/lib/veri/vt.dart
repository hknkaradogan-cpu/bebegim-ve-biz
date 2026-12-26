import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'kayit.dart';

/// SQLite katmanı. Uygulama internet olmadan da tamamen bu dosyayla çalışır.
class Vt {
  final Database db;
  Vt(this.db);

  static Future<Vt> ac({DatabaseFactory? fabrika, String? yol}) async {
    final f = fabrika ?? databaseFactory;
    final dosya = yol ?? p.join(await f.getDatabasesPath(), 'bebegim.db');
    final db = await f.openDatabase(
      dosya,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (d, _) async {
          await d.execute('CREATE TABLE kayit(id TEXT PRIMARY KEY, tur TEXT NOT NULL, veri TEXT NOT NULL, '
              'guncel INTEGER NOT NULL, silindi INTEGER NOT NULL DEFAULT 0, kirli INTEGER NOT NULL DEFAULT 1, yapan TEXT)');
          await d.execute('CREATE INDEX kayit_tur ON kayit(tur)');
          await d.execute('CREATE INDEX kayit_kirli ON kayit(kirli)');
          await d.execute('CREATE TABLE foto(id TEXT PRIMARY KEY, islem TEXT NOT NULL)');
        },
      ),
    );
    return Vt(db);
  }

  Future<List<Kayit>> hepsi() async => (await db.query('kayit', where: 'silindi = 0')).map(Kayit.satirdan).toList();
  Future<List<Kayit>> kirliler() async => (await db.query('kayit', where: 'kirli = 1', limit: 400)).map(Kayit.satirdan).toList();

  Future<Kayit?> bul(String id) async {
    final r = await db.query('kayit', where: 'id = ?', whereArgs: [id]);
    return r.isEmpty ? null : Kayit.satirdan(r.first);
  }

  Future<void> yaz(Iterable<Kayit> k) async {
    final b = db.batch();
    for (final x in k) {
      b.insert('kayit', x.satir(), conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await b.commit(noResult: true);
  }

  /// Gönderim sırasında yeniden değişen kayıt kirli kalır.
  Future<void> temizle(Iterable<Kayit> k) async {
    final b = db.batch();
    for (final x in k) {
      b.update('kayit', {'kirli': 0}, where: 'id = ? AND guncel = ?', whereArgs: [x.id, x.guncel]);
    }
    await b.commit(noResult: true);
  }

  Future<void> hepsiniKirlet() => db.update('kayit', {'kirli': 1});
  Future<void> bosalt() async {
    await db.delete('kayit');
    await db.delete('foto');
  }

  Future<void> fotoIslem(String id, String islem) =>
      db.insert('foto', {'id': id, 'islem': islem}, conflictAlgorithm: ConflictAlgorithm.replace);
  Future<Map<String, String>> fotoIslemler() async =>
      {for (final r in await db.query('foto')) r['id'] as String: r['islem'] as String};
  Future<void> fotoBitti(String id) => db.delete('foto', where: 'id = ?', whereArgs: [id]);
}
