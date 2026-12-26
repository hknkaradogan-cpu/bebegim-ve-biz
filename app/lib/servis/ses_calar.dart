import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import '../veri/sabitler.dart';
import 'icerik.dart';

class SesDurum {
  final SesOge? oge;
  final bool caliyor;
  final double? indirme;
  final Duration? kalan;
  final String? hata;
  const SesDurum({this.oge, this.caliyor = false, this.indirme, this.kalan, this.hata});
}

final sesProvider = NotifierProvider<SesCalar, SesDurum>(SesCalar.new);

/// Ekran kapalıyken de çalar; uyku zamanlayıcısı sonunda sesi yavaşça kısar.
class SesCalar extends Notifier<SesDurum> {
  AudioPlayer? _p;
  Timer? _z;
  DateTime? _bitis;
  int _istek = 0;

  @override
  SesDurum build() {
    ref.onDispose(() {
      _z?.cancel();
      _p?.dispose();
    });
    return const SesDurum();
  }

  AudioPlayer get _calar {
    if (_p != null) return _p!;
    final p = AudioPlayer();
    p.playerStateStream.listen((s) {
      final c = s.playing && s.processingState != ProcessingState.completed && s.processingState != ProcessingState.idle;
      if (c != state.caliyor) state = SesDurum(oge: state.oge, caliyor: c, kalan: state.kalan, indirme: state.indirme);
    }, onError: (_) {});
    return _p = p;
  }

  Future<void> cal(SesOge o) async {
    if (state.oge?.id == o.id && state.indirme == null && state.hata == null) return state.caliyor ? duraklat() : devam();
    final n = ++_istek;
    state = SesDurum(oge: o, kalan: state.kalan, indirme: o.gomulu ? null : 0);
    try {
      final tag = MediaItem(id: o.id, title: o.ad, album: 'Bebeğim ve Biz', artist: 'Ninniler');
      final AudioSource kaynak;
      if (o.gomulu) {
        kaynak = AudioSource.asset('assets/ses/${o.id}.m4a', tag: tag);
      } else {
        final f = await ref.read(medyaProvider).indir(o.id, 'm4a', '$icerikAdresi/ses/${o.id}.m4a', (x) {
          if (n == _istek) state = SesDurum(oge: o, kalan: state.kalan, indirme: x);
        });
        if (n != _istek) return;
        kaynak = AudioSource.file(f.path, tag: tag);
      }
      await _calar.setAudioSource(kaynak);
      await _calar.setLoopMode(LoopMode.one);
      await _calar.setVolume(1);
      if (n != _istek) return;
      state = SesDurum(oge: o, caliyor: true, kalan: state.kalan);
      unawaited(_calar.play());
    } catch (e) {
      if (n == _istek) state = SesDurum(oge: o, kalan: state.kalan, hata: 'Bu ses açılamadı. İnternet bağlantınızı kontrol edin.');
    }
  }

  Future<void> duraklat() => _calar.pause();
  Future<void> devam() async => unawaited(_calar.play());

  Future<void> kapat() async {
    _istek++;
    _z?.cancel();
    _bitis = null;
    await _p?.stop();
    state = const SesDurum();
  }

  void zamanla(Duration? d) {
    _z?.cancel();
    _p?.setVolume(1);
    if (d == null) {
      _bitis = null;
      state = SesDurum(oge: state.oge, caliyor: state.caliyor);
      return;
    }
    _bitis = DateTime.now().add(d);
    state = SesDurum(oge: state.oge, caliyor: state.caliyor, kalan: d);
    _z = Timer.periodic(const Duration(seconds: 1), (_) {
      final k = _bitis!.difference(DateTime.now());
      if (k.inMilliseconds <= 0) {
        kapat();
        return;
      }
      if (k.inSeconds < 30) _p?.setVolume(k.inMilliseconds / 30000);
      state = SesDurum(oge: state.oge, caliyor: state.caliyor, kalan: k, indirme: state.indirme, hata: state.hata);
    });
  }
}
