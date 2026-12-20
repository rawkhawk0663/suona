import 'dart:math';
import 'dart:typed_data';

import '../audio/sounds.dart';
import 'rhythm.dart';

/// Die Band für eine Rhythmus-Runde: Schlagzeug, Bass und Gitarren-Akkorde,
/// alles im Gerät erzeugt und zu *einer* Tonspur gemischt. So bleibt die
/// Begleitung auf das Sample genau im Takt.
///
/// Läuft rein rechnerisch (kein Flutter), damit es in einem Hintergrund-Isolate
/// rechnen kann ([BandSpec] enthält nur einfache Werte).
class BandSpec {
  const BandSpec({
    required this.beat,
    required this.countIn,
    required this.length,
    required this.groove,
    required this.bars,
    required this.help,
  });

  factory BandSpec.of(RhythmRound r, {required bool help}) => BandSpec(
    beat: r.beat,
    countIn: r.countIn,
    length: r.length,
    groove: r.groove.name,
    help: help,
    bars: [
      for (final b in r.bars)
        BandBar(
          start: b.start,
          chord: b.chord,
          call: b.kind == BarKind.call,
          onsets: [for (final it in b.items) if (!it.glyph.isRest) it.beat],
        ),
    ],
  );

  final double beat;
  final double countIn;
  final double length;
  final String groove;
  final List<BandBar> bars;

  /// Den Rhythmus leise mitspielen (Hilfe zum Lernen).
  final bool help;
}

class BandBar {
  const BandBar({required this.start, required this.chord, required this.call, required this.onsets});
  final double start;
  final int chord;

  /// Vorspiel-Takt beim Nachklatschen: Band leiser, Rhythmus laut.
  final bool call;

  /// Anschläge des Rhythmus (Schläge ab Taktbeginn).
  final List<double> onsets;
}

const _rate = 44100;

/// Akkorde der erfundenen Folge C–G–Am–F (Gitarrengriffe, klingende MIDI-Töne)
/// und die Basstöne dazu.
const _chords = [
  [48, 52, 55, 60, 64],
  [43, 47, 50, 55, 59, 67],
  [45, 52, 57, 60, 64],
  [41, 48, 53, 57, 60, 65],
];
const _bass = [36, 31, 33, 29];

double _hz(int midi) => 440.0 * pow(2, (midi - 69) / 12.0);

