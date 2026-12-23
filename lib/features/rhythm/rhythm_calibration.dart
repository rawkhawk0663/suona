import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../app/l10n.dart';
import '../../app/theme.dart';
import '../../core/rhythm/band.dart';
import '../../core/rhythm/rhythm.dart';
import '../../core/rhythm/rhythm_player.dart';
import '../../core/suona_state.dart';
import '../../widgets/visuals.dart';
import 'rhythm_offset.dart';

enum _Phase { intro, running, result, failed }

/// Einstimmen: Suona spielt gleichmässige Klicks, das Kind tippt mit. Aus den
/// Abständen ergibt sich die Verzögerung des Geräts (Ton + Berührung).
///
/// 4 Klicks zum Reinkommen, dann 16, die zählen. Verschlafene oder doppelte
/// Tipper fallen weg ([Calibration.measure]). Ein eigener Tipp-Klang fehlt
/// absichtlich: Er käme selbst verzögert und würde das Tippen verziehen.
class RhythmCalibrationScreen extends StatefulWidget {
  const RhythmCalibrationScreen({super.key});

  @override
  State<RhythmCalibrationScreen> createState() => _RhythmCalibrationScreenState();
}

class _RhythmCalibrationScreenState extends State<RhythmCalibrationScreen> with SingleTickerProviderStateMixin {
  static const _lead = 4;
  static const _counted = 16;
  static const _beat = .6; // 100 Schläge pro Minute
  static const _start = .6;

  late final SuonaState _state;
  late final Ticker _ticker;
  final _focus = FocusNode();
  RhythmPlayer? _player;
  _Phase _phase = _Phase.intro;

  /// Abstand pro gezähltem Klick (null = nicht getippt).
  final _deltas = List<double?>.filled(_counted, null);
  int _click = -1;
  Calibration? _result;
  bool _pressed = false;
  bool _noSound = false;

  /// Immer vor dem Klick getippt (kein Gerät ist schneller als sein Ton).
  bool _tooEarly = false;

  @override
  void initState() {
    super.initState();
    _state = SuonaScope.read(context);
    _ticker = createTicker(_tick);
  }

  Future<void> _run() async {
    await _player?.dispose();
    final p = _player = RhythmPlayer();
    _deltas.fillRange(0, _counted, null);
    setState(() {
      _noSound = false;
      _tooEarly = false;
      _phase = _Phase.running;
      _click = -1;
      _result = null;
    });
    await p.load(renderClicks(start: _start, beat: _beat, count: _lead + _counted), sound: true);
    if (!mounted || _player != p) return;
    if (p.silent) {
      setState(() {
        _phase = _Phase.failed;
        _noSound = true;
      });
      return;
    }
    p.start();
    _ticker
      ..stop()
      ..start();
  }

  void _tick(Duration _) {
    final p = _player;
    if (p == null || _phase != _Phase.running) return;
    final t = p.time;
    final k = ((t - _start + _beat * .5) / _beat).floor();
    if (k != _click) setState(() => _click = k);
    if (t > _start + (_lead + _counted) * _beat + .3) _evaluate();
  }

  void _tap() {
    final p = _player;
    if (p == null || _phase != _Phase.running) return;
    final t = p.time;
    final k = ((t - _start) / _beat).round();
    final d = t - (_start + k * _beat);
    setState(() => _pressed = true);
    Future<void>.delayed(const Duration(milliseconds: 90), () {
      if (mounted) setState(() => _pressed = false);
    });
    final i = k - _lead;
    if (i < 0 || i >= _counted || _deltas[i] != null) return;
    setState(() => _deltas[i] = d);
  }

  void _evaluate() {
    _ticker.stop();
    final c = Calibration.measure([for (final d in _deltas) ?d], minimum: 8);
    final early = c != null && c.offset < -.04;
    setState(() {
      _result = c;
      _tooEarly = early;
      _phase = c == null || early ? _Phase.failed : _Phase.result;
    });
  }

