import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../veri/depo.dart';
import '../veri/kayit.dart';
import '../veri/vt.dart';
import 'bildirim.dart';
import 'foto.dart';
import 'icerik.dart';
import 'itme.dart';

class BulutDurum {
  final bool hazir, girisli, dogrulandi, yonetici, esitleniyor;
  final String eposta, aileId;
  final int uye, bekleyen;
  final DateTime? son;
  final String? hata;
  const BulutDurum({
    this.hazir = false,
    this.girisli = false,
    this.dogrulandi = false,
    this.yonetici = false,
    this.esitleniyor = false,
    this.eposta = '',
    this.aileId = '',
    this.uye = 0,
    this.bekleyen = 0,
    this.son,
    this.hata,
  });

  BulutDurum kopya({bool? hazir, bool? girisli, bool? dogrulandi, bool? yonetici, bool? esitleniyor, String? eposta, String? aileId, int? uye, int? bekleyen, DateTime? son, String? hata, bool hataSil = false}) => BulutDurum(
        hazir: hazir ?? this.hazir,
        girisli: girisli ?? this.girisli,
        dogrulandi: dogrulandi ?? this.dogrulandi,
        yonetici: yonetici ?? this.yonetici,
        esitleniyor: esitleniyor ?? this.esitleniyor,
        eposta: eposta ?? this.eposta,
        aileId: aileId ?? this.aileId,
        uye: uye ?? this.uye,
        bekleyen: bekleyen ?? this.bekleyen,
        son: son ?? this.son,
        hata: hataSil ? null : (hata ?? this.hata),
      );
}

final bulutProvider = NotifierProvider<Bulut, BulutDurum>(Bulut.new);

String hataMetni(Object e) {
  final kod = e is FirebaseException ? e.code : '';
  return switch (kod) {
    'invalid-email' => 'E-posta adresi geçerli değil.',
    'email-already-in-use' => 'Bu e-postayla zaten bir hesap var. “Giriş yap” seçeneğini kullanın.',
    'weak-password' => 'Şifre en az 6 karakter olmalı.',
    'user-not-found' || 'wrong-password' || 'invalid-credential' || 'invalid-login-credentials' => 'E-posta ya da şifre hatalı.',
    'too-many-requests' => 'Çok fazla deneme yapıldı. Biraz bekleyip yeniden deneyin.',
    'network-request-failed' || 'unavailable' => 'İnternet bağlantısı yok.',
    'requires-recent-login' => 'Güvenlik için çıkış yapıp yeniden giriş yapın, sonra tekrar deneyin.',
    'permission-denied' => 'Bu işlem için izin yok ya da davet kodunun süresi dolmuş.',
    _ => e is BulutHatasi ? e.metin : 'İşlem tamamlanamadı. Lütfen yeniden deneyin.',
  };
}

class BulutHatasi implements Exception {
  final String metin;
  const BulutHatasi(this.metin);
}

/// Aile verisi `families/{aile}` altında durur; güvenlik kuralları yalnızca iki üyeye izin verir.
class Bulut extends Notifier<BulutDurum> {
  FirebaseFirestore get _f => FirebaseFirestore.instance;
  FirebaseAuth get _a => FirebaseAuth.instance;
  Depo get _depo => ref.read(depoProvider.notifier);
  Vt get _vt => ref.read(vtProvider);
  StreamSubscription? _kayitAkisi, _aileAkisi, _authAkisi;
  Timer? _bekle;
  bool _calisiyor = false, _tekrar = false;

  @override
  BulutDurum build() {
    ref.onDispose(() {
      _bekle?.cancel();
      _authAkisi?.cancel();
      _kayitAkisi?.cancel();
      _aileAkisi?.cancel();
    });
    return const BulutDurum();
  }

  void baslat() {
    _f.settings = const Settings(persistenceEnabled: false);
    _depo.degisti = () {
      ref.read(bildirimProvider).planla();
      esitle();
    };
    state = state.kopya(hazir: true);
    _authAkisi?.cancel();
    _authAkisi = _a.authStateChanges().listen((u) async {
      if (!ref.mounted) return;
      if (u == null) {
        await _durdur();
        state = const BulutDurum(hazir: true);
        return;
      }
      state = state.kopya(girisli: true, eposta: u.email ?? '', dogrulandi: u.emailVerified, aileId: _depo.ayar.getString('aileId') ?? '');
      if (state.aileId.isNotEmpty) _dinle();
      try {
        await _aileyiBul();
        await _yoneticiMi();
      } catch (e) {
        debugPrint('Aile bilgisi alınamadı: $e');
      }
    });
  }

