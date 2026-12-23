import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../app/l10n.dart';
import '../app/theme.dart';
import 'visuals.dart';

/// Bausteine der Spielbildschirme (Noten und Akkorde): Antwortknöpfe,
/// Rückmeldung, Fortschritt, Zeit, Publikum.

enum AnswerState { normal, right, wrong, hint }

/// Grosser Antwortknopf (Notenname oder Akkord). Richtig leuchtet im
/// Mint-Verlauf, falsch rot, nach einem Fehler zeigt ein Mint-Rand die Lösung.
class AnswerButton extends StatelessWidget {
  const AnswerButton({
    super.key,
    required this.label,
    required this.width,
    required this.height,
    required this.state,
    required this.onTap,
    this.hidden = false,
  });

  final String label;
  final double width;
  final double height;
  final AnswerState state;
  final VoidCallback? onTap;

  /// Vom Stimmgerät weggestrichen.
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(height * 0.26);
    final right = state == AnswerState.right;
    final decoration = BoxDecoration(
      borderRadius: radius,
      gradient: right ? gradientOf(SuonaColors.mint) : null,
      color: switch (state) {
        AnswerState.right => null,
        AnswerState.wrong => SuonaColors.wrong,
        AnswerState.hint => SuonaColors.cardHigh,
        AnswerState.normal => SuonaColors.card,
      },
      border: switch (state) {
        AnswerState.normal => Border.all(color: SuonaColors.line),
        AnswerState.hint => Border.all(color: SuonaColors.ok, width: 3),
        _ => null,
      },
    );
    final fg = state == AnswerState.right || state == AnswerState.wrong ? Colors.white : SuonaColors.ink;
    return AnimatedOpacity(
      opacity: hidden ? 0.18 : 1,
      duration: const Duration(milliseconds: 200),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: width,
        height: height,
        decoration: decoration,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Center(
              child: FittedBox(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(label, style: display(height * 0.44, color: fg)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Knopf für ♯ und ♭ (Bravura-Zeichen). Gewählt im Bühnen-Verlauf.
class AccidentalKey extends StatelessWidget {
  const AccidentalKey({
    super.key,
    required this.glyph,
    required this.selected,
    required this.height,
    required this.onTap,
  });

  final String glyph;
  final bool selected;
  final double height;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(height * 0.32);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: height * 1.5,
      height: height,
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: selected ? gradientOf(SuonaColors.brand) : null,
        color: selected ? null : SuonaColors.card,
        border: selected ? null : Border.all(color: SuonaColors.line),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Center(
            child: Text(
              glyph,
              style: TextStyle(
                fontFamily: 'Bravura',
                fontSize: height * 0.95,
                height: 1.25,
                color: selected ? Colors.white : SuonaColors.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum FeedbackKind { right, wrong, shield }

/// Rückmeldung über dem Notenblatt: „G! +10“ im Mint-Verlauf oder rot.
class FeedbackBadge extends StatelessWidget {
  const FeedbackBadge({super.key, required this.kind, required this.text, this.icon, this.extra, this.gain});

  final FeedbackKind kind;
  final String text;
  final IconData? icon;

  /// Kleiner Zusatz (z. B. die Oktave).
  final String? extra;

  /// Gewonnene Münzen.
  final int? gain;

  @override
  Widget build(BuildContext context) {
    final small = context.compact;
    final colors = switch (kind) {
      FeedbackKind.right => SuonaColors.mint,
      FeedbackKind.shield => SuonaColors.brand,
      FeedbackKind.wrong => [SuonaColors.wrong, SuonaColors.wrong],
    };
    return Container(
      padding: small
          ? const EdgeInsets.symmetric(horizontal: 14, vertical: 6)
          : const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
      decoration: BoxDecoration(
        gradient: gradientOf(colors, horizontal: true),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon ?? (kind == FeedbackKind.right ? Icons.check_rounded : Icons.close_rounded),
            color: Colors.white,
            size: small ? 20 : 28,
          ),
          SizedBox(width: small ? 6 : 10),
          Flexible(
            child: Text(text, style: display(small ? 17 : 26, color: Colors.white)),
          ),
          if (extra != null) ...[
            const SizedBox(width: 8),
            Text(
              extra!,
              style: display(small ? 13 : 18, color: Colors.white70, weight: FontWeight.w600),
            ),
          ],
          if (gain != null) ...[
            SizedBox(width: small ? 8 : 12),
            Text('+$gain', style: display(small ? 15 : 20, color: Colors.white.withValues(alpha: 0.95))),
          ],
        ],
      ),
    );
  }
}

/// Fortschritt einer Runde als Linie: ein Punkt pro Frage (Mint = richtig,
/// rot = falsch), das Plektrum zeigt, wo man gerade ist, daneben „3 von 10“.
class ProgressDots extends StatelessWidget {
  const ProgressDots({super.key, required this.total, required this.results, this.size = 22, this.unit});
  final int total;
  final List<bool> results;

  /// Grösse (wie früher der Durchmesser der Punkte).
  final double size;

  /// Statt „3 von 10“ z. B. „Takt 3 von 8“: bekommt die laufende Nummer.
  final String Function(int current, int total)? unit;

  @override
  Widget build(BuildContext context) {
    final current = results.length.clamp(0, total);
    final shown = (current + 1).clamp(1, total);
    final label = unit?.call(shown, total) ?? tr('$shown von $total', '$shown of $total');
    final height = size * 1.7;
    return LayoutBuilder(
      builder: (context, c) {
        final labelSpace = max(90.0, size * 5.5);
        final width = (c.maxWidth - labelSpace).clamp(size * 4, total * size * 1.6 + size);
        final pad = size * 0.5;
        final step = total <= 1 ? 0.0 : (width - 2 * pad) / (total - 1);
        final x = pad + step * current.clamp(0, total - 1);
        final pick = max(15.0, size * 0.9);
        return Row(
          children: [
            SizedBox(
              width: width,
              height: height,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _TrackPainter(
                        total: total,
                        results: List.of(results),
                        size: size,
                        pad: pad,
                        line: SuonaColors.track,
                        future: SuonaColors.line,
                        ok: SuonaColors.mint,
                        wrong: SuonaColors.wrong,
                      ),
                    ),
                  ),
                  if (current < total)
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOut,
                      left: x - pick / 2,
                      top: height - size * 0.45 - pick * 1.1 + size * 0.12,
                      child: Plectrum(size: pick),
                    ),
                ],
              ),
            ),
            SizedBox(width: size * 0.6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: body(max(14, size * 0.72), color: SuonaColors.muted, weight: FontWeight.w600),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _TrackPainter extends CustomPainter {
  _TrackPainter({
    required this.total,
    required this.results,
    required this.size,
    required this.pad,
    required this.line,
    required this.future,
    required this.ok,
    required this.wrong,
  });
  final int total;
  final List<bool> results;
  final double size, pad;
  final Color line, future, wrong;
  final List<Color> ok;

  @override
  void paint(Canvas canvas, Size area) {
    final y = area.height - size * 0.45;
    final w = size * 0.2;
    final step = total <= 1 ? 0.0 : (area.width - 2 * pad) / (total - 1);
    final base = Paint()
      ..color = line
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(pad, y), Offset(area.width - pad, y), base);
    final done = results.length.clamp(0, total);
    if (done > 0) {
      final end = pad + step * (done.clamp(1, total) - (done >= total ? 1 : 0));
      final rect = Rect.fromLTRB(pad, y - w, end, y + w);
      canvas.drawLine(
        Offset(pad, y),
        Offset(end, y),
        Paint()
          ..shader = gradientOf(ok, horizontal: true).createShader(rect)
          ..strokeWidth = w
          ..strokeCap = StrokeCap.round,
      );
    }
    for (var i = 0; i < total; i++) {
      final c = Offset(pad + step * i, y);
      final color = i < results.length ? (results[i] ? ok.first : wrong) : future;
      canvas.drawCircle(c, size * (i < results.length ? 0.24 : 0.17), Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_TrackPainter old) =>
      !listEquals(old.results, results) || old.total != total || old.size != size || old.line != line;
}

/// „Combo ×2“ im Belohnungs-Verlauf.
class ComboBadge extends StatelessWidget {
  const ComboBadge(this.multiplier, {super.key});
  final int multiplier;

  @override
  Widget build(BuildContext context) {
    final small = context.compact;
    return Container(
      height: small ? 32 : 40,
      padding: EdgeInsets.symmetric(horizontal: small ? 10 : 16),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: gradientOf(SuonaColors.sun, horizontal: true),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(small ? '×$multiplier' : 'Combo ×$multiplier', style: display(small ? 14 : 17, color: Colors.white)),
    );
  }
}

/// Zeitbalken: Türkis → Blau, gegen Ende im Belohnungs-Verlauf als Warnung.
class TimeBar extends StatelessWidget {
  const TimeBar({super.key, required this.timer});
  final Animation<double> timer;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: timer,
      builder: (context, _) {
        final left = 1 - timer.value;
        return GradientBar(value: left, height: 10, colors: left < 0.25 ? SuonaColors.sun : SuonaColors.sky);
      },
    );
  }
}

/// Stimmung des Publikums im Abenteuer, daneben die Pedale.
class CrowdBar extends StatelessWidget {
  const CrowdBar({super.key, required this.mood, this.pedals = const []});
  final double mood;
  final List<Widget> pedals;

  @override
  Widget build(BuildContext context) {
    final good = mood > 0.55, ok = mood > 0.25;
    final small = context.compact;
    final colors = good ? SuonaColors.mint : (ok ? SuonaColors.sun : [SuonaColors.wrong, SuonaColors.rose]);
    return Row(
      children: [
        GradientTint(
          colors: colors,
          child: Icon(
            good
                ? Icons.sentiment_very_satisfied_rounded
                : (ok ? Icons.sentiment_neutral_rounded : Icons.sentiment_very_dissatisfied_rounded),
            size: small ? 24 : 32,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: 8),
        if (!small) ...[Text(tr('Publikum', 'Crowd'), style: display(17)), const SizedBox(width: 12)],
        Expanded(
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: mood),
            duration: const Duration(milliseconds: 350),
            builder: (context, v, _) => GradientBar(value: v, height: small ? 8 : 12, colors: colors),
          ),
        ),
        for (final p in pedals) ...[SizedBox(width: small ? 6 : 10), p],
      ],
    );
  }
}

/// Weisses Notenblatt (in beiden Modi), leicht abgehoben.
class PaperCard extends StatelessWidget {
  const PaperCard({super.key, required this.child, this.padding});
  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final small = context.compact;
    return Container(
      decoration: BoxDecoration(
        color: SuonaColors.paper,
        borderRadius: BorderRadius.circular(small ? 18 : 28),
        border: Border.all(color: SuonaColors.line),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: SuonaColors.isDark ? 0.5 : 0.08),
            blurRadius: SuonaColors.isDark ? 50 : 30,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      padding: padding ?? (small ? const EdgeInsets.fromLTRB(10, 4, 10, 4) : const EdgeInsets.fromLTRB(20, 8, 20, 8)),
      child: child,
    );
  }
}

/// Fläche für Griffbrett und Griffbild.
class BoardCard extends StatelessWidget {
  const BoardCard({super.key, required this.child, this.maxWidth = 1160});
  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: SuonaCard(
          radius: context.compact ? 18 : 24,
          padding: context.compact ? const EdgeInsets.fromLTRB(6, 6, 8, 2) : const EdgeInsets.fromLTRB(10, 12, 14, 6),
          child: child,
        ),
      ),
    );
  }
}
