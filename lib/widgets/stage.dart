import 'dart:math';

import 'package:flutter/material.dart';

import '../core/character/look.dart';
import 'visuals.dart';

/// Die Figur auf der Bühne ihrer Station: gemaltes Bühnenbild (Kinderzimmer
/// bis Stadion) und die Figur darauf. Startseite und Ergebnis.
///
/// Gezeichnet wird in einem Entwurfsraum von 560 × 540 Punkten (Boden ab
/// y = 384). Er wird so vergrössert, dass er die Fläche füllt, unten bündig;
/// Wand und Boden laufen links und rechts weiter.
class StageView extends StatelessWidget {
  const StageView({super.key, required this.station, required this.look, this.onFigureTap, this.overlay});

  /// Station des Noten-Abenteuers (0 Kinderzimmer … 7 Stadion).
  final int station;
  final CharacterLook look;

  /// Figur antippen (z. B. Aussehen ändern).
  final VoidCallback? onFigureTap;

  /// Liegt oben über dem Bild (z. B. Knöpfe oben links).
  final Widget? overlay;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final size = Size(c.maxWidth, c.maxHeight);
        final t = StageTransform.of(size);
        // Figur: 270 × 360 im Entwurf, Füsse auf dem Teppich (y ≈ 498).
        final figH = 360 * t.scale;
        final figW = figH * 0.75;
        final feet = t.y(498);
        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned.fill(child: CustomPaint(painter: StageBackdropPainter(station))),
            Positioned(
              left: (size.width - figW) / 2,
              top: feet - figH * 0.977,
              width: figW,
              height: figH,
              child: GestureDetector(onTap: onFigureTap, child: CharacterView(look)),
            ),
            ?overlay,
          ],
        );
      },
    );
  }
}

/// Umrechnung vom Entwurfsraum (560 × 540) in die echte Fläche.
class StageTransform {
  StageTransform(this.scale, this.dx, this.dy);

  factory StageTransform.of(Size size) {
    final s = max(size.width / StageBackdropPainter.designW, size.height / StageBackdropPainter.designH);
    // Waagrecht mittig, unten bündig.
    return StageTransform(
      s,
      (size.width - StageBackdropPainter.designW * s) / 2,
      size.height - StageBackdropPainter.designH * s,
    );
  }

  final double scale, dx, dy;
  double x(double v) => dx + v * scale;
  double y(double v) => dy + v * scale;
}

/// Malt das Bühnenbild einer Station.
class StageBackdropPainter extends CustomPainter {
  StageBackdropPainter(this.station);
  final int station;

  static const designW = 560.0, designH = 540.0, floorY = 384.0;

  // Konturfarbe der Figuren, damit die Dinge zum Stil passen.
  static const _ink = Color(0xFF15121F);

  @override
  void paint(Canvas canvas, Size size) {
    final t = StageTransform.of(size);
    final floorTop = t.y(floorY);
    final st = station.clamp(0, 7);
    final (wall, floor) = _colors[st];
    canvas.drawRect(Rect.fromLTRB(0, 0, size.width, floorTop), Paint()..color = wall);
    canvas.drawRect(Rect.fromLTRB(0, floorTop, size.width, size.height), Paint()..color = floor);
    canvas.save();
    canvas.translate(t.dx, t.dy);
    canvas.scale(t.scale);
    // Ausserhalb des Entwurfs laufen Wand und Boden weiter (oben gemalt).
    final left = -t.dx / t.scale, right = (size.width - t.dx) / t.scale;
    switch (st) {
      case 0:
        _bedroom(canvas, left, right);
      case 1:
        _garage(canvas, left, right);
      case 2:
        _hall(canvas, left, right);
      case 3:
        _club(canvas, left, right);
      case 4:
        _streetFest(canvas, left, right);
      case 5:
        _studio(canvas, left, right);
      case 6:
        _festival(canvas, left, right);
      default:
        _stadium(canvas, left, right);
    }
    canvas.restore();
  }

