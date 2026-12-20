import 'dart:math';

import '../../app/l10n.dart';
import '../game/difficulty.dart';
import '../game/rewards.dart';

/// Rhythmus (Paket 5, erster Teil): Noten laufen zu einer Linie, eine im
/// Gerät erzeugte Band spielt, das Kind tippt im Takt.
///
/// Alle Zeiten sind Sekunden ab dem Anfang der Tonspur ([RhythmRound]).

/// Was im Notenband gezeichnet wird.
enum RhythmGlyph {
  quarter,
  half,
  whole,
  dottedQuarter,

  /// Achtel mit Fähnchen (allein stehend).
  eighth,

  /// Achtel bzw. Sechzehntel mit Balken (gehören zu einer Gruppe).
  beamedEighth,
  beamedSixteenth,

  /// Triolen-Achtel: drei auf einen Schlag, mit Balken und kleiner „3“.
  tripletEighth,
  quarterRest,
  eighthRest;

  bool get isRest => this == quarterRest || this == eighthRest;
}

/// Ein Zeichen im Takt: Lage in Schlägen ab Taktbeginn.
class RhythmItem {
  const RhythmItem(this.beat, this.glyph, {this.beam});
  final double beat;
  final RhythmGlyph glyph;

  /// Zeichen mit gleichem Wert teilen einen Balken.
  final String? beam;

  RhythmItem at(double offset, String prefix) =>
      RhythmItem(beat + offset, glyph, beam: beam == null ? null : '$prefix$beam');
}

/// Ein Baustein von einem oder mehreren Schlägen.
class RhythmCell {
  const RhythmCell(this.beats, this.items);
  final double beats;
  final List<RhythmItem> items;

  static const quarter = RhythmCell(1, [RhythmItem(0, RhythmGlyph.quarter)]);
  static const quarterRest = RhythmCell(1, [RhythmItem(0, RhythmGlyph.quarterRest)]);
  static const half = RhythmCell(2, [RhythmItem(0, RhythmGlyph.half)]);
  static const whole = RhythmCell(4, [RhythmItem(0, RhythmGlyph.whole)]);
  static const eighths = RhythmCell(1, [
    RhythmItem(0, RhythmGlyph.beamedEighth, beam: 'a'),
    RhythmItem(.5, RhythmGlyph.beamedEighth, beam: 'a'),
  ]);
  static const dotted = RhythmCell(2, [
    RhythmItem(0, RhythmGlyph.dottedQuarter),
    RhythmItem(1.5, RhythmGlyph.eighth),
  ]);
  static const sixteenths = RhythmCell(1, [
    RhythmItem(0, RhythmGlyph.beamedSixteenth, beam: 's'),
    RhythmItem(.25, RhythmGlyph.beamedSixteenth, beam: 's'),
    RhythmItem(.5, RhythmGlyph.beamedSixteenth, beam: 's'),
    RhythmItem(.75, RhythmGlyph.beamedSixteenth, beam: 's'),
  ]);
  static const syncope = RhythmCell(2, [
    RhythmItem(0, RhythmGlyph.eighth),
    RhythmItem(.5, RhythmGlyph.quarter),
    RhythmItem(1.5, RhythmGlyph.eighth),
  ]);
  static const triplets = RhythmCell(1, [
    RhythmItem(0, RhythmGlyph.tripletEighth, beam: 't'),
    RhythmItem(1 / 3, RhythmGlyph.tripletEighth, beam: 't'),
    RhythmItem(2 / 3, RhythmGlyph.tripletEighth, beam: 't'),
  ]);
  static const offbeat = RhythmCell(1, [
    RhythmItem(0, RhythmGlyph.eighthRest),
    RhythmItem(.5, RhythmGlyph.eighth),
  ]);
}

/// Die sechs Rhythmus-Stufen. Jede bringt neue Bausteine dazu.
class RhythmLevel {
  const RhythmLevel._(this.index, this.weights);
  final int index;
  final Map<RhythmCell, double> weights;

  String get name => switch (index) {
    0 => tr('Viertel', 'Crotchets'),
    1 => tr('Halbe', 'Minims'),
    2 => tr('Achtel', 'Quavers'),
    3 => tr('Punktiert', 'Dotted'),
    4 => tr('Sechzehntel', 'Semiquavers'),
    _ => tr('Triolen', 'Triplets'),
  };