  Future<void> _save(double? ms) async {
    await _state.updateSettings((s) => s.rhythmOffsetMs = ms == null ? null : RhythmOffset.clampMs(ms).roundToDouble());
    if (mounted) setState(() {});
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent) return e is KeyRepeatEvent ? KeyEventResult.handled : KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.escape) {
      Navigator.of(context).pop();
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.space ||
        k == LogicalKeyboardKey.enter ||
        k == LogicalKeyboardKey.keyF ||
        k == LogicalKeyboardKey.keyJ) {
      if (_phase == _Phase.running) {
        _tap();
      } else if (_phase != _Phase.running && k == LogicalKeyboardKey.enter) {
        unawaited(_run());
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _focus.dispose();
    unawaited(_player?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final small = context.compact;
    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: _onKey,
      child: Scaffold(
        body: AppBackground(
          child: SafeArea(
            child: Padding(
              padding: context.screenPadding,
              child: Column(
                children: [
                  ScreenHeader(
                    title: tr('Einstimmen', 'Tune in'),
                    subtitle: small ? null : tr('Damit Musik und Tippen zusammenpassen', 'So music and taps line up'),
                  ),
                  SizedBox(height: small ? 8 : 18),
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 760),
                        child: switch (_phase) {
                          _Phase.running => _running(),
                          _Phase.result => _resultView(),
                          _ => _intro(),
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------- Vorher ----------

  Widget _intro() {
    final small = context.compact;
    final failed = _phase == _Phase.failed;
    final s = _state.settings;
    final measured = RhythmOffset.measured(s);
    final ms = (RhythmOffset.of(s) * 1000).round();
    final explain = SuonaCard(
      padding: EdgeInsets.all(small ? 14 : 22),
      borderColor: failed ? SuonaColors.wrong : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              GradientIcon(
                failed ? Icons.replay_rounded : Icons.headphones_rounded,
                colors: failed ? SuonaColors.sun : SuonaColors.sky,
                size: small ? 38 : 48,
                circle: true,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  failed ? tr('Nochmal, bitte!', 'Once more, please!') : tr('So geht’s', 'How it works'),
                  style: display(small ? 20 : 24),
                ),
              ),
            ],
          ),
          SizedBox(height: small ? 8 : 12),
          Text(
            _noSound
                ? tr(
                    'Suona kann gerade keinen Ton abspielen. Ist das Gerät leise gestellt?',
                    'Suona can’t play sound right now. Is the device muted?',
                  )
                : _tooEarly
                ? tr(
                    'Du hast immer schon vor dem Klick getippt. Warte, bis du ihn hörst, und tippe genau dann.',
                    'You always tapped before the click. Wait until you hear it, then tap right then.',
                  )
                : failed
                ? tr(
                    'Suona hat zu wenige Tipper gehört. Tippe bei jedem Klick genau einmal.',
                    'Suona heard too few taps. Tap exactly once on every click.',
                  )
                : tr(
                    'Du hörst 20 Klicks. Tippe bei jedem Klick einmal, ganz gleichmässig. Hör dabei nur zu, schau nicht hin.',
                    'You’ll hear 20 clicks. Tap once on every click, nice and even. Just listen, don’t watch.',
                  ),
            style: body(small ? 15 : 17),
          ),
          SizedBox(height: small ? 4 : 6),
          Text(
            tr(
              'Am besten mit dem Ton, den du sonst auch benutzt (Lautsprecher oder Kopfhörer).',
              'Best with the sound you normally use (speakers or headphones).',
            ),
            style: body(small ? 13 : 15, color: SuonaColors.muted),
          ),
        ],
      ),
    );
    final current = SuonaCard(
      padding: EdgeInsets.symmetric(horizontal: small ? 14 : 22, vertical: small ? 10 : 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  tr('Verzögerung jetzt', 'Current delay'),
                  style: body(small ? 13 : 15, color: SuonaColors.muted, weight: FontWeight.w600),
                ),
                Text('$ms ms', style: display(small ? 24 : 30)),
                Text(
                  measured ? tr('eingestimmt', 'tuned in') : tr('geschätzt', 'estimated'),
                  style: body(small ? 12 : 14, color: SuonaColors.muted),
                ),
              ],
            ),
          ),
          _FineTune(onMinus: () => _save(ms - 5), onPlus: () => _save(ms + 5)),
          if (measured)
            IconButton(
              tooltip: tr('Wieder schätzen', 'Use estimate'),
              onPressed: () => _save(null),
              icon: Icon(Icons.restart_alt_rounded, color: SuonaColors.muted),
            ),
        ],
      ),
    );
    final start = GradientButton(
      label: failed ? tr('Nochmal', 'Again') : tr('Start', 'Start'),
      icon: Icons.play_arrow_rounded,
      height: small ? 52 : 62,
      fontSize: small ? 19 : 23,
      onPressed: _run,
    );
    if (small) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(flex: 3, child: SingleChildScrollView(child: explain)),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [current, const SizedBox(height: 12), start],
            ),
          ),
        ],
      );
    }
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [explain, const SizedBox(height: 14), current, const SizedBox(height: 26), start],
      ),
    );
  }

  // ---------- Während ----------

  Widget _running() {
    final small = context.compact;
    final counting = _click >= _lead;
    final dots = Wrap(
      alignment: WrapAlignment.center,
      spacing: small ? 6 : 9,
      runSpacing: 8,
      children: [
        for (var i = 0; i < _counted; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: small ? 14 : 20,
            height: small ? 14 : 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: _deltas[i] != null ? gradientOf(SuonaColors.mint) : null,
              color: _deltas[i] != null ? null : SuonaColors.track,
              border: i == _click - _lead ? Border.all(color: SuonaColors.ink, width: 2) : null,
            ),
          ),
      ],
    );
    final label = Text(
      _click < 0
          ? tr('Gleich geht’s los …', 'Here we go …')
          : counting
          ? tr('Weiter so!', 'Keep going!')
          : tr('Hör zu: ${_click + 1} …', 'Listen: ${_click + 1} …'),
      textAlign: TextAlign.center,
      style: display(small ? 20 : 26),
    );
    final pad = Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) => _tap(),
      child: AnimatedScale(
        scale: _pressed ? .97 : 1,
        duration: const Duration(milliseconds: 70),
        child: Container(
          decoration: BoxDecoration(
            gradient: gradientOf(SuonaColors.sky),
            borderRadius: BorderRadius.circular(small ? 22 : 30),
          ),
          alignment: Alignment.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.touch_app_rounded, color: Colors.white, size: small ? 40 : 56),
              const SizedBox(height: 6),
              Text(tr('Mittippen', 'Tap along'), style: display(small ? 22 : 30, color: Colors.white)),
            ],
          ),
        ),
      ),
    );
    if (small) {
      return Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [label, const SizedBox(height: 14), dots],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(width: 220, child: pad),
        ],
      );
    }
    return Column(
      children: [
        const SizedBox(height: 10),
        label,
        const SizedBox(height: 18),
        dots,
        const SizedBox(height: 24),
        Expanded(child: pad),
        const SizedBox(height: 10),
      ],
    );
  }

  // ---------- Ergebnis ----------

  Widget _resultView() {
    final small = context.compact;
    final c = _result!;
    final ms = RhythmOffset.clampMs(c.offset * 1000).round();
    final taps = [for (final d in _deltas) ?d];
    final card = SuonaCard(
      padding: EdgeInsets.all(small ? 14 : 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            tr('Gemessen', 'Measured'),
            style: body(small ? 14 : 16, color: SuonaColors.muted, weight: FontWeight.w600),
          ),
          Text('$ms ms', style: display(small ? 34 : 46)),
          SizedBox(height: small ? 8 : 12),
          SizedBox(
            width: double.infinity,
            height: small ? 46 : 60,
            child: _Scatter(taps: taps, center: c.offset),
          ),
          SizedBox(height: small ? 8 : 12),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                c.steady ? Icons.check_circle_rounded : Icons.info_rounded,
                color: c.steady ? SuonaColors.ok : SuonaColors.gold,
                size: 22,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  c.steady
                      ? tr(
                          'Sehr gleichmässig getippt. Der Wert ist zuverlässig.',
                          'Very even tapping. The value is reliable.',
                        )
                      : tr(
                          'Etwas ungleichmässig. Nochmal tippen gibt einen genaueren Wert.',
                          'A bit uneven. Tapping again gives a more exact value.',
                        ),
                  style: body(small ? 14 : 16, weight: FontWeight.w600),
                ),
              ),
            ],
          ),
          Text(
            tr('${c.used} von $_counted Tippern zählten', '${c.used} of $_counted taps counted'),
            style: body(small ? 12 : 14, color: SuonaColors.muted),
          ),
        ],
      ),
    );
    final buttons = Wrap(
      spacing: 12,
      runSpacing: 10,
      alignment: WrapAlignment.center,
      direction: small ? Axis.vertical : Axis.horizontal,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        GradientButton(
          label: tr('Übernehmen', 'Use it'),
          icon: Icons.check_rounded,
          height: small ? 50 : 58,
          fontSize: small ? 18 : 21,
          onPressed: () async {
            await _save(ms.toDouble());
            if (mounted) Navigator.of(context).pop(true);
          },
        ),
        GradientButton(
          label: tr('Nochmal', 'Again'),
          icon: Icons.replay_rounded,
          secondary: true,
          height: small ? 50 : 58,
          fontSize: small ? 18 : 21,
          onPressed: _run,
        ),
      ],
    );
    if (small) {
      return Row(
        children: [
          Expanded(child: SingleChildScrollView(child: card)),
          const SizedBox(width: 14),
          buttons,
        ],
      );
    }
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(constraints: const BoxConstraints(maxWidth: 600), child: card),
          const SizedBox(height: 24),
          buttons,
        ],
      ),
    );
  }
}

