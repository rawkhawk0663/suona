import 'dart:typed_data';

import 'package:flutter_soloud/flutter_soloud.dart';

import '../../app/error_log.dart';
import '../audio/sounds.dart';
import 'band.dart';

/// Spielt die Tonspur einer Rhythmus-Runde und liefert eine genaue Uhr.
///
/// Die Uhr ist eine Stoppuhr, die laufend an die Abspielstelle der Tonspur
/// angeglichen wird (die meldet sich nur in Schritten des Tonpuffers). So
/// laufen Notenband und Musik zusammen, ohne zu ruckeln.
class RhythmPlayer {
  AudioSource? _track;
  AudioSource? _tap;
  SoundHandle? _handle;
  final _watch = Stopwatch();
  double _shift = 0;
  bool _synced = false;
  bool _silent = false;

  /// Kein Ton (ausgeschaltet oder Fehler): nur die Uhr läuft.
  bool get silent => _silent;

  /// Tonspur laden. Ohne Ton (ausgeschaltet oder Fehler) läuft nur die Uhr.
  Future<void> load(Float32List track, {required bool sound}) async {
    _silent = !sound || !await Sounds.instance.ready();
    if (_silent) return;
    try {
      final stamp = DateTime.now().microsecondsSinceEpoch;
      _track = await SoLoud.instance.loadMem('rhythmus-$stamp.wav', Sounds.wavFromSamples(track));
      _tap ??= await SoLoud.instance.loadMem('rhythmus-tipp-$stamp.wav', Sounds.wavFromSamples(tapSample()));
    } catch (e, st) {
      ErrorLog.record(e, st, where: 'Rhythmus laden');
      _silent = true;
    }
  }

  void start() {
    _shift = 0;
    _synced = false;
    if (!_silent && _track != null) {
      try {
        _handle = SoLoud.instance.play(_track!);
      } catch (e, st) {
        ErrorLog.record(e, st, where: 'Rhythmus abspielen');
      }
    }
    _watch
      ..reset()
      ..start();
  }

  /// Sekunden ab dem Anfang der Tonspur.
  double get time {
    final raw = _watch.elapsedMicroseconds / 1e6;
    final h = _handle;
    if (h == null) return raw;
    try {
      if (SoLoud.instance.getIsValidVoiceHandle(h)) {
        final pos = SoLoud.instance.getPosition(h).inMicroseconds / 1e6;
        final diff = pos - raw;
        if (!_synced || (diff - _shift).abs() > .08) {
          _shift = diff;
          _synced = true;
        } else {
          _shift += (diff - _shift) * .03;
        }
      }
    } catch (_) {}
    return raw + _shift;
  }

  /// Klang eines Tippers.
  void tapSound() {
    final t = _tap;
    if (t == null) return;
    try {
      SoLoud.instance.play(t, volume: .5);
    } catch (_) {}
  }

  Future<void> dispose() async {
    _watch.stop();
    try {
      final h = _handle;
      if (h != null && SoLoud.instance.getIsValidVoiceHandle(h)) await SoLoud.instance.stop(h);
      if (_track != null) await SoLoud.instance.disposeSource(_track!);
      if (_tap != null) await SoLoud.instance.disposeSource(_tap!);
    } catch (_) {}
    _handle = null;
    _track = null;
    _tap = null;
  }
}