  String get help => switch (index) {
    0 => tr('Viertel und Viertelpausen', 'Crotchets and crotchet rests'),
    1 => tr('Dazu halbe und ganze Noten', 'Plus minims and semibreves'),
    2 => tr('Dazu Achtel', 'Plus quavers'),
    3 => tr('Dazu punktierte Viertel', 'Plus dotted crotchets'),
    4 => tr('Dazu Sechzehntel und Synkopen', 'Plus semiquavers and syncopation'),
    _ => tr('Triolen: drei Noten auf einen Schlag', 'Triplets: three notes in one beat'),
  };

  static final all = [
    RhythmLevel._(0, {RhythmCell.quarter: 5, RhythmCell.quarterRest: 1}),
    RhythmLevel._(1, {RhythmCell.quarter: 4, RhythmCell.quarterRest: 1, RhythmCell.half: 2, RhythmCell.whole: .6}),
    RhythmLevel._(2, {RhythmCell.quarter: 3, RhythmCell.quarterRest: 1, RhythmCell.half: 1.5, RhythmCell.eighths: 3}),
    RhythmLevel._(3, {
      RhythmCell.quarter: 3,
      RhythmCell.quarterRest: 1,
      RhythmCell.half: 1,
      RhythmCell.eighths: 2.5,
      RhythmCell.dotted: 2,
    }),
    RhythmLevel._(4, {
      RhythmCell.quarter: 2,
      RhythmCell.quarterRest: .8,
      RhythmCell.half: .8,
      RhythmCell.eighths: 2,
      RhythmCell.dotted: 1.5,
      RhythmCell.sixteenths: 2,
      RhythmCell.syncope: 2,
      RhythmCell.offbeat: 1,
    }),
    // Triolen mit Bekanntem gemischt, damit man den Unterschied zu Achteln hört.
    RhythmLevel._(5, {
      RhythmCell.quarter: 3,
      RhythmCell.quarterRest: .8,
      RhythmCell.half: 1,
      RhythmCell.eighths: 2,
      RhythmCell.triplets: 3.5,
    }),
  ];
}

/// Einen 4/4-Takt würfeln: mindestens zwei Noten, höchstens zwei Pausen.
List<RhythmItem> generateBar(int level, Random rnd) {
  final weights = RhythmLevel.all[level.clamp(0, RhythmLevel.all.length - 1)].weights;
  for (var tries = 0; tries < 60; tries++) {
    var left = 4.0;
    final items = <RhythmItem>[];
    var n = 0;
    while (left > 0) {
      final ok = weights.keys.where((c) => c.beats <= left + 1e-9).toList();
      final sum = ok.fold(0.0, (s, c) => s + weights[c]!);
      var r = rnd.nextDouble() * sum;
      var pick = ok.first;
      for (final c in ok) {
        r -= weights[c]!;
        if (r <= 0) {
          pick = c;
          break;
        }
      }
      final base = 4 - left;
      final prefix = '${n++}';
      items.addAll(pick.items.map((it) => it.at(base, prefix)));
      left -= pick.beats;
    }
    final notes = items.where((i) => !i.glyph.isRest).length;
    if (notes >= 2 && items.length - notes <= 2) return items;
  }
  return [for (var b = 0; b < 4; b++) RhythmItem(b.toDouble(), RhythmGlyph.quarter)];
}

/// Musikstil der Band (erfunden, keine echten Lieder).
enum Groove {
  rock,
  pop,
  reggae;

  String get label => switch (this) {
    Groove.rock => 'Rock',
    Groove.pop => 'Pop',
    Groove.reggae => 'Reggae',
  };

  static Groove fromName(String? n) => Groove.values.asNameMap()[n] ?? Groove.rock;
}

/// Spielart.
enum RhythmMode {
  /// Noten lesen und mittippen.
  read,

  /// Die Band spielt einen Takt vor, das Kind tippt ihn nach.
  echo;

  String get label => switch (this) {
    RhythmMode.read => tr('Rhythmus lesen', 'Read rhythms'),
    RhythmMode.echo => tr('Nachklatschen', 'Echo'),
  };

  String get help => switch (this) {
    RhythmMode.read => tr('Die Noten laufen zur Linie. Tippe genau dann.', 'Notes run to the line. Tap right then.'),
    RhythmMode.echo => tr('Die Band spielt einen Takt vor, du tippst ihn nach.', 'The band plays a bar, you tap it back.'),
  };
}

enum BarKind {
  /// Mittippen.
  play,

  /// Vorspielen (nur hören).
  call,

  /// Nachtippen.
  answer,
}

class RhythmBar {
  RhythmBar(this.kind, this.items, this.chord, this.start);
  final BarKind kind;
  final List<RhythmItem> items;