/// Die ganze Tonspur einer Runde (mono, 44,1 kHz, Werte −1 … 1).
Float32List renderBand(BandSpec s) {
  final out = Float32List((s.length * _rate).ceil());
  final kit = _Kit();
  final groove = s.groove;

  void put(Float32List sample, double t, double gain, {int? maxLen}) {
    final start = (t * _rate).round();
    final n = min(sample.length, maxLen ?? sample.length);
    for (var i = 0; i < n; i++) {
      final k = start + i;
      if (k < 0) continue;
      if (k >= out.length) break;
      // Kurzes Ausblenden, wenn abgeschnitten wird.
      final fade = maxLen != null && i > n - 400 ? (n - i) / 400 : 1.0;
      out[k] += sample[i] * gain * fade;
    }
  }

  // Einzählen: vier Klicks, der erste höher.
  for (var b = 0; b < 4; b++) {
    put(b == 0 ? kit.clickHigh : kit.click, s.countIn + b * s.beat, .7);
  }

  final strums = [for (final c in _chords) Sounds.strumSamples(c, seconds: 2.4)];
  for (final bar in s.bars) {
    final v = bar.call ? .55 : 1.0;
    double at(double beat) => bar.start + beat * s.beat;
    final bassHz = _hz(_bass[bar.chord % 4]);
    final strum = strums[bar.chord % 4];
    switch (groove) {
      case 'pop':
        for (var i = 0; i < 8; i++) {
          put(kit.hat, at(i / 2), (i.isOdd ? .25 : .38) * v);
        }
        for (final b in [0.0, 1.5, 2.0]) {
          put(kit.kick, at(b), .9 * v);
        }
        for (final b in [1.0, 3.0]) {
          put(kit.snare, at(b), .55 * v);
        }
        for (final (b, d, oct) in [(0.0, 1.4, 1.0), (1.5, .45, 1.0), (2.0, .9, 1.0), (3.0, .9, 2.0)]) {
          put(_bassNote(bassHz * oct, d * s.beat), at(b), .55 * v);
        }
        put(strum, at(0), .42 * v, maxLen: (s.beat * 2 * _rate).round());
        put(strum, at(2), .34 * v, maxLen: (s.beat * 2 * _rate).round());
      case 'reggae':
        for (var i = 0; i < 8; i++) {
          put(kit.hat, at(i / 2), .2 * v);
        }
        put(kit.kick, at(2), .9 * v);
        put(kit.rim, at(2), .5 * v);
        put(kit.rim, at(3.5), .25 * v);
        for (final b in [.5, 1.5, 2.5, 3.5]) {
          put(strum, at(b), .5 * v, maxLen: (s.beat * .3 * _rate).round());
        }
        for (final (b, d) in [(0.0, .9), (1.5, .45), (2.5, .4), (3.0, .9)]) {
          put(_bassNote(bassHz, d * s.beat), at(b), .6 * v);
        }
      default: // rock
        for (var i = 0; i < 8; i++) {
          put(kit.hat, at(i / 2), (i.isOdd ? .22 : .36) * v);
        }
        for (final b in [0.0, 2.0, 2.5]) {
          put(kit.kick, at(b), .9 * v);
        }
        for (final b in [1.0, 3.0]) {
          put(kit.snare, at(b), .6 * v);
        }
        for (var i = 0; i < 8; i++) {
          put(_bassNote(bassHz, .45 * s.beat), at(i / 2), .5 * v);
        }
        for (final b in [0.0, 2.0]) {
          put(strum, at(b), .4 * v, maxLen: (s.beat * 1.6 * _rate).round());
        }
    }
    // Der Rhythmus selbst: laut beim Vorspielen, leise als Hilfe.
    if (bar.call || s.help) {
      for (final o in bar.onsets) {
        put(kit.block, at(o), bar.call ? .75 : .3);
      }
    }
  }

  // Lautstärke angleichen, Spitzen weich begrenzen.
  var peak = 0.0;
  for (final x in out) {
    peak = max(peak, x.abs());
  }
  final k = peak > 0 ? .9 / peak : 1.0;
  for (var i = 0; i < out.length; i++) {
    final x = out[i] * k;
    out[i] = x / (1 + .15 * x.abs());
  }
  return out;
}

/// Kurzer Klick zum Einstimmen: [count] Klicks im Abstand [beat] ab [start].
Float32List renderClicks({required double start, required double beat, required int count, int accentEvery = 4}) {
  final kit = _Kit();
  final out = Float32List(((start + count * beat + .5) * _rate).ceil());
  for (var i = 0; i < count; i++) {
    final s = i % accentEvery == 0 ? kit.clickHigh : kit.click;
    final p = ((start + i * beat) * _rate).round();
    for (var j = 0; j < s.length && p + j < out.length; j++) {
      out[p + j] += s[j] * .8;
    }
  }
  return out;
}

/// Klang eines Tippers (Holzblock), kurz und trocken.
Float32List tapSample() => _Kit().tap;

// ---------- Instrumente ----------

class _Kit {
  final _rnd = Random(7);
  late final kick = _kick();
  late final snare = _snare();
  late final hat = _hat();
  late final rim = _rim();
  late final click = _sine(1320, .05);
  late final clickHigh = _sine(1760, .05);
  late final block = _block(1100);
  late final tap = _block(760);

  double _noise() => _rnd.nextDouble() * 2 - 1;

