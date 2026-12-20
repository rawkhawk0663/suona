import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:suona/core/game/difficulty.dart';
import 'package:suona/core/rhythm/band.dart';
import 'package:suona/core/profiles/profile.dart';
import 'package:suona/core/rhythm/rhythm.dart';
import 'package:suona/core/rhythm/rhythm_progress.dart';

void main() {
  group('Takte würfeln', () {
    test('Jeder Takt füllt genau vier Schläge, mindestens zwei Noten', () {
      for (var level = 0; level < RhythmLevel.all.length; level++) {
        final rnd = Random(level);
        for (var i = 0; i < 300; i++) {
          final items = generateBar(level, rnd);
          final notes = items.where((it) => !it.glyph.isRest).length;
          expect(notes, greaterThanOrEqualTo(2));
          expect(items.length - notes, lessThanOrEqualTo(2));
          for (var k = 0; k < items.length; k++) {
            expect(items[k].beat, inInclusiveRange(0, 3.75));
            if (k > 0) expect(items[k].beat, greaterThan(items[k - 1].beat));
          }
        }
      }
    });

    test('Stufe 1 hat nur Viertel und Viertelpausen', () {
      final rnd = Random(3);
      for (var i = 0; i < 200; i++) {
        for (final it in generateBar(0, rnd)) {
          expect(it.glyph, anyOf(RhythmGlyph.quarter, RhythmGlyph.quarterRest));
          expect(it.beat % 1, 0);
        }
      }
    });

    test('Balken gehören nur zu Zeichen desselben Bausteins', () {
      final rnd = Random(9);
      for (var i = 0; i < 200; i++) {
        final groups = <String, List<RhythmItem>>{};
        for (final it in generateBar(4, rnd)) {
          if (it.beam != null) (groups[it.beam!] ??= []).add(it);
        }
        for (final g in groups.values) {
          expect(g.length, anyOf(2, 3, 4));
          expect(g.last.beat - g.first.beat, lessThan(1));
        }
      }
    });
  });

  group('Runde', () {
    RhythmRound round(RhythmMode m, {int level = 2, Difficulty d = Difficulty.teen}) => RhythmRound.plan(
      mode: m,
      level: level,
      tempo: 90,
      groove: Groove.rock,
      difficulty: d,
      random: Random(1),
    );

    test('Rhythmus lesen: acht Takte, Noten der Reihe nach', () {
      final r = round(RhythmMode.read);
      expect(r.bars.length, 8);
      expect(r.firstBar, closeTo(RhythmRound.lead + 4 * 60 / 90, 1e-9));
      for (var i = 1; i < r.notes.length; i++) {
        expect(r.notes[i].time, greaterThan(r.notes[i - 1].time));
      }
      expect(r.end, closeTo(r.firstBar + 8 * 4 * r.beat, 1e-9));
    });

    test('Nachklatschen: Vorspiel und Antwort im Wechsel, nur Antworten zählen', () {
      final r = round(RhythmMode.echo);
      expect(r.bars.length, 12);
      for (var i = 0; i < 12; i++) {
        expect(r.bars[i].kind, i.isEven ? BarKind.call : BarKind.answer);
      }
      expect(r.notes.every((n) => r.bars[n.bar].kind == BarKind.answer), isTrue);
      // Die Antwort ist derselbe Rhythmus wie das Vorspiel.
      expect(r.bars[1].items.map((i) => i.beat), r.bars[0].items.map((i) => i.beat));
    });

    test('Tipper werden nach Abstand bewertet', () {
      final r = round(RhythmMode.read);
      final n = r.notes;
      expect(r.tap(n[0].time + .01).hit, Hit.perfect);
      expect(r.tap(n[1].time - .07).hit, Hit.good);
      expect(r.tap(n[2].time + .12).hit, Hit.close);
      expect(n[1].delta, closeTo(-.07, 1e-9));
      expect(r.combo.streak, 3);
      expect(r.coins, 3); // 1 Münze pro Treffer (noch ohne Combo-Faktor)
      // Weit weg von jeder Note: zu viel getippt, Combo weg.
      final gap = (n[3].time + n[4].time) / 2;
      if (n[4].time - n[3].time > .5) {
        final t = r.tap(gap);
        expect(t.extra, isTrue);
        expect(r.combo.streak, 0);
      }
    });

    test('Beim Einzählen zählt ein Tipper nicht', () {
      final r = round(RhythmMode.read);
      final t = r.tap(r.countIn);
      expect(t.extra, isFalse);
      expect(r.extra, 0);
    });

    test('Verpasste Noten und Sterne', () {
      final r = round(RhythmMode.read);
      for (final n in r.notes.take(r.notes.length - 1)) {
        r.tap(n.time);
      }
      final missed = r.sweep(r.end + 1);
      expect(missed.length, 1);
      expect(r.count(Hit.miss), 1);
      expect(r.count(Hit.perfect), r.notes.length - 1);
      expect(r.stars, 3);
    });

    test('Mini hat grosszügigere Zeitfenster als Profi', () {
      expect(HitWindows.of(Difficulty.mini).good, greaterThan(HitWindows.of(Difficulty.pro).good));
      final r = round(RhythmMode.read, d: Difficulty.mini);
      expect(r.tap(r.notes.first.time + .05).hit, Hit.perfect);
    });

    test('Gleichmässig zu spät: Vorschlag für die Verzögerung', () {
      final r = round(RhythmMode.read, level: 2);
      for (final n in r.notes) {
        r.tap(n.time + .045);
      }
      expect(r.notes.length, greaterThanOrEqualTo(12));
      expect(r.suggestedShift, closeTo(.045, .005));
      expect(r.meanDelta, closeTo(.045, .005));
    });
  });

  group('Einstimmen', () {
    test('Median ohne Ausreisser', () {
      final c = Calibration.measure([.05, .052, .048, .055, .045, .05, .051, .3, -.2, .049, .053])!;
      expect(c.offset, closeTo(.05, .003));
      expect(c.steady, isTrue);
      expect(c.used, 9);
    });

    test('Zu wenige Tipper: kein Ergebnis', () {
      expect(Calibration.measure([.05, .06, .04]), isNull);
    });

    test('Unruhiges Tippen wird erkannt', () {
      final c = Calibration.measure([.0, .08, .02, .1, -.02, .06, .11, .03, .09, .0])!;
      expect(c.steady, isFalse);
    });
  });

  group('Band', () {
    test('Tonspur hat die richtige Länge, ist laut genug und übersteuert nicht', () {
      for (final g in Groove.values) {
        final r = RhythmRound.plan(
          mode: RhythmMode.echo,
          level: 4,
          tempo: 100,
          groove: g,
          difficulty: Difficulty.junior,
          random: Random(2),
        );
        final s = renderBand(BandSpec.of(r, help: true));
        expect(s.length, (r.length * 44100).ceil());
        var peak = 0.0;
        for (final x in s) {
          peak = max(peak, x.abs());
        }
        expect(peak, lessThanOrEqualTo(1.0));
        expect(peak, greaterThan(.5));
        // Vor dem Einzählen ist es still, beim ersten Klick nicht.
        double energy(double from, double to) {
          var e = 0.0;
          for (var i = (from * 44100).round(); i < (to * 44100).round(); i++) {
            e += s[i] * s[i];
          }
          return e;
        }

        expect(energy(0, RhythmRound.lead - .02), 0);
        expect(energy(r.countIn, r.countIn + .03), greaterThan(0));
      }
    });

    test('Klicks zum Einstimmen', () {
      final s = renderClicks(start: .5, beat: .6, count: 8);
      expect(s.length, ((.5 + 8 * .6 + .5) * 44100).ceil());
      expect(s[(.5 * 44100).round() + 10].abs(), greaterThan(0));
    });
  });

  test('Beim Vorspielen mittippen zählt nicht', () {
    final r = RhythmRound.plan(
      mode: RhythmMode.echo,
      level: 0,
      tempo: 90,
      groove: Groove.pop,
      difficulty: Difficulty.teen,
      random: Random(5),
    );
    final call = r.bars.first;
    expect(call.kind, BarKind.call);
    final res = r.tap(call.start + r.beat * .5);
    expect(res.extra, isFalse);
    expect(r.extra, 0);
  });

  test('Rhythmus-Stand wird gespeichert und geladen', () {
    final p = Profile(id: 'x', nickname: 'Mia', character: Character.luna);
    p.rhythm
      ..mode = RhythmMode.echo
      ..level = 3
      ..groove = Groove.reggae
      ..tempo = 96
      ..help = true;
    expect(p.rhythm.record(3, 2), isTrue);
    expect(p.rhythm.record(3, 1), isFalse);
    final q = Profile.fromJson(p.toJson()).rhythm;
    expect(q.mode, RhythmMode.echo);
    expect(q.level, 3);
    expect(q.groove, Groove.reggae);
    expect(q.tempo, 96);
    expect(q.help, isTrue);
    expect(q.stars, [0, 0, 0, 2, 0, 0]);
    // Alte Spielstände ohne Rhythmus.
    expect(RhythmProgress.fromJson(null).stars, [0, 0, 0, 0, 0, 0]);
    // Ältere Spielstände mit fünf Stufen bekommen die sechste dazu.
    expect(RhythmProgress.fromJson({'stars': [3, 2, 1, 0, 0]}).stars, [3, 2, 1, 0, 0, 0]);
  });

  test('Triolen: drei Noten auf einen Schlag, Balken mit drei', () {
    final rnd = Random(11);
    var found = 0;
    for (var i = 0; i < 200; i++) {
      final items = generateBar(5, rnd);
      final trip = items.where((it) => it.glyph == RhythmGlyph.tripletEighth).toList();
      expect(trip.length % 3, 0);
      for (var k = 0; k < trip.length; k += 3) {
        expect(trip[k].beat % 1, closeTo(0, 1e-9));
        expect(trip[k + 1].beat - trip[k].beat, closeTo(1 / 3, 1e-9));
        expect(trip[k + 2].beam, trip[k].beam);
        found++;
      }
    }
    expect(found, greaterThan(50));
    // Triolen treffen.
    final r = RhythmRound.plan(
      mode: RhythmMode.read,
      level: 5,
      tempo: 90,
      groove: Groove.rock,
      difficulty: Difficulty.teen,
      random: Random(2),
    );
    for (final n in r.notes) {
      expect(r.tap(n.time + .01).hit, Hit.perfect);
    }
    expect(r.stars, 3);
  });
}