  static const _colors = [
    (Color(0xFF241C35), Color(0xFF4B3326)), // Kinderzimmer
    (Color(0xFF2A3039), Color(0xFF3C3F46)), // Garage
    (Color(0xFF2B2340), Color(0xFF6B4A2E)), // Schulaula
    (Color(0xFF3A2430), Color(0xFF26222B)), // Jugendclub
    (Color(0xFF3B2A5C), Color(0xFF5A3A2A)), // Stadtfest
    (Color(0xFF1F2A33), Color(0xFF3A3346)), // Tonstudio
    (Color(0xFF2B1E4A), Color(0xFF1E1A24)), // Festival
    (Color(0xFF10142A), Color(0xFF22202A)), // Stadion
  ];

  Paint _fill(Color c) => Paint()..color = c;
  Paint _stroke(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  /// Leiste zwischen Wand und Boden.
  void _skirting(Canvas c, double l, double r, Color color) =>
      c.drawRect(Rect.fromLTRB(l, floorY - 12, r, floorY), _fill(color));

  /// Bodenbretter.
  void _boards(Canvas c, double l, double r, Color line) {
    final p = _stroke(line, 2);
    for (final y in [414.0, 452.0, 498.0]) {
      c.drawLine(Offset(l, y), Offset(r, y), p);
    }
    for (final (x, y0, y1) in [
      (120.0, 384.0, 414.0),
      (340.0, 414.0, 452.0),
      (210.0, 452.0, 498.0),
      (470.0, 498.0, 540.0),
    ]) {
      c.drawLine(Offset(x, y0), Offset(x, y1), p);
    }
  }

  /// Warmer Lichtkegel von oben.
  void _spot(Canvas c, {Color color = const Color(0xFFFFF4DC), double alpha = 0.05}) {
    final path = Path()
      ..moveTo(250, 0)
      ..lineTo(310, 0)
      ..lineTo(480, 520)
      ..lineTo(80, 520)
      ..close();
    c.drawPath(path, _fill(color.withValues(alpha: alpha)));
  }

  /// Teppich bzw. Lichtkreis unter der Figur.
  void _rug(Canvas c, Color fill, Color ring) {
    c.drawOval(Rect.fromCenter(center: const Offset(280, 498), width: 392, height: 68), _fill(fill));
    c.drawOval(Rect.fromCenter(center: const Offset(280, 498), width: 320, height: 48), _stroke(ring, 3));
  }

  void _star(Canvas c, Offset center, double r, Color fill) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final a = -pi / 2 + i * pi / 5;
      final rr = i.isEven ? r : r * 0.45;
      final p = center + Offset(cos(a) * rr, sin(a) * rr);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    c.drawPath(path, _fill(fill));
    c.drawPath(path, _stroke(_ink, 3));
  }

  // 0 Kinderzimmer: Fenster mit Mond, Poster mit Stern, Holzboden, Teppich.
  void _bedroom(Canvas c, double l, double r) {
    _skirting(c, l, r, const Color(0xFF1A1427));
    final win = Rect.fromLTWH(56, 64, 152, 176);
    c.drawRRect(RRect.fromRectAndRadius(win, const Radius.circular(6)), _fill(const Color(0xFF152044)));
    c.drawRRect(RRect.fromRectAndRadius(win, const Radius.circular(6)), _stroke(const Color(0xFF3B2F52), 8));
    c.drawLine(const Offset(132, 64), const Offset(132, 240), _stroke(const Color(0xFF3B2F52), 6));
    c.drawLine(const Offset(56, 152), const Offset(208, 152), _stroke(const Color(0xFF3B2F52), 6));
    c.drawCircle(const Offset(176, 104), 15, _fill(const Color(0xFFF5EBC8)));
    for (final (x, y, s) in [(90.0, 96.0, 2.0), (108.0, 200.0, 1.6), (186.0, 206.0, 2.0), (80.0, 180.0, 1.4)]) {
      c.drawCircle(Offset(x, y), s, _fill(const Color(0xFFF5EBC8)));
    }
    c.save();
    c.translate(430, 150);
    c.rotate(4 * pi / 180);
    c.translate(-430, -150);
    final poster = Rect.fromLTWH(370, 68, 120, 164);
    c.drawRRect(RRect.fromRectAndRadius(poster, const Radius.circular(4)), _fill(const Color(0xFFF2E6D3)));
    c.drawRRect(RRect.fromRectAndRadius(poster, const Radius.circular(4)), _stroke(_ink, 3));
    _star(c, const Offset(430, 126), 34, const Color(0xFFFFC233));
    c.drawRRect(RRect.fromLTRBR(386, 196, 474, 204, const Radius.circular(2)), _fill(const Color(0xFFFF6B78)));
    c.drawRRect(RRect.fromLTRBR(398, 212, 462, 218, const Radius.circular(2)), _fill(const Color(0xFF22B8A8)));
    c.restore();
    _boards(c, l, r, const Color(0xFF3D2A1F));
    _spot(c);
    _rug(c, const Color(0xFFB83F55), const Color(0xFFD86A78));
  }