  Float32List _kick() {
    final n = (.32 * _rate).round();
    final out = Float32List(n);
    var phase = 0.0;
    for (var i = 0; i < n; i++) {
      final t = i / _rate;
      final f = 45 + 105 * exp(-t / .035);
      phase += 2 * pi * f / _rate;
      out[i] = sin(phase) * exp(-t / .11) * min(1.0, i / 30);
    }
    return out;
  }

  Float32List _snare() {
    final n = (.2 * _rate).round();
    final out = Float32List(n);
    final bp = _Bandpass(1900, .8);
    for (var i = 0; i < n; i++) {
      final t = i / _rate;
      out[i] = bp.run(_noise()) * 1.6 * exp(-t / .05) + .5 * sin(2 * pi * 190 * t) * exp(-t / .03);
    }
    return out;
  }

  Float32List _hat() {
    final n = (.05 * _rate).round();
    final out = Float32List(n);
    var prevIn = 0.0, prevOut = 0.0;
    for (var i = 0; i < n; i++) {
      final x = _noise();
      // Hochpass: nur das Zischen bleibt.
      prevOut = .86 * (prevOut + x - prevIn);
      prevIn = x;
      out[i] = prevOut * exp(-i / _rate / .012);
    }
    return out;
  }

  Float32List _rim() {
    final n = (.06 * _rate).round();
    final out = Float32List(n);
    final bp = _Bandpass(3200, 3);
    for (var i = 0; i < n; i++) {
      out[i] = bp.run(_noise()) * 3 * exp(-i / _rate / .015);
    }
    return out;
  }

  Float32List _sine(double f, double dur) {
    final n = (dur * _rate).round();
    final out = Float32List(n);
    for (var i = 0; i < n; i++) {
      final t = i / _rate;
      out[i] = sin(2 * pi * f * t) * exp(-t / (dur / 4)) * min(1.0, i / 20);
    }
    return out;
  }

  Float32List _block(double f) {
    final n = (.12 * _rate).round();
    final out = Float32List(n);
    for (var i = 0; i < n; i++) {
      final t = i / _rate;
      final tri = 2 / pi * asin(sin(2 * pi * f * t));
      out[i] = (.8 * tri + .45 * sin(2 * pi * f * 1.52 * t)) * exp(-t / .022) * min(1.0, i / 15);
    }
    return out;
  }
}

/// Bassnote: weiches Dreieck mit etwas Säge, tiefpassgefiltert.
Float32List _bassNote(double f, double dur) {
  final n = (dur * _rate).round();
  final out = Float32List(n);
  var lp = 0.0;
  const a = .07; // Tiefpass um 500 Hz
  for (var i = 0; i < n; i++) {
    final t = i / _rate;
    final ph = (f * t) % 1.0;
    final tri = 4 * (ph < .5 ? ph : 1 - ph) - 1;
    final saw = 2 * ph - 1;
    lp += a * ((tri + .35 * saw) - lp);
    final attack = min(1.0, i / (.01 * _rate));
    final release = min(1.0, (n - i) / (.05 * _rate));
    out[i] = lp * 1.6 * attack * release;
  }
  return out;
}

/// Bandpass (RBJ-Biquad).
class _Bandpass {
  _Bandpass(double f, double q) {
    final w = 2 * pi * f / _rate, alpha = sin(w) / (2 * q), a0 = 1 + alpha;
    _b0 = alpha / a0;
    _b2 = -alpha / a0;
    _a1 = -2 * cos(w) / a0;
    _a2 = (1 - alpha) / a0;
  }
  late final double _b0, _b2, _a1, _a2;
  double _x1 = 0, _x2 = 0, _y1 = 0, _y2 = 0;

  double run(double x) {
    final y = _b0 * x + _b2 * _x2 - _a1 * _y1 - _a2 * _y2;
    _x2 = _x1;
    _x1 = x;
    _y2 = _y1;
    _y1 = y;
    return y;
  }
}