/// −5 / +5 ms zum Feinstellen.
class _FineTune extends StatelessWidget {
  const _FineTune({required this.onMinus, required this.onPlus});
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    Widget b(String label, VoidCallback onTap, String tip) => Tooltip(
      message: tip,
      child: InfoPill(
        onTap: onTap,
        child: Text(label, style: display(context.compact ? 15 : 17)),
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        b('−5', onMinus, tr('Etwas früher', 'A bit earlier')),
        const SizedBox(width: 8),
        b('+5', onPlus, tr('Etwas später', 'A bit later')),
      ],
    );
  }
}

/// Die Tipper als Punkte: links zu früh, rechts zu spät, in der Mitte der
/// gemessene Wert.
class _Scatter extends StatelessWidget {
  const _Scatter({required this.taps, required this.center});
  final List<double> taps;
  final double center;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _ScatterPainter(
        taps: taps,
        center: center,
        line: SuonaColors.line,
        muted: SuonaColors.muted,
        dot: SuonaColors.blue,
        mid: SuonaColors.accent,
        early: tr('früher', 'earlier'),
        late: tr('später', 'later'),
      ),
    );
  }
}

class _ScatterPainter extends CustomPainter {
  _ScatterPainter({
    required this.taps,
    required this.center,
    required this.line,
    required this.muted,
    required this.dot,
    required this.mid,
    required this.early,
    required this.late,
  });
  final List<double> taps;
  final double center;
  final Color line, muted, dot, mid;
  final String early, late;

