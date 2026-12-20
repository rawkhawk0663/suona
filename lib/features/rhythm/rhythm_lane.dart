import 'dart:math';

import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/rhythm/rhythm.dart';

/// Zeichen der Notenschrift Bravura (SMuFL).
class _G {
  static const black = '\u{E0A4}';
  static const half = '\u{E0A3}';
  static const whole = '\u{E0A2}';
  static const restQuarter = '\u{E4E5}';
  static const rest8th = '\u{E4E6}';
  static const flag8th = '\u{E240}';
  static const dot = '\u{E1E7}';
}

/// Das laufende Notenband: eine Linie auf weissem Papier, die Noten kommen
/// von rechts auf die Ziellinie zu ([hitX] Anteil der Breite).
class RhythmLanePainter extends CustomPainter {
  RhythmLanePainter({
    required this.round,
    required this.time,
    required this.listenLabel,
    required this.yourTurnLabel,
  }) : super(repaint: time);

  final RhythmRound round;

  /// Sichtbare Zeit (schon um die Verzögerung des Geräts korrigiert).
  final ValueNotifier<double> time;
  final String listenLabel;
  final String yourTurnLabel;

  static const hitX = .22;
  static const _call = SuonaColors.paperHint;
  static const _close = Color(0xFFC98A00);

  final _glyphs = <String, TextPainter>{};

