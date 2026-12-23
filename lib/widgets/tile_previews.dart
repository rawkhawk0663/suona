import 'dart:math';

import 'package:flutter/material.dart';

import '../app/theme.dart';

/// Kleine Vorschaubilder auf den Kacheln der Startseite: Sie zeigen das
/// Material der Übung (Notenpapier, Griffbrett-Holz, Griffbild, Rhythmus).
enum TilePreview { notes, fretboard, chords, rhythm }

/// Gemalte Vorschau mit runden Ecken. Zeichenraum 320 × 144, mittig
/// eingepasst und an den Rändern weitergeführt.
class TilePreviewView extends StatelessWidget {
  const TilePreviewView(this.kind, {super.key});
  final TilePreview kind;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: CustomPaint(painter: _PreviewPainter(kind), size: Size.infinite),
    );
  }
}

class _PreviewPainter extends CustomPainter {
  _PreviewPainter(this.kind);
  final TilePreview kind;

  static const _w = 320.0, _h = 144.0;
  static const _wood = Color(0xFF5B3A26);
  static const _woodDark = Color(0xFF452A1A);
  static const _fret = Color(0xFFC9CAD8);
  static const _nut = Color(0xFFF1E9D2);
  static const _string = Color(0xFFE9DDC2);

  @override
  void paint(Canvas canvas, Size size) {
    final paper = kind == TilePreview.notes || kind == TilePreview.rhythm;
    final bg = Rect.fromLTWH(0, 0, size.width, size.height);
    if (paper) {
      canvas.drawRect(bg, Paint()..color = SuonaColors.paper);
    } else {
      canvas.drawRect(
        bg,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_woodDark, _wood, _woodDark],
          ).createShader(bg),
      );
    }
    // Zeichenraum einpassen: Holz füllt die Höhe (Bünde dürfen seitlich
    // weggeschnitten werden), Papier passt ganz hinein (Schlüssel bleibt sichtbar).
    final s = paper ? min(size.height / _h, size.width / _w) : size.height / _h;
    final dx = (size.width - _w * s) / 2;
    final dy = (size.height - _h * s) / 2;
    final left = -dx / s, right = (size.width - dx) / s;
    canvas.save();
    canvas.translate(dx, dy);
    canvas.scale(s);
    switch (kind) {
      case TilePreview.notes:
        _notes(canvas, left, right);
      case TilePreview.fretboard:
        _fretboard(canvas, left, right);
      case TilePreview.chords:
        _chords(canvas, left, right);
      case TilePreview.rhythm:
        _rhythm(canvas, left, right);
    }
    canvas.restore();
  }

  Paint _line(Color c, double w) => Paint()
    ..color = c
    ..strokeWidth = w;

  /// Bravura-Zeichen; Bezugspunkt ist die Grundlinie (wie im Notensystem).
  void _glyph(Canvas c, String g, double x, double baseline, double fontSize, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: g,
        style: TextStyle(fontFamily: 'Bravura', fontSize: fontSize, color: color, height: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final base = tp.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    tp.paint(c, Offset(x, baseline - base));
  }

  void _notes(Canvas c, double l, double r) {
    const gap = 13.0, top = 46.0;
    for (var i = 0; i < 5; i++) {
      c.drawLine(Offset(l + 12, top + i * gap), Offset(r - 12, top + i * gap), _line(SuonaColors.paperInk, 1.4));
    }
    // Violinschlüssel mit kleiner 8 auf der G-Linie, ganze Note im untersten Zwischenraum.
    _glyph(c, '\uE052', 24, top + 3 * gap, gap * 4, SuonaColors.paperInk);
    _glyph(c, '\uE0A2', 170, top + 3.5 * gap, gap * 4, SuonaColors.paperInk);
  }

  void _strings(Canvas c, double from, double r, List<double> ys) {
    for (var i = 0; i < ys.length; i++) {
      c.drawLine(Offset(from, ys[i]), Offset(r, ys[i]), _line(_string, 1.2 + i * 0.35));
    }
  }

  void _fretboard(Canvas c, double l, double r) {
    c.drawRect(Rect.fromLTRB(l, 0, 14, _h), Paint()..color = _nut);
    for (var x = 80.0; x < r; x += 66) {
      c.drawLine(Offset(x, 0), Offset(x, _h), _line(_fret, 3));
    }
    c.drawCircle(const Offset(179, 72), 6, Paint()..color = const Color(0xFFEFE6D2));
    _strings(c, 14, r, [14, 37, 60, 83, 106, 129]);
    // Gesuchte Stelle im Mint-Verlauf.
    const dot = Offset(113, 60);
    c.drawCircle(
      dot,
      11,
      Paint()..shader = gradientOf(SuonaColors.mint).createShader(Rect.fromCircle(center: dot, radius: 11)),
    );
    c.drawCircle(
      dot,
      11,
      Paint()
        ..color = SuonaColors.paperInk
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  void _chords(Canvas c, double l, double r) {
    c.drawRect(const Rect.fromLTWH(34, 0, 8, _h), Paint()..color = _nut);
    for (var x = 104.0; x < r; x += 62) {
      c.drawLine(Offset(x, 0), Offset(x, _h), _line(_fret, 3));
    }
    const ys = [24.0, 56.0, 88.0, 120.0];
    _strings(c, 42, r, ys);
    // Leere Saiten bekommen links ein „o“.
    for (final i in [0, 2]) {
      final tp = TextPainter(
        text: TextSpan(
          text: 'o',
          style: body(15, color: _string),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(c, Offset(18 - tp.width / 2, ys[i] - tp.height / 2));
    }
    for (final (x, y, n) in [(135.0, 56.0, '1'), (197.0, 120.0, '2')]) {
      c.drawCircle(Offset(x, y), 13, Paint()..color = Colors.white);
      c.drawCircle(
        Offset(x, y),
        13,
        Paint()
          ..color = SuonaColors.paperInk
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: n,
          style: display(15, color: SuonaColors.paperInk),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(c, Offset(x - tp.width / 2, y - tp.height / 2));
    }
  }

  void _rhythm(Canvas c, double l, double r) {
    const line = 84.0, size = 46.0;
    c.drawLine(Offset(l, line), Offset(r, line), _line(SuonaColors.paperInk, 1.4));
    c.drawLine(const Offset(64, 24), const Offset(64, 118), _line(SuonaColors.paperBrand, 3));
    _glyph(c, '\uE1D5', 40, line, size, SuonaColors.paperOk);
    _glyph(c, '\uE1D5', 98, line, size, SuonaColors.paperInk);
    // Zwei Achtel mit Balken.
    _glyph(c, '\uE0A4', 150, line, size, SuonaColors.paperInk);
    _glyph(c, '\uE0A4', 194, line, size, SuonaColors.paperInk);
    final stem = size * 0.27;
    c.drawLine(
      Offset(150 + stem - 0.8, line - 2),
      Offset(150 + stem - 0.8, line - 36),
      _line(SuonaColors.paperInk, 1.6),
    );
    c.drawLine(
      Offset(194 + stem - 0.8, line - 2),
      Offset(194 + stem - 0.8, line - 36),
      _line(SuonaColors.paperInk, 1.6),
    );
    c.drawRect(
      Rect.fromLTRB(150 + stem - 1.6, line - 38, 194 + stem, line - 32),
      Paint()..color = SuonaColors.paperInk,
    );
    _glyph(c, '\uE1D3', 246, line, size, SuonaColors.paperInk);
  }

  @override
  bool shouldRepaint(_PreviewPainter old) => old.kind != kind;
}