  DocumentReference<Map<String, dynamic>> get _aile => _f.collection('families').doc(state.aileId);

  Future<void> _aileyiBul() async {
    final u = _a.currentUser;
    if (u == null) return;
    final d = await _f.collection('users').doc(u.uid).get();
    final id = (d.data()?['familyId'] ?? '').toString();
    if (id.isNotEmpty && id != state.aileId) await _aileAyarla(id);
  }

  Future<void> _aileAyarla(String id) async {
    await _depo.ayar.setString('aileId', id);
    await _depo.ayar.remove('sonEsitleme');
    state = state.kopya(aileId: id);
    _dinle();
  }

  Future<void> _yoneticiMi() async {
    final u = _a.currentUser;
    if (u == null || !u.emailVerified || u.email == null) return;
    try {
      state = state.kopya(yonetici: (await _f.collection('admins').doc(u.email).get()).exists);
    } catch (_) {}
  }

  // ---------------------------------------------------------------- hesap
  Future<void> kayitOl(String e, String s) async {
    final c = await _a.createUserWithEmailAndPassword(email: e.trim(), password: s);
    try {
      await _a.setLanguageCode('tr');
      await c.user?.sendEmailVerification();
    } catch (_) {}
  }

  /// Giriş yapar ve varsa aileyi bağlar. Aile bulunduysa true döner.
  Future<bool> girisYap(String e, String s) async {
    await _a.signInWithEmailAndPassword(email: e.trim(), password: s);
    final d = await _f.collection('users').doc(_a.currentUser!.uid).get();
    final id = (d.data()?['familyId'] ?? '').toString();
    if (id.isEmpty) return false;
    state = state.kopya(girisli: true, eposta: _a.currentUser!.email);
    await _aileyeGec(id, kendim: true, bosalt: _depo.kurulu && (_depo.ayar.getString('aileId') ?? '') != id);
    return true;
  }

  Future<void> sifreSifirla(String e) async {
    await _a.setLanguageCode('tr');
    await _a.sendPasswordResetEmail(email: e.trim());
  }

  Future<void> dogrulamaGonder() async {
    await _a.setLanguageCode('tr');
    await _a.currentUser?.sendEmailVerification();
  }

  Future<void> dogrulamaYenile() async {
    await _a.currentUser?.reload();
    await _a.currentUser?.getIdToken(true);
    state = state.kopya(dogrulandi: _a.currentUser?.emailVerified ?? false);
    await _yoneticiMi();
  }

  /// Çıkışta veriler telefonda kalır, eşitleme durur.
  Future<void> cikis() async {
    await ref.read(itmeProvider).webKapat();
    await _hemenGonder();
    await _durdur();
    await _depo.ayar.remove('aileId');
    await _depo.ayar.remove('sonEsitleme');
    await _vt.hepsiniKirlet();
    unawaited(ref.read(itmeProvider).planla());
    await _a.signOut();
  }

  // ---------------------------------------------------------------- aile
  Future<void> aileKur() async {
    final u = _a.currentUser;
    if (u == null) throw const BulutHatasi('Önce giriş yapın.');
    final d = _f.collection('families').doc();
    await d.set({'members': [u.uid], 'createdAt': FieldValue.serverTimestamp()});
    await _f.collection('users').doc(u.uid).set({'familyId': d.id});
    await _vt.hepsiniKirlet();
    for (final id in _fotoIdleri()) {
      if (ref.read(fotoProvider).dosya(id).existsSync()) await _vt.fotoIslem(id, 'gonder');
    }
    await _aileAyarla(d.id);
  }

  Iterable<String> _fotoIdleri() sync* {
    for (final t in const ['profil', 'uye', 'ani', 'belge', 'olcum']) {
      for (final k in _depo.liste(t)) {
        final f = k.metin('foto');
        if (f.isNotEmpty) yield f;
      }
    }
  }