  // 1 Garage: Rolltor, Lochwand mit Werkzeug, Glühbirne, Betonboden.
  void _garage(Canvas c, double l, double r) {
    _skirting(c, l, r, const Color(0xFF22272F));
    final door = Rect.fromLTWH(36, 40, 200, 344);
    c.drawRect(door, _fill(const Color(0xFF4A5260)));
    for (var y = 56.0; y < 384; y += 22) {
      c.drawLine(Offset(36, y), Offset(236, y), _stroke(const Color(0xFF3A414D), 3));
    }
    c.drawRect(door, _stroke(_ink, 4));
    final board = Rect.fromLTWH(340, 80, 170, 120);
    c.drawRect(board, _fill(const Color(0xFF9C7A52)));
    for (var x = 356.0; x < 510; x += 18) {
      for (var y = 94.0; y < 200; y += 18) {
        c.drawCircle(Offset(x, y), 1.8, _fill(const Color(0xFF6E5436)));
      }
    }
    c.drawRect(board, _stroke(_ink, 3));
    // Hammer und Schraubenschlüssel.
    c.drawLine(const Offset(380, 110), const Offset(380, 176), _stroke(const Color(0xFF7A4A2A), 6));
    c.drawRRect(RRect.fromLTRBR(364, 102, 398, 116, const Radius.circular(3)), _fill(const Color(0xFF8A93A3)));
    c.drawLine(const Offset(440, 108), const Offset(470, 176), _stroke(const Color(0xFF8A93A3), 7));
    c.drawCircle(const Offset(438, 104), 9, _stroke(const Color(0xFF8A93A3), 5));
    // Glühbirne am Kabel.
    c.drawLine(const Offset(290, 0), const Offset(290, 70), _stroke(_ink, 2));
    c.drawCircle(const Offset(290, 82), 12, _fill(const Color(0xFFFFE08A)));
    c.drawCircle(const Offset(290, 82), 12, _stroke(_ink, 2.5));
    _spot(c, color: const Color(0xFFFFE08A), alpha: 0.06);
    // Risse im Beton.
    final crack = _stroke(const Color(0xFF30333A), 2);
    c.drawLine(const Offset(60, 420), const Offset(110, 440), crack);
    c.drawLine(const Offset(110, 440), const Offset(130, 470), crack);
    c.drawLine(const Offset(430, 410), const Offset(500, 430), crack);
    _rug(c, const Color(0xFF2F5B8A), const Color(0xFF4C7CF0));
  }

  // 2 Schulaula: rote Vorhänge, Holzbühne, Wimpel.
  void _hall(Canvas c, double l, double r) {
    _skirting(c, l, r, const Color(0xFF4A3424));
    _spot(c, alpha: 0.07);
    final curtain = _fill(const Color(0xFF8E2338));
    final fold = _stroke(const Color(0xFF6E1A2B), 4);
    c.drawRect(Rect.fromLTRB(l, 0, 96, floorY), curtain);
    c.drawRect(Rect.fromLTRB(464, 0, r, floorY), curtain);
    for (final x in [24.0, 56.0, 84.0, 476.0, 504.0, 536.0]) {
      c.drawLine(Offset(x, 30), Offset(x, floorY), fold);
    }
    c.drawRect(Rect.fromLTRB(l, 0, r, 34), _fill(const Color(0xFF6E1A2B)));
    // Wimpelkette.
    final colors = [const Color(0xFFFFC233), const Color(0xFF22B8A8), const Color(0xFFFF6B78), const Color(0xFF9A6BFF)];
    c.drawLine(const Offset(110, 70), const Offset(450, 70), _stroke(_ink, 2));
    for (var i = 0; i < 9; i++) {
      final x = 122.0 + i * 37;
      final path = Path()
        ..moveTo(x, 70)
        ..lineTo(x + 26, 70)
        ..lineTo(x + 13, 98)
        ..close();
      c.drawPath(path, _fill(colors[i % colors.length]));
      c.drawPath(path, _stroke(_ink, 2));
    }
    _boards(c, l, r, const Color(0xFF55391F));
    _rug(c, const Color(0xFFFFF4DC).withValues(alpha: 0.12), const Color(0xFFFFF4DC).withValues(alpha: 0.25));
  }