  TextPainter _tp(String g, double space, Color c) => _glyphs.putIfAbsent('$g$space${c.toARGB32()}', () {
    return TextPainter(
      text: TextSpan(
        text: g,
        style: TextStyle(fontFamily: 'Bravura', fontSize: space * 4, color: c, height: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
  });

  /// Zeichen mit seinem Bezugspunkt (SMuFL: Grundlinie) an [x], [y].
  void _glyph(Canvas c, String g, double space, double x, double y, Color col, {bool center = false}) {
    final tp = _tp(g, space, col);
    final base = tp.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    tp.paint(c, Offset(center ? x - tp.width / 2 : x, y - base));
  }

  Color _colorOf(RhythmNote? n, BarKind kind) {
    if (kind == BarKind.call) return _call;
    return switch (n?.hit) {
      null => SuonaColors.paperInk,
      Hit.miss => SuonaColors.paperWrong,
      Hit.close => _close,
      _ => SuonaColors.paperOk,
    };
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final now = time.value;
    final beat = round.beat;
    final space = (h / 12.5).clamp(7.0, 15.0);
    final y = h * .64;
    final x0 = max(56.0, w * hitX);
    final ppb = (w / 6.2).clamp(70.0, 180.0) * (round.level >= 4 ? 1.25 : 1);
    double xOf(double t) => x0 + (t - now) / beat * ppb;
    final ink = Paint()..color = SuonaColors.paperInk;

    // Takte zum Vorspielen und Nachtippen einfärben und beschriften.
    for (final b in round.bars) {
      if (b.kind == BarKind.play) continue;
      final shift = min(space * 1.8, ppb * .22);
      final xa = xOf(b.start) - shift, xb = xOf(b.start + 4 * beat) - shift;
      if (xb < 0 || xa > w) continue;
      final call = b.kind == BarKind.call;
      canvas.drawRect(
        Rect.fromLTRB(xa, 0, xb, h),
        Paint()..color = (call ? _call : SuonaColors.paperPink).withValues(alpha: .07),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: call ? listenLabel : yourTurnLabel,
          style: display(min(18, space * 1.3), color: call ? _call : SuonaColors.paperPink),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(min(max(xa + 12, 10), xb - tp.width - 12), 10));
    }

    // Linie
    canvas.drawLine(Offset(0, y), Offset(w, y), ink..strokeWidth = max(1.2, space * .14));

    // Taktstriche (und Schlussstrich), knapp vor der ersten Note des Takts.
    final barGap = min(space * 1.8, ppb * .22);
    for (var i = 0; i <= round.bars.length; i++) {
      final x = xOf(round.firstBar + i * 4 * beat) - barGap;
      if (x < -4 || x > w + 4) continue;
      final p = Paint()
        ..color = SuonaColors.paperInk
        ..strokeWidth = i == round.bars.length ? space * .5 : space * .16;
      canvas.drawLine(Offset(x, y - space * 2), Offset(x, y + space * 2), p);
    }

    // Ziellinie mit weichem Leuchten
    final glow = Rect.fromLTRB(x0 - space * 1.6, 0, x0 + space * 1.6, h);
    canvas.drawRect(
      glow,
      Paint()
        ..shader = LinearGradient(
          colors: [SuonaColors.paperBrand.withValues(alpha: 0), SuonaColors.paperBrand.withValues(alpha: .22), SuonaColors.paperBrand.withValues(alpha: 0)],
        ).createShader(glow),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTRB(x0 - 1.5, space, x0 + 1.5, h - space), const Radius.circular(2)),
      Paint()..color = SuonaColors.paperBrand,
    );

    // Noten
    final head = _tp(_G.black, space, SuonaColors.paperInk).width;
    final stemW = space * .13;
    for (var bi = 0; bi < round.bars.length; bi++) {
      final b = round.bars[bi];
      final xa = xOf(b.start), xb = xOf(b.start + 4 * beat);
      if (xb < -40 || xa > w + 40) continue;
      final beams = <String, List<(double, Color, RhythmGlyph)>>{};
      for (final it in b.items) {
        final n = b.kind == BarKind.call ? null : round.noteOf(bi, it);
        // Beim Nachtippen erscheint die Note erst, wenn sie bewertet ist.
        if (b.kind == BarKind.answer && (it.glyph.isRest || n?.hit == null)) continue;
        final x = xOf(b.start + it.beat * beat);
        final col = _colorOf(n, b.kind);
        final stemX = x + head / 2 - stemW / 2;
        void stem() => canvas.drawLine(
          Offset(stemX, y - space * .2),
          Offset(stemX, y - space * 3.5),
          Paint()
            ..color = col
            ..strokeWidth = stemW,
        );
        switch (it.glyph) {
          case RhythmGlyph.quarter:
            _glyph(canvas, _G.black, space, x, y, col, center: true);
            stem();
          case RhythmGlyph.dottedQuarter:
            _glyph(canvas, _G.black, space, x, y, col, center: true);
            stem();
            _glyph(canvas, _G.dot, space, x + head * .85, y - space * .5, col);
          case RhythmGlyph.half:
            _glyph(canvas, _G.half, space, x, y, col, center: true);
            stem();
          case RhythmGlyph.whole:
            _glyph(canvas, _G.whole, space, x, y, col, center: true);
          case RhythmGlyph.eighth:
            _glyph(canvas, _G.black, space, x, y, col, center: true);
            stem();
            _glyph(canvas, _G.flag8th, space, stemX - stemW / 2, y - space * 3.5, col);
          case RhythmGlyph.beamedEighth:
          case RhythmGlyph.beamedSixteenth:
          case RhythmGlyph.tripletEighth:
            _glyph(canvas, _G.black, space, x, y, col, center: true);
            stem();
            (beams[it.beam ?? '$x'] ??= []).add((stemX, col, it.glyph));
          case RhythmGlyph.quarterRest:
            _glyph(canvas, _G.restQuarter, space, x, y, col, center: true);
          case RhythmGlyph.eighthRest:
            _glyph(canvas, _G.rest8th, space, x, y, col, center: true);
        }
      }
      for (final g in beams.values) {
        final top = y - space * 3.5;
        final double a = g.first.$1 - stemW / 2, z = g.last.$1 + stemW / 2;
        // Balken in der Farbe der Noten, aber nur wenn alle gleich bewertet sind.
        final beamColor = g.every((e) => e.$2 == g.first.$2) ? g.first.$2 : SuonaColors.paperInk;
        final p = Paint()..color = beamColor;
        canvas.drawRect(Rect.fromLTRB(a, top, z, top + space * .5), p);
        if (g.first.$3 == RhythmGlyph.beamedSixteenth) {
          canvas.drawRect(Rect.fromLTRB(a, top + space * .75, z, top + space * 1.25), p);
        }
        // Triole: kleine kursive „3“ mittig über dem Balken.
        if (g.first.$3 == RhythmGlyph.tripletEighth) {
          final tp = TextPainter(
            text: TextSpan(
              text: '3',
              style: display(space * 1.5, color: beamColor).copyWith(fontStyle: FontStyle.italic),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          tp.paint(canvas, Offset((a + z) / 2 - tp.width / 2, top - space * .35 - tp.height));
        }
      }
      // Platzhalter beim Nachtippen: ein Punkt pro Schlag.
      if (b.kind == BarKind.answer) {
        for (var k = 0; k < 4; k++) {
          final x = xOf(b.start + k * beat);
          if (x < 0 || x > w) continue;
          canvas.drawCircle(Offset(x, y), space * .3, Paint()..color = SuonaColors.paperInk.withValues(alpha: .2));
        }
      }
    }
  }

  @override
  bool shouldRepaint(RhythmLanePainter old) => old.round != round;
}