  /// ± so viele Sekunden um die Mitte.
  static const _span = .15;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final y = h * .42;
    final r = RRect.fromRectAndRadius(Rect.fromLTRB(0, y - 3, w, y + 3), const Radius.circular(3));
    canvas.drawRRect(r, Paint()..color = line);
    double xOf(double d) => w / 2 + ((d - center) / _span).clamp(-1.0, 1.0) * (w / 2 - 8);
    for (final ms in [-.1, -.05, .05, .1]) {
      final x = xOf(center + ms);
      canvas.drawLine(
        Offset(x, y - 7),
        Offset(x, y + 7),
        Paint()
          ..color = line
          ..strokeWidth = 1.5,
      );
    }
    final p = Paint()..color = dot.withValues(alpha: .75);
    final rnd = Random(3);
    for (final d in taps) {
      canvas.drawCircle(Offset(xOf(d), y + (rnd.nextDouble() - .5) * 8), 5.5, p);
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(w / 2, y), width: 4, height: 26),
        const Radius.circular(2),
      ),
      Paint()..color = mid,
    );
    void label(String s, bool left) {
      final tp = TextPainter(
        text: TextSpan(
          text: s,
          style: body(12.5, color: muted, weight: FontWeight.w600),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(left ? 0 : w - tp.width, h - tp.height));
    }

    label(early, true);
    label(late, false);
  }

  @override
  bool shouldRepaint(_ScatterPainter old) => old.taps != taps || old.center != center || old.dot != dot;
}