  // 3 Jugendclub: Backsteinwand, Lichterkette, Blitz als Leuchtschrift.
  void _club(Canvas c, double l, double r) {
    final mortar = _stroke(const Color(0xFF2B1A23), 2.5);
    for (var row = 0; row * 28.0 < floorY; row++) {
      final y = row * 28.0;
      c.drawLine(Offset(l, y), Offset(r, y), mortar);
      final off = row.isEven ? 0.0 : 30.0;
      for (var x = (l / 60).floor() * 60.0 + off; x < r; x += 60) {
        c.drawLine(Offset(x, y), Offset(x, y + 28), mortar);
      }
    }
    _skirting(c, l, r, const Color(0xFF1A161E));
    // Lichterkette.
    final path = Path()..moveTo(l, 40);
    for (var x = l; x < r; x += 70) {
      path.quadraticBezierTo(x + 35, 72, x + 70, 40);
    }
    c.drawPath(path, _stroke(_ink, 2));
    final bulbs = [const Color(0xFFFFC83D), const Color(0xFFFF7AC6), const Color(0xFF5FE3E0), const Color(0xFF6EF0B5)];
    var i = 0;
    for (var x = l + 35; x < r; x += 70) {
      c.drawCircle(Offset(x, 56), 6, _fill(bulbs[i++ % bulbs.length]));
    }
    // Blitz an der Wand.
    final bolt = Path()
      ..moveTo(440, 110)
      ..lineTo(404, 190)
      ..lineTo(434, 190)
      ..lineTo(414, 262)
      ..lineTo(478, 166)
      ..lineTo(446, 166)
      ..lineTo(470, 110)
      ..close();
    c.drawPath(bolt, _stroke(const Color(0xFFFF7AC6), 5));
    // Sofa links.
    c.drawRRect(RRect.fromLTRBR(20, 300, 150, 384, const Radius.circular(14)), _fill(const Color(0xFF3F5D8A)));
    c.drawRRect(RRect.fromLTRBR(20, 300, 150, 384, const Radius.circular(14)), _stroke(_ink, 3));
    c.drawLine(const Offset(20, 336), const Offset(150, 336), _stroke(_ink, 2.5));
    _spot(c, color: const Color(0xFFFF7AC6), alpha: 0.05);
    _rug(c, const Color(0xFF4A2B5C), const Color(0xFF9A6BFF));
  }