  Future<String> davetOlustur() async {
    if (state.uye >= 2) throw const BulutHatasi('Ailenizde zaten iki ebeveyn var.');
    await _hemenGonder();
    const h = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random.secure();
    final kod = [for (var i = 0; i < 8; i++) h[r.nextInt(h.length)]].join();
    await _f.collection('invites').doc(kod).set({
      'familyId': state.aileId,
      'createdBy': _a.currentUser!.uid,
      'expiresAt': Timestamp.fromDate(DateTime.now().add(const Duration(hours: 24))),
    });
    return kod;
  }

  /// Davet koduyla eşin ailesine katılır. Bu telefondaki deneme kayıtlarının yerini ailenin kayıtları alır.
  Future<void> katil(String kod) async {
    final u = _a.currentUser;
    if (u == null) throw const BulutHatasi('Önce giriş yapın.');
    final k = kod.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    if (k.length != 8) throw const BulutHatasi('Davet kodu 8 karakter olmalı.');
    final d = await _f.collection('invites').doc(k).get();
    if (!d.exists) throw const BulutHatasi('Bu davet kodu bulunamadı.');
    if ((d.data()!['expiresAt'] as Timestamp).toDate().isBefore(DateTime.now())) throw const BulutHatasi('Davet kodunun süresi dolmuş. Eşinizden yeni kod isteyin.');
    final id = d.data()!['familyId'] as String;
    await _f.collection('families').doc(id).update({'members': FieldValue.arrayUnion([u.uid]), 'inviteCode': k});
    await _f.collection('users').doc(u.uid).set({'familyId': id});
    await _aileyeGec(id, bosalt: true);
  }

  /// Ailenin kayıtlarını indirir ve bu telefondaki ebeveyni ailedeki yerine bağlar.
  Future<void> _aileyeGec(String id, {required bool bosalt, bool kendim = false}) async {
    final ben = _depo.ben;
    _depo.geciste = ben != null;
    try {
      if (bosalt) await _depo.bosalt();
      await _aileAyarla(id);
      await _ilkCekim();
      if (ben != null && _depo.ben == null) {
        final uyeler = _depo.liste('uye');
        final ayni = uyeler.where((u) => u.metin('rol') == ben.metin('rol')).firstOrNull;
        if (ayni != null && (kendim || uyeler.length > 1)) {
          await _depo.kimlikSec(ayni.id);
        } else {
          await _depo.kaydet('uye', ben.veri, id: ben.id);
        }
      }
    } finally {
      _depo.geciste = false;
      _depo.tazele();
    }
  }

  Future<void> aileden() async {
    final u = _a.currentUser!;
    final kayitlar = await _vt.hepsi();
    // Önce canlı dinleme ve bekleyen gönderimler durur; sonra ayrılınır.
    await _durdur();
    _bekle?.cancel();
    while (_calisiyor) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    // Güvenlik kuralları yalnızca kendimizi çıkarmaya, tek kaldıysak aileyi silmeye izin verir.
    // Eş aynı anda katılır ya da ayrılırsa kural reddeder; güncel listeyle bir kez daha denenir.
    for (var i = 0; ; i++) {
      final l = await _uyeler();
      if (l == null || !l.contains(u.uid)) break;
      try {
        if (l.length > 1) {
          await _aile.update({'members': [for (final x in l) if (x != u.uid) x]});
        } else {
          await _icerigiSil();
          await _aile.delete();
        }
        break;
      } on FirebaseException catch (e) {
        debugPrint('Aileden ayrılma ${i + 1}. deneme (${l.length} üye): ${e.code}');
        // İstek yinelenmişse ilki başarılı olmuştur; artık üye değilsek sorun yoktur.
        await Future<void>.delayed(Duration(milliseconds: 500 * (i + 1)));
        if (i == 2 && ((await _uyeler())?.contains(u.uid) ?? false)) rethrow;
        if (i == 2) break;
      }
    }
    await _f.collection('users').doc(u.uid).delete();
    await _depo.ayar.remove('aileId');
    await _depo.ayar.remove('sonEsitleme');
    unawaited(ref.read(itmeProvider).planla());
    if (kayitlar.isNotEmpty) await _vt.hepsiniKirlet();
    state = state.kopya(aileId: '', uye: 0);
  }

  /// Sunucudaki üye listesi; erişim yoksa null.
  Future<List<String>?> _uyeler() async {
    try {
      final d = await _aile.get(const GetOptions(source: Source.server));
      return d.exists ? List<String>.from(d.data()!['members']) : null;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') return null;
      rethrow;
    }
  }