  /// Akkord der Begleitung (Index in der erfundenen Folge C–G–Am–F).
  final int chord;

  /// Beginn in Sekunden.
  final double start;
}

/// Wie genau ein Tipper war.
enum Hit {
  perfect,
  good,
  close,
  miss;

  /// Anteil für die Genauigkeit.
  double get value => switch (this) {
    Hit.perfect => 1,
    Hit.good => .75,
    Hit.close => .4,
    Hit.miss => 0,
  };
}

/// Eine Note, die getippt werden muss.
class RhythmNote {
  RhythmNote(this.time, this.bar, this.item);
  final double time;
  final int bar;
  final RhythmItem item;
  Hit? hit;

  /// Abweichung des Tippers (negativ = zu früh).
  double delta = 0;
}

/// Ergebnis eines Tippers.
class TapResult {
  const TapResult(this.hit, this.delta, {this.extra = false, this.coins = 0});

  /// null bei einem Tipper ohne Note ([extra]).
  final Hit? hit;
  final double delta;
  final bool extra;
  final int coins;
}

/// Zeitfenster für die Bewertung (Sekunden), nach Stufe etwas grosszügiger.
class HitWindows {
  const HitWindows(this.perfect, this.good, this.close);
  final double perfect, good, close;

  factory HitWindows.of(Difficulty d) {
    final k = switch (d) {
      Difficulty.mini => 1.3,
      Difficulty.junior => 1.15,
      Difficulty.teen => 1.0,
      Difficulty.pro => 0.9,
    };
    return HitWindows(.045 * k, .09 * k, .14 * k);
  }

  /// Wie weit eine Note höchstens entfernt sein darf, damit ein Tipper zu ihr gehört.
  double get reach => close + .06;
}

/// Eine Runde: Plan der Takte, Noten, Bewertung.
class RhythmRound {
  RhythmRound._(this.mode, this.level, this.tempo, this.groove, this.bars, this.notes, this.windows);

  final RhythmMode mode;
  final int level;
  final int tempo;
  final Groove groove;
  final List<RhythmBar> bars;
  final List<RhythmNote> notes;
  final HitWindows windows;
  final combo = Combo();

  int coins = 0;
  int extra = 0;
  int bestCombo = 0;

  /// Stille vor dem Einzählen.
  static const lead = 0.3;

  double get beat => 60 / tempo;

  /// Beginn des Einzählens (vier Klicks).
  double get countIn => lead;

  /// Beginn des ersten Takts.
  double get firstBar => lead + 4 * beat;

  double get end => firstBar + bars.length * 4 * beat;

  /// Länge der Tonspur (mit Ausklang).
  double get length => end + 1.2;

  factory RhythmRound.plan({
    required RhythmMode mode,
    required int level,
    required int tempo,
    required Groove groove,
    required Difficulty difficulty,
    Random? random,
  }) {
    final rnd = random ?? Random();
    final beat = 60 / tempo;
    final first = lead + 4 * beat;
    final bars = <RhythmBar>[];
    void add(BarKind kind, List<RhythmItem> items) =>
        bars.add(RhythmBar(kind, items, bars.length % 4, first + bars.length * 4 * beat));
    if (mode == RhythmMode.read) {
      for (var i = 0; i < 8; i++) {
        add(BarKind.play, generateBar(level, rnd));
      }
    } else {
      for (var i = 0; i < 6; i++) {
        final items = generateBar(level, rnd);
        add(BarKind.call, items);
        add(BarKind.answer, items);
      }
    }
    final notes = <RhythmNote>[];
    for (var i = 0; i < bars.length; i++) {
      final b = bars[i];
      if (b.kind == BarKind.call) continue;
      for (final it in b.items) {
        if (!it.glyph.isRest) notes.add(RhythmNote(b.start + it.beat * beat, i, it));
      }
    }
    return RhythmRound._(mode, level, tempo, groove, bars, notes, HitWindows.of(difficulty));
  }

  /// Notiz für eine Note eines Takts (für die Anzeige).
  RhythmNote? noteOf(int bar, RhythmItem item) {
    for (final n in notes) {
      if (n.bar == bar && identical(n.item, item)) return n;
    }
    return null;
  }