  // 4 Stadtfest: Abendhimmel, Häuser mit Fenstern, Fähnchen.
  void _streetFest(Canvas c, double l, double r) {
    final sky = Rect.fromLTRB(l, 0, r, floorY);
    c.drawRect(
      sky,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF3B2A5C), Color(0xFFB0567A), Color(0xFFF08A6A)],
        ).createShader(sky),
    );
    final house = _fill(const Color(0xFF2A2140));
    final windowLit = _fill(const Color(0xFFFFC83D));
    for (final (x, w, h) in [
      (l - 10, 120.0, 210.0),
      (100.0, 110.0, 250.0),
      (230.0, 90.0, 190.0),
      (340.0, 120.0, 260.0),
      (470.0, 140.0, 220.0),
    ]) {
      final top = floorY - h;
      c.drawRect(Rect.fromLTWH(x, top, w, h), house);
      final roof = Path()
        ..moveTo(x - 6, top)
        ..lineTo(x + w / 2, top - 40)
        ..lineTo(x + w + 6, top)
        ..close();
      c.drawPath(roof, house);
      for (var wy = top + 24; wy < floorY - 40; wy += 46) {
        for (var wx = x + 18; wx < x + w - 24; wx += 34) {
          c.drawRect(Rect.fromLTWH(wx, wy, 16, 20), windowLit);
        }
      }
    }
    // Fähnchen quer über die Gasse.
    final colors = [const Color(0xFFFF6B78), const Color(0xFFFFC233), const Color(0xFF22B8A8), const Color(0xFF9A6BFF)];
    final line = Path()
      ..moveTo(l, 36)
      ..quadraticBezierTo((l + r) / 2, 110, r, 36);
    c.drawPath(line, _stroke(_ink, 2));
    var i = 0;
    for (final m in line.computeMetrics()) {
      for (var d = 20.0; d < m.length; d += 34) {
        final p = m.getTangentForOffset(d)!.position;
        final f = Path()
          ..moveTo(p.dx - 11, p.dy)
          ..lineTo(p.dx + 11, p.dy)
          ..lineTo(p.dx, p.dy + 24)
          ..close();
        c.drawPath(f, _fill(colors[i++ % colors.length]));
      }
    }
    _boards(c, l, r, const Color(0xFF452C1F));
    _rug(c, const Color(0xFFFFF4DC).withValues(alpha: 0.12), const Color(0xFFFFF4DC).withValues(alpha: 0.25));
  }

  // 5 Tonstudio: Schaumstoff an der Wand, Fenster zum Regieraum, Mikrofon.
  void _studio(Canvas c, double l, double r) {
    _skirting(c, l, r, const Color(0xFF151C22));
    final panel = _fill(const Color(0xFF2B3945));
    for (var x = (l / 52).floor() * 52.0 + 6; x < r; x += 52) {
      for (var y = 20.0; y < 340; y += 52) {
        if (x > 150 && x < 400 && y > 60 && y < 230) continue;
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, 44, 44), const Radius.circular(4)), panel);
      }
    }
    // Fenster zum Regieraum mit Mischpult-Lämpchen.
    final win = Rect.fromLTWH(170, 80, 220, 130);
    c.drawRRect(RRect.fromRectAndRadius(win, const Radius.circular(8)), _fill(const Color(0xFF0F1418)));
    final lights = [const Color(0xFF6EF0B5), const Color(0xFFFFC83D), const Color(0xFFFF6E7A)];
    for (var i = 0; i < 12; i++) {
      c.drawCircle(Offset(190 + i * 16.0, 188), 3, _fill(lights[i % 3]));
    }
    c.drawRect(const Rect.fromLTWH(186, 160, 190, 12), _fill(const Color(0xFF2B3945)));
    c.drawRRect(RRect.fromRectAndRadius(win, const Radius.circular(8)), _stroke(_ink, 5));
    // Mikrofon mit Ständer rechts.
    c.drawLine(const Offset(470, 498), const Offset(470, 300), _stroke(_ink, 5));
    c.drawLine(const Offset(440, 498), const Offset(500, 498), _stroke(_ink, 5));
    c.drawLine(const Offset(470, 300), const Offset(430, 270), _stroke(_ink, 5));
    c.drawRRect(RRect.fromLTRBR(416, 248, 440, 282, const Radius.circular(12)), _fill(const Color(0xFF8A93A3)));
    c.drawRRect(RRect.fromLTRBR(416, 248, 440, 282, const Radius.circular(12)), _stroke(_ink, 3));
    _spot(c);
    _rug(c, const Color(0xFF2B2440), const Color(0xFF5B8CFF));
  }

  // 6 Festival: Sonnenuntergang, Traverse mit Scheinwerfern.
  void _festival(Canvas c, double l, double r) {
    final sky = Rect.fromLTRB(l, 0, r, floorY);
    c.drawRect(
      sky,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2B1E4A), Color(0xFF8A3A6A), Color(0xFFFF8A5B)],
        ).createShader(sky),
    );
    c.drawCircle(const Offset(280, 322), 54, _fill(const Color(0xFFFFC83D).withValues(alpha: 0.85)));
    // Hügel mit Publikum.
    final hills = Path()
      ..moveTo(l, floorY)
      ..lineTo(l, 330)
      ..quadraticBezierTo(150, 300, 280, 336)
      ..quadraticBezierTo(420, 300, r, 324)
      ..lineTo(r, floorY)
      ..close();
    c.drawPath(hills, _fill(const Color(0xFF241A36)));
    final rnd = Random(6);
    for (var x = l; x < r; x += 14) {
      c.drawCircle(Offset(x, 352 + rnd.nextDouble() * 18), 7, _fill(const Color(0xFF1A1328)));
    }
    // Traverse.
    final truss = _stroke(const Color(0xFF8A93A3), 4);
    c.drawLine(Offset(l, 24), Offset(r, 24), truss);
    c.drawLine(Offset(l, 44), Offset(r, 44), truss);
    for (var x = (l / 40).floor() * 40.0; x < r; x += 40) {
      c.drawLine(Offset(x, 24), Offset(x + 20, 44), _stroke(const Color(0xFF8A93A3), 2));
      c.drawLine(Offset(x + 20, 44), Offset(x + 40, 24), _stroke(const Color(0xFF8A93A3), 2));
    }
    // Scheinwerfer mit farbigen Kegeln.
    for (final (x, color) in [
      (110.0, const Color(0xFFFF7AC6)),
      (280.0, const Color(0xFFFFF4DC)),
      (450.0, const Color(0xFF5FE3E0)),
    ]) {
      final cone = Path()
        ..moveTo(x - 10, 56)
        ..lineTo(x + 10, 56)
        ..lineTo(x + 120 * (x == 280 ? 0.9 : (x < 280 ? 1.2 : 0.4)), 520)
        ..lineTo(x - 120 * (x == 280 ? 0.9 : (x > 280 ? 1.2 : 0.4)), 520)
        ..close();
      c.drawPath(cone, _fill(color.withValues(alpha: 0.07)));
      c.drawRRect(RRect.fromLTRBR(x - 14, 44, x + 14, 64, const Radius.circular(4)), _fill(_ink));
    }
    _rug(c, const Color(0xFF3A2440), const Color(0xFFFF7AC6));
  }

  // 7 Stadion: Nacht, Tribünen mit Lichtern, Flutlicht.
  void _stadium(Canvas c, double l, double r) {
    final rnd = Random(7);
    for (var i = 0; i < 40; i++) {
      c.drawCircle(
        Offset(l + rnd.nextDouble() * (r - l), rnd.nextDouble() * 140),
        rnd.nextDouble() * 1.4 + 0.6,
        _fill(const Color(0xFFF5EBC8).withValues(alpha: 0.7)),
      );
    }
    // Tribünen in Stufen.
    for (final (top, color) in [
      (180.0, const Color(0xFF1B2140)),
      (250.0, const Color(0xFF232A4E)),
      (318.0, const Color(0xFF2B335C)),
    ]) {
      c.drawRect(Rect.fromLTRB(l, top, r, floorY), _fill(color));
      for (var x = l + 6; x < r; x += 11) {
        final lit = rnd.nextDouble();
        final col = lit > 0.86
            ? const Color(0xFFFFC83D)
            : (lit > 0.78 ? const Color(0xFFFF7AC6) : const Color(0xFF3A4370));
        c.drawCircle(Offset(x, top + 12 + rnd.nextDouble() * 30), 2.6, _fill(col));
      }
    }
    // Flutlicht-Masten.
    for (final x in [40.0, 520.0]) {
      c.drawLine(Offset(x, 60), Offset(x, floorY), _stroke(const Color(0xFF3A4370), 6));
      c.drawRRect(RRect.fromLTRBR(x - 30, 30, x + 30, 66, const Radius.circular(4)), _fill(const Color(0xFF3A4370)));
      for (var i = 0; i < 3; i++) {
        for (var j = 0; j < 2; j++) {
          c.drawCircle(Offset(x - 18 + i * 18, 40 + j * 16.0), 5, _fill(const Color(0xFFF5EBC8)));
        }
      }
    }
    _spot(c, alpha: 0.08);
    _rug(c, const Color(0xFF2B2440), const Color(0xFFFFC83D));
  }

  @override
  bool shouldRepaint(StageBackdropPainter old) => old.station != station;
}