  Future<void> _icerigiSil() async {
    for (final ad in const ['items', 'photos']) {
      while (true) {
        final s = await _aile.collection(ad).limit(ad == 'photos' ? 20 : 300).get();
        if (s.docs.isEmpty) break;
        final b = _f.batch();
        for (final d in s.docs) {
          b.delete(d.reference);
        }
        await b.commit();
      }
    }
  }

  /// Hesabı ve (tek üyeyse) buluttaki bütün aile verisini kalıcı olarak siler.
  Future<void> hesabiSil(String sifre) async {
    final u = _a.currentUser!;
    await u.reauthenticateWithCredential(EmailAuthProvider.credential(email: u.email!, password: sifre));
    await u.getIdToken(true);
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (state.aileId.isNotEmpty) await aileden();
    await u.delete();
  }

  // ---------------------------------------------------------------- eşitleme
  Future<void> _durdur() async {
    await _kayitAkisi?.cancel();
    await _aileAkisi?.cancel();
    _kayitAkisi = _aileAkisi = null;
  }

  int get _son => _depo.ayar.getInt('sonEsitleme') ?? 0;

  Query<Map<String, dynamic>> _sorgu() {
    // Saat farkı ve geç yazılan kayıtlar için 5 dakikalık örtüşme bırakılır.
    final bas = _son == 0 ? 0 : _son - 300000;
    return _aile.collection('items').where('g', isGreaterThan: Timestamp.fromMillisecondsSinceEpoch(bas)).orderBy('g');
  }

  Kayit? _oku(DocumentSnapshot<Map<String, dynamic>> d) {
    final v = d.data();
    if (v == null || v['tur'] == null) return null;
    return Kayit(id: d.id, tur: v['tur'], veri: Map<String, dynamic>.from(v['veri'] ?? {}), guncel: (v['guncel'] as num).toInt(), silindi: v['silindi'] == true, kirli: false, yapan: v['yapan'] ?? '');
  }

  Future<void> _isle(Iterable<DocumentSnapshot<Map<String, dynamic>>> docs, {bool haber = true}) async {
    final l = <Kayit>[];
    var enSon = _son;
    for (final d in docs) {
      if (d.metadata.hasPendingWrites) continue;
      final k = _oku(d);
      if (k == null) continue;
      l.add(k);
      final g = d.data()!['g'];
      if (g is Timestamp && g.millisecondsSinceEpoch > enSon) enSon = g.millisecondsSinceEpoch;
    }
    final eski = {for (final k in l) k.id: _depo.bul(k.tur, k.id)};
    final yeni = await _depo.uzaktanUygula(l);
    if (enSon > _son) await _depo.ayar.setInt('sonEsitleme', enSon);
    for (final k in yeni) {
      if (k.silindi && k.metin('foto').isNotEmpty) {
        final f = ref.read(fotoProvider).dosya(k.metin('foto'));
        if (await f.exists()) await f.delete();
      }
      if (haber) _haberVer(k, eski[k.id]);
    }
    if (yeni.isNotEmpty) ref.read(bildirimProvider).planla();
    state = state.kopya(son: DateTime.now(), hataSil: true);
    if (kIsWeb) unawaited(ref.read(itmeProvider).webHazirla());
  }

  String acikEkran = '';

  void _haberVer(Kayit k, Kayit? eski) {
    if (k.silindi || DateTime.now().millisecondsSinceEpoch - k.guncel > 12 * 3600000) return;
    final b = ref.read(bildirimProvider);
    if (k.tur == 'mesaj' && k.yapan != _depo.benId && eski == null && acikEkran != 'mesaj') {
      final m = k.metin('metin');
      b.goster(k, _depo.kimAdi(k.yapan), m.isEmpty ? 'Fotoğraf gönderdi' : m, 'mesaj');
    }
    if (k.tur == 'gorev' && k.metin('bitiren').isNotEmpty && k.metin('bitiren') != _depo.benId && eski?.evet('bitti') != true && k.evet('bitti')) {
      b.goster(k, 'Görev tamamlandı', '${_depo.kimAdi(k.metin('bitiren'))}: ${k.metin('ad')}', 'aile');
    }
    if (k.tur == 'gorev' && eski == null && k.yapan != _depo.benId && !k.evet('bitti')) {
      b.goster(k, 'Yeni görev', k.metin('ad'), 'aile');
    }
  }

