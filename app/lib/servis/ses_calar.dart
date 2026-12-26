import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import '../veri/sabitler.dart';
import 'icerik.dart';
import 'io.dart';

class SesDurum {
  final SesOge? oge;
  final bool caliyor;
  final double? indirme;
  final Duration? kalan;
  final String? hata;

  /// Sırayla çalarken (kaçıncı, kaç parça).
  final (int, int)? sira;
  const SesDurum({this.oge, this.caliyor = false, this.indirme, this.kalan, this.hata, this.sira});
}

final sesProvider = NotifierProvider<SesCalar, SesDurum>(SesCalar.new);

/// Ekran kapalıyken de çalar; uyku zamanlayıcısı sonunda sesi yavaşça kısar.
/// Tek parça kendini yineler; liste verilirse parçalar sırayla çalar ve başa döner.
class SesCalar extends Notifier<SesDurum> {
  AudioPlayer? _p;
  Timer? _z;
  DateTime? _bitis;
  int _istek = 0;
  List<SesOge> _liste = const [];
  int _i = 0;
  bool _gecis = false;

  @override
  SesDurum build() {
    ref.onDispose(() {
      _z?.cancel();
      _p?.dispose();
    });
    return const SesDurum();
  }

  (int, int)? get _sira => _liste.length > 1 ? (_i + 1, _liste.length) : null;

  AudioPlayer get _calar {
    if (_p != null) return _p!;
    final p = AudioPlayer();
    p.playerStateStream.listen((s) {
      if (s.processingState == ProcessingState.completed && _liste.length > 1 && state.indirme == null && state.oge != null) {
        unawaited(sonraki());
        return;
      }
      final c = s.playing && s.processingState != ProcessingState.completed && s.processingState != ProcessingState.idle;
      if (c != state.caliyor) state = SesDurum(oge: state.oge, caliyor: c, kalan: state.kalan, indirme: state.indirme, sira: _sira);
    }, onError: (_) {});
    return _p = p;
  }

  Future<void> cal(SesOge o) async {
    if (state.oge?.id == o.id && state.indirme == null && state.hata == null) return state.caliyor ? duraklat() : devam();
    _liste = const [];
    await _ac(o);
  }

  /// Listeyi baştan ya da karışık çalar.
  Future<void> sirayla(List<SesOge> l, {bool karisik = false}) async {
    if (l.isEmpty) return;
    _liste = [...l];
    if (karisik) _liste.shuffle(Random());
    _i = 0;
    await _ac(_liste.first);
  }

  Future<void> sonraki() async {
    if (_liste.length < 2 || _gecis) return;
    _gecis = true;
    try {
      _i = (_i + 1) % _liste.length;
      await _ac(_liste[_i]);
    } finally {
      _gecis = false;
    }
  }

  Future<void> _ac(SesOge o) async {
    final n = ++_istek;
    state = SesDurum(oge: o, kalan: state.kalan, indirme: o.gomulu || o.yol.isNotEmpty ? null : 0, sira: _sira);
    try {
      final tag = MediaItem(id: o.id, title: o.ad, album: 'Bebeğim ve Biz', artist: 'Ninniler');
      final AudioSource kaynak;
      if (o.yol.isNotEmpty) {
        if (!await File(o.yol).exists()) throw const FileSystemException('Kayıt yok');
        kaynak = await dosyaSesi(File(o.yol), tag);
      } else if (o.gomulu) {
        kaynak = await paketSesi('assets/ses/${o.id}.m4a', tag);
      } else {
        final f = await ref.read(medyaProvider).indir(o.id, 'm4a', '$icerikAdresi/ses/${o.id}.m4a', (x) {
          if (n == _istek) state = SesDurum(oge: o, kalan: state.kalan, indirme: x, sira: _sira);
        });
        if (n != _istek) return;
        kaynak = await dosyaSesi(f, tag);
      }
      calanYaz(o.ad);
      await _calar.setAudioSource(kaynak);
      await _calar.setLoopMode(_liste.length > 1 ? LoopMode.off : LoopMode.one);
      await _calar.setVolume(1);
      if (n != _istek) return;
      state = SesDurum(oge: o, caliyor: true, kalan: state.kalan, sira: _sira);
      unawaited(_calar.play());
    } catch (e) {
      if (n != _istek) return;
      // Listede internet kesilirse telefonda hazır olan bir sonraki parçaya geçilir.
      if (_liste.length > 1) {
        for (var k = 1; k < _liste.length; k++) {
          final j = (_i + k) % _liste.length, s = _liste[j];
          if (s.gomulu || s.yol.isNotEmpty || ref.read(medyaProvider).indi(s.id, 'm4a')) {
            _i = j;
            return _ac(s);
          }
        }
      }
      state = SesDurum(oge: o, kalan: state.kalan, sira: _sira, hata: o.yol.isNotEmpty ? 'Bu kayıt açılamadı.' : 'Bu ses açılamadı. İnternet bağlantınızı kontrol edin.');
    }
  }

  Future<void> duraklat() => _calar.pause();
  Future<void> devam() async => unawaited(_calar.play());

  Future<void> kapat() async {
    _istek++;
    _z?.cancel();
    _bitis = null;
    _liste = const [];
    await _p?.stop();
    state = const SesDurum();
  }

  void zamanla(Duration? d) {
    _z?.cancel();
    _p?.setVolume(1);
    if (d == null) {
      _bitis = null;
      state = SesDurum(oge: state.oge, caliyor: state.caliyor, sira: _sira);
      return;
    }
    _bitis = DateTime.now().add(d);
    state = SesDurum(oge: state.oge, caliyor: state.caliyor, kalan: d, sira: _sira);
    _z = Timer.periodic(const Duration(seconds: 1), (_) {
      final k = _bitis!.difference(DateTime.now());
      if (k.inMilliseconds <= 0) {
        kapat();
        return;
      }
      if (k.inSeconds < 30) _p?.setVolume(k.inMilliseconds / 30000);
      state = SesDurum(oge: state.oge, caliyor: state.caliyor, kalan: k, indirme: state.indirme, hata: state.hata, sira: _sira);
    });
  }
}