  /// Ein Tipper zur Zeit [t] (schon um die Verzögerung des Geräts korrigiert).
  TapResult tap(double t) {
    RhythmNote? best;
    for (final n in notes) {
      if (n.hit != null) continue;
      final d = (n.time - t).abs();
      if (d <= windows.reach && (best == null || d < (best.time - t).abs())) best = n;
    }
    if (best == null || (best.time - t).abs() > windows.close) {
      // Vor dem ersten Takt zählt nichts (Einzählen).
      if (t < firstBar - windows.reach) return const TapResult(null, 0);
      // Beim Vorspielen darf man mittippen, das zählt nicht.
      final bi = ((t - firstBar) / (4 * beat)).floor();
      if (best == null && bi >= 0 && bi < bars.length && bars[bi].kind == BarKind.call) {
        return const TapResult(null, 0);
      }
      extra++;
      combo.miss();
      return const TapResult(null, 0, extra: true);
    }
    final d = t - best.time, a = d.abs();
    best
      ..delta = d
      ..hit = a <= windows.perfect
          ? Hit.perfect
          : a <= windows.good
          ? Hit.good
          : Hit.close;
    // Eine Runde hat viel mehr Noten als eine Übungsrunde: 1 Münze pro
    // Treffer mal Combo (statt 5), sonst wäre der Shop gleich leer gekauft.
    final c = combo.hit() ~/ Combo.baseCoins;
    coins += c;
    bestCombo = max(bestCombo, combo.streak);
    return TapResult(best.hit, d, coins: c);
  }

  /// Noten, deren Zeit vorbei ist, als verpasst markieren. Gibt die neu verpassten zurück.
  List<RhythmNote> sweep(double t) {
    final missed = <RhythmNote>[];
    for (final n in notes) {
      if (n.hit == null && n.time < t - windows.reach) {
        n.hit = Hit.miss;
        combo.miss();
        missed.add(n);
      }
    }
    return missed;
  }

  int count(Hit h) => notes.where((n) => n.hit == h).length;

  int get hits => notes.where((n) => n.hit != null && n.hit != Hit.miss).length;

  /// Genauigkeit der bisher bewerteten Noten (0–1).
  double get accuracy {
    final done = notes.where((n) => n.hit != null).toList();
    if (done.isEmpty) return 0;
    return done.fold(0.0, (s, n) => s + n.hit!.value) / done.length;
  }

  /// Sterne wie beim Üben (90/70/40 %).
  int get stars {
    final a = accuracy;
    if (a >= .9) return 3;
    if (a >= .7) return 2;
    if (a >= .4) return 1;
    return 0;
  }

  /// Mittlere Abweichung der getroffenen Noten (negativ = zu früh).
  double get meanDelta {
    final h = notes.where((n) => n.hit != null && n.hit != Hit.miss).toList();
    if (h.isEmpty) return 0;
    return h.fold(0.0, (s, n) => s + n.delta) / h.length;
  }

  /// Tippt das Kind gleichmässig zu früh oder zu spät, liegt es meist an
  /// der Verzögerung des Geräts: Vorschlag, um wie viel sie sich ändern soll.
  double? get suggestedShift {
    final d = notes.where((n) => n.hit != null && n.hit != Hit.miss).map((n) => n.delta).toList();
    if (d.length < 12) return null;
    final c = Calibration.measure(d);
    if (c == null || c.spread > .06 || c.offset.abs() < .02) return null;
    return c.offset;
  }
}

/// Auswertung beim Einstimmen: Abstände der Tipper zum Klick.
class Calibration {
  const Calibration(this.offset, this.spread, this.used);

  /// Verzögerung (Median der brauchbaren Tipper).
  final double offset;

  /// Wie gleichmässig getippt wurde (Standardabweichung).
  final double spread;

  /// So viele Tipper zählten.
  final int used;

  bool get steady => spread <= .035;

  /// Ausreisser (verschlafen, doppelt getippt) fallen weg. Null, wenn zu
  /// wenige Tipper brauchbar sind.
  static Calibration? measure(List<double> deltas, {int minimum = 6}) {
    final d = deltas.where((x) => x.abs() <= .4).toList()..sort();
    if (d.length < minimum) return null;
    final med = _median(d);
    final mad = _median((d.map((x) => (x - med).abs()).toList())..sort());
    final limit = max(.03, 3 * mad);
    final kept = d.where((x) => (x - med).abs() <= limit).toList();
    if (kept.length < minimum) return null;
    final m = _median(kept);
    final mean = kept.fold(0.0, (s, x) => s + x) / kept.length;
    final sd = sqrt(kept.fold(0.0, (s, x) => s + (x - mean) * (x - mean)) / kept.length);
    return Calibration(m, sd, kept.length);
  }

  static double _median(List<double> sorted) {
    final n = sorted.length;
    return n.isOdd ? sorted[n ~/ 2] : (sorted[n ~/ 2 - 1] + sorted[n ~/ 2]) / 2;
  }
}