  Future<void> _ilkCekim() async {
    final s = await _aile.collection('items').orderBy('g').get();
    await _isle(s.docs, haber: false);
  }

  void _dinle() {
    _kayitAkisi?.cancel();
    _aileAkisi?.cancel();
    _kayitAkisi = _sorgu().snapshots().listen(
      (s) => _isle(s.docChanges.where((c) => c.type != DocumentChangeType.removed).map((c) => c.doc)),
      onError: (Object e) => state = state.kopya(hata: hataMetni(e)),
    );
    _aileAkisi = _aile.snapshots().listen((d) => state = state.kopya(uye: (d.data()?['members'] as List?)?.length ?? 0), onError: (_) {});
    esitle();
  }

  void esitle() {
    _bekle?.cancel();
    _bekle = Timer(const Duration(milliseconds: 700), _gonder);
  }

  /// Bekleyen kayıtları beklemeden gönderir (çıkış ve davet öncesi). İnternet yoksa kayıtlar telefonda kalır.
  Future<void> _hemenGonder() async {
    _bekle?.cancel();
    try {
      final s = Stopwatch()..start();
      while (_calisiyor && s.elapsed.inSeconds < 15) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      await _gonder().timeout(const Duration(seconds: 15));
    } catch (_) {}
  }

  Future<void> _gonder() async {
    if (!state.girisli || state.aileId.isEmpty) return;
    if (_calisiyor) {
      _tekrar = true;
      return;
    }
    _calisiyor = true;
    state = state.kopya(esitleniyor: true);
    try {
      while (true) {
        final l = await _vt.kirliler();
        if (l.isEmpty) break;
        final b = _f.batch();
        for (final k in l) {
          b.set(_aile.collection('items').doc(k.id), {'tur': k.tur, 'veri': k.silindi ? {if (k.metin('foto').isNotEmpty) 'foto': k.metin('foto')} : k.veri, 'guncel': k.guncel, 'silindi': k.silindi, 'yapan': k.yapan, 'g': FieldValue.serverTimestamp()});
        }
        await b.commit().timeout(const Duration(seconds: 30));
        await _vt.temizle(l);
        unawaited(ref.read(itmeProvider).kayitlardan(l));
        if (l.length < 400) break;
      }
      final foto = await _vt.fotoIslemler();
      for (final e in foto.entries) {
        final d = _aile.collection('photos').doc(e.key);
        if (e.value == 'sil') {
          await d.delete().timeout(const Duration(seconds: 30));
        } else {
          final f = ref.read(fotoProvider).dosya(e.key);
          if (await f.exists()) await d.set({'b': Blob(await f.readAsBytes())}).timeout(const Duration(seconds: 60));
        }
        await _vt.fotoBitti(e.key);
      }
      state = state.kopya(esitleniyor: false, son: DateTime.now(), hataSil: true);
    } catch (e) {
      debugPrint('Eşitleme: $e');
      state = state.kopya(esitleniyor: false, hata: e is TimeoutException ? 'İnternet bekleniyor. Kayıtlar telefonda güvende.' : hataMetni(e));
      _bekle?.cancel();
      _bekle = Timer(const Duration(minutes: 1), _gonder);
    } finally {
      _calisiyor = false;
      if (_tekrar) {
        _tekrar = false;
        esitle();
      }
    }
  }

  Future<Uint8List?> fotoIndir(String id) async {
    if (!state.girisli || state.aileId.isEmpty) return null;
    try {
      final d = await _aile.collection('photos').doc(id).get().timeout(const Duration(seconds: 30));
      return (d.data()?['b'] as Blob?)?.bytes;
    } catch (_) {
      return null;
    }
  }

  // ---------------------------------------------------------------- içerik yönetimi
  Stream<List<VideoOge>> icerikler() {
    if (!state.girisli) return Stream.value(const []);
    return _f.collection('content').orderBy('eklendi', descending: true).limit(300).snapshots().map((s) => [for (final d in s.docs) VideoOge({...d.data(), 'id': d.id}, uzaktan: true)]);
  }

  Future<void> icerikKaydet(Map<String, dynamic> v, {String? id}) =>
      _f.collection('content').doc(id).set({...v, 'eklendi': FieldValue.serverTimestamp()}, SetOptions(merge: true));
  Future<void> icerikSil(String id) => _f.collection('content').doc(id).delete();
}
