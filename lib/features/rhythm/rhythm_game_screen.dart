import 'dart:async';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../app/error_log.dart';
import '../../app/l10n.dart';
import '../../app/theme.dart';
import '../../core/audio/sounds.dart';
import '../../core/game/difficulty.dart';
import '../../core/game/rewards.dart';
import '../../core/profiles/profile.dart';
import '../../core/rhythm/band.dart';
import '../../core/rhythm/rhythm.dart';
import '../../core/rhythm/rhythm_player.dart';
import '../../core/suona_state.dart';
import '../../widgets/game_parts.dart';
import '../../widgets/visuals.dart';
import '../quiz/result_screen.dart';
import 'rhythm_lane.dart';
import 'rhythm_offset.dart';

/// Was gespielt wird.
class RhythmConfig {
  const RhythmConfig({
    required this.mode,
    required this.level,
    required this.tempo,
    required this.groove,
    this.help = false,
  });
  final RhythmMode mode;
  final int level;
  final int tempo;
  final Groove groove;

  /// Ein leiser Klick auf jeder Note (zum Lernen).
  final bool help;
}

/// Rückmeldung auf einen Tipper.
class _Feedback {
  const _Feedback(this.hit, this.delta, {this.extra = false, this.coins = 0});
  final Hit? hit;
  final double delta;
  final bool extra;
  final int coins;
}

/// Eine Rhythmus-Runde: die Band spielt, die Noten laufen zur Linie, das
/// Kind tippt (grosse Fläche, Leertaste, Enter, F oder J).
class RhythmGameScreen extends StatefulWidget {
  const RhythmGameScreen({super.key, required this.profileId, required this.config});
  final String profileId;
  final RhythmConfig config;

  @override
  State<RhythmGameScreen> createState() => _RhythmGameScreenState();
}

class _RhythmGameScreenState extends State<RhythmGameScreen> with SingleTickerProviderStateMixin {
  late final SuonaState _state;
  late final Profile _profile;
  late final RhythmRound _round;
  final _player = RhythmPlayer();
  final _time = ValueNotifier<double>(-1);
  final _count = ValueNotifier<int>(-1);

  /// Gerade spielt die Band vor (Nachklatschen).
  final _listening = ValueNotifier<bool>(false);
  final _focus = FocusNode();
  late final Ticker _ticker;

  /// Verzögerung des Geräts (Sekunden).
  late final double _offset;

  bool _loading = true;
  bool _running = false;
  bool _finished = false;
  bool _pressed = false;
  _Feedback? _fb;
  int _fbId = 0;
  Timer? _fbTimer;

  /// Ergebnis pro Takt zum Mittippen (für die Punkte oben).
  final _barResults = <bool>[];
  late final List<int> _playBars;

  /// Bild etwas früher als das Urteil: Auge und Finger brauchen auch Zeit
  /// (Bildschirm und Berührung), sonst wirkt das Band gegenüber der Musik spät.
  static const _visualLead = .03;

  @override
  void initState() {
    super.initState();
    _state = SuonaScope.read(context);
    _profile = _state.profiles.firstWhere((p) => p.id == widget.profileId);
    _offset = RhythmOffset.of(_state.settings);
    final c = widget.config;
    _round = RhythmRound.plan(
      mode: c.mode,
      level: c.level,
      tempo: c.tempo,
      groove: c.groove,
      difficulty: _profile.difficulty,
    );
    _playBars = [
      for (var i = 0; i < _round.bars.length; i++)
        if (_round.bars[i].kind != BarKind.call) i,
    ];
    _ticker = createTicker(_tick);
    unawaited(_prepare());
  }

  Future<void> _prepare() async {
    final spec = BandSpec.of(_round, help: widget.config.help);
    Float32List track;
    try {
      track = await _render(spec);
    } catch (e, st) {
      // Notfalls hier rechnen (dauert einen Moment länger).
      ErrorLog.record(e, st, where: 'Rhythmus: Band im Hintergrund');
      track = renderBand(spec);
    }
    await _player.load(track, sound: _state.settings.sound);
    if (!mounted) return;
    setState(() => _loading = false);
    // Kurz durchatmen, dann geht es los.
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    _player.start();
    _running = true;
    _ticker.start();
  }

  /// Im Hintergrund rechnen. Statisch, damit nur [spec] mitgeht und nicht
  /// der ganze Bildschirm.
  static Future<Float32List> _render(BandSpec spec) => Isolate.run(() => renderBand(spec));

  void _tick(Duration _) {
    if (!_running) return;
    final t = _player.time - _offset;
    _time.value = t + _visualLead;
    // Einzählen: 1 2 3 4 (nach dem Ton, den man hört).
    final beat = ((t - _round.countIn) / _round.beat).floor();
    _count.value = t >= _round.countIn && beat < 4 ? beat : (beat >= 4 ? 4 : -1);
    final bi = ((t - _round.firstBar) / (4 * _round.beat)).floor();
    _listening.value = bi >= 0 && bi < _round.bars.length && _round.bars[bi].kind == BarKind.call;
    final missed = _round.sweep(t);
    if (missed.isNotEmpty) {
      _show(const _Feedback(Hit.miss, 0));
    }
    _updateBars(t);
    if (t >= _round.end + .5) unawaited(_finish());
  }

  /// Fertige Takte bewerten (für die Punkte oben).
  void _updateBars(double t) {
    while (_barResults.length < _playBars.length) {
      final bi = _playBars[_barResults.length];
      final b = _round.bars[bi];
      if (t < b.start + 4 * _round.beat + _round.windows.reach) return;
      final notes = _round.notes.where((n) => n.bar == bi).toList();
      final score = notes.isEmpty ? 1.0 : notes.fold(0.0, (s, n) => s + (n.hit?.value ?? 0)) / notes.length;
      setState(() => _barResults.add(score >= .7));
    }
  }

  void _tap() {
    if (!_running || _finished) return;
    final t = _player.time - _offset;
    _player.tapSound();
    final r = _round.tap(t);
    setState(() => _pressed = true);
    Future<void>.delayed(const Duration(milliseconds: 90), () {
      if (mounted) setState(() => _pressed = false);
    });
    if (r.hit != null || r.extra) _show(_Feedback(r.hit, r.delta, extra: r.extra, coins: r.coins));
  }

  void _show(_Feedback f) {
    _fbTimer?.cancel();
    setState(() {
      _fb = f;
      _fbId++;
    });
    _fbTimer = Timer(const Duration(milliseconds: 700), () {
      if (mounted) setState(() => _fb = null);
    });
  }

  Future<void> _finish() async {
    if (_finished) return;
    _finished = true;
    _running = false;
    _ticker.stop();
    _round.sweep(double.infinity);
    final stars = _round.stars;
    final bonus = bonusForStars(stars);
    final level = widget.config.level;
    final first = _profile.rhythm.record(level, stars);
    _profile
      ..coins += _round.coins + bonus
      ..roundsPlayed += 1;
    final streak = _profile.streak.registerPractice(DateTime.now());
    await _state.saveProfile(_profile);
    if (stars == 3) unawaited(Sounds.instance.fanfare());
    if (!mounted) return;
    final shift = _round.suggestedShift;
    final perc = (_round.accuracy * 100).round();
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => ResultScreen(
          profileId: _profile.id,
          arcade: false,
          again: (_) => RhythmGameScreen(profileId: _profile.id, config: widget.config),
          correct: _round.hits,
          total: _round.notes.length,
          coins: _round.coins + bonus,
          bonus: bonus,
          stars: stars,
          newRecord: first,
          streakEvent: streak,
          summary: tr('$perc % genau', '$perc % accurate'),
          extra: RhythmSummary(round: _round, shift: shift, offset: _offset),
        ),
      ),
    );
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
        k == LogicalKeyboardKey.numpadEnter ||
        k == LogicalKeyboardKey.keyF ||
        k == LogicalKeyboardKey.keyJ) {
      _tap();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  void dispose() {
    _running = false;
    _ticker.dispose();
    _fbTimer?.cancel();
    _time.dispose();
    _count.dispose();
    _listening.dispose();
    _focus.dispose();
    unawaited(_player.dispose());
    super.dispose();
  }

  // ---------- Aufbau ----------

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
                  _header(),
                  SizedBox(height: small ? 8 : 14),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, c) => small && c.maxWidth >= 600 ? _sideBySide() : _stacked(c),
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

  Widget _header() {
    final small = context.compact || context.narrow;
    final combo = _round.combo.multiplier;
    return Row(
      children: [
        RoundIconButton(
          icon: Icons.close_rounded,
          tooltip: tr('Beenden', 'Quit'),
          onPressed: () => Navigator.of(context).pop(),
        ),
        SizedBox(width: small ? 10 : 14),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: ProgressDots(
              total: _playBars.length,
              results: _barResults,
              size: small ? 14 : 20,
              unit: (n, t) => tr('Takt $n von $t', 'Bar $n of $t'),
            ),
          ),
        ),
        SizedBox(width: small ? 8 : 12),
        if (combo > 1) ...[ComboBadge(combo), SizedBox(width: small ? 8 : 12)],
        InfoPill(child: CoinCount(_profile.coins + _round.coins, size: small ? 18 : 21)),
      ],
    );
  }

  /// Tablet und Computer: Notenband oben, Tippfläche darunter.
  Widget _stacked(BoxConstraints c) {
    final padH = (c.maxHeight * .34).clamp(130.0, 240.0);
    return Column(
      children: [
        Expanded(child: _lane()),
        SizedBox(height: context.narrow ? 12 : 18),
        SizedBox(height: padH, child: _pad()),
      ],
    );
  }

  /// Handy quer: Notenband links, Tippfläche rechts (Daumen).
  Widget _sideBySide() {
    return Row(
      children: [
        Expanded(child: _lane()),
        const SizedBox(width: 12),
        SizedBox(width: 210, child: _pad()),
      ],
    );
  }

  Widget _lane() {
    final small = context.compact;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180, maxHeight: 380),
        child: PaperCard(
          padding: EdgeInsets.zero,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(small ? 18 : 28),
            child: Stack(
              fit: StackFit.expand,
              children: [
                RepaintBoundary(
                  child: CustomPaint(
                    painter: RhythmLanePainter(
                      round: _round,
                      time: _time,
                      listenLabel: tr('Hör zu', 'Listen'),
                      yourTurnLabel: tr('Jetzt du!', 'Your turn!'),
                    ),
                  ),
                ),
                if (_loading) _loadingOverlay(),
                _countOverlay(),
                // Rückmeldung gleich rechts unter der Ziellinie, dort wo das Auge ist.
                LayoutBuilder(
                  builder: (context, c) => Stack(
                    children: [
                      Positioned(
                        left: max(56.0, c.maxWidth * RhythmLanePainter.hitX) + (small ? 10 : 16),
                        top: c.maxHeight * .64 + (small ? 12 : 22),
                        child: _feedback(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _loadingOverlay() {
    return Container(
      color: SuonaColors.paper,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 34,
            height: 34,
            child: CircularProgressIndicator(strokeWidth: 3.5, color: SuonaColors.paperBrand),
          ),
          const SizedBox(height: 14),
          Text(
            tr('Die Band stimmt die Instrumente …', 'The band is tuning up …'),
            style: display(18, color: SuonaColors.paperInk),
          ),
        ],
      ),
    );
  }

  /// „1 2 3 4“ beim Einzählen.
  Widget _countOverlay() {
    final small = context.compact;
    return ValueListenableBuilder<int>(
      valueListenable: _count,
      builder: (context, n, _) {
        if (n < 0 || n >= 4) return const SizedBox.shrink();
        return IgnorePointer(
          child: Align(
            alignment: const Alignment(.25, -.35),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 4; i++)
                  AnimatedScale(
                    scale: i == n ? 1.25 : 1,
                    duration: const Duration(milliseconds: 90),
                    child: Container(
                      width: small ? 44 : 60,
                      height: small ? 44 : 60,
                      margin: EdgeInsets.symmetric(horizontal: small ? 5 : 8),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: i <= n ? gradientOf(SuonaColors.brand) : null,
                        color: i <= n ? null : SuonaColors.paperInk.withValues(alpha: .06),
                      ),
                      child: Text(
                        '${i + 1}',
                        style: display(small ? 22 : 30, color: i <= n ? Colors.white : SuonaColors.paperMuted),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _feedback() {
    final f = _fb;
    if (f == null) return const SizedBox.shrink();
    final small = context.compact;
    final (String text, List<Color> colors, IconData icon) = switch (f) {
      _Feedback(extra: true) => (
        tr('Zu viel', 'Extra tap'),
        [SuonaColors.muted, SuonaColors.muted],
        Icons.block_rounded,
      ),
      _Feedback(hit: Hit.perfect) => (tr('Perfekt!', 'Perfect!'), SuonaColors.mint, Icons.auto_awesome_rounded),
      _Feedback(hit: Hit.good) => (tr('Gut', 'Good'), SuonaColors.mint, Icons.check_rounded),
      _Feedback(hit: Hit.close) => (tr('Knapp', 'Close'), SuonaColors.sun, Icons.check_rounded),
      _ => (tr('Verpasst', 'Missed'), [SuonaColors.wrong, SuonaColors.wrong], Icons.close_rounded),
    };
    final timing = f.hit == Hit.good || f.hit == Hit.close
        ? (f.delta < 0 ? tr('zu früh', 'early') : tr('zu spät', 'late'))
        : null;
    return TweenAnimationBuilder<double>(
      key: ValueKey(_fbId),
      tween: Tween(begin: .82, end: 1),
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOutBack,
      builder: (context, s, child) => Transform.scale(scale: s, child: child),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: small ? 12 : 18, vertical: small ? 5 : 8),
        decoration: BoxDecoration(
          gradient: gradientOf(colors, horizontal: true),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: small ? 18 : 24),
            SizedBox(width: small ? 6 : 8),
            Text(text, style: display(small ? 16 : 22, color: Colors.white)),
            if (timing != null) ...[
              const SizedBox(width: 8),
              Text(
                timing,
                style: display(small ? 13 : 16, color: Colors.white.withValues(alpha: .85), weight: FontWeight.w600),
              ),
            ],
            if (f.coins > 0) ...[
              SizedBox(width: small ? 8 : 10),
              Text('+${f.coins}', style: display(small ? 14 : 18, color: Colors.white.withValues(alpha: .95))),
            ],
          ],
        ),
      ),
    );
  }

  /// Die grosse Tippfläche. Reagiert schon beim Herunterdrücken (nicht erst
  /// beim Loslassen), sonst käme jeder Tipper zu spät an.
  Widget _pad() {
    final small = context.compact;
    final desktop = switch (Theme.of(context).platform) {
      TargetPlatform.windows || TargetPlatform.linux || TargetPlatform.macOS => true,
      _ => false,
    };
    return ValueListenableBuilder<bool>(
      valueListenable: _listening,
      builder: (context, listening, _) {
        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (_) => _tap(),
          child: AnimatedScale(
            scale: _pressed ? .97 : 1,
            duration: const Duration(milliseconds: 70),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              decoration: BoxDecoration(
                gradient: gradientOf(listening ? SuonaColors.sky : SuonaColors.brand),
                borderRadius: BorderRadius.circular(small ? 22 : 30),
              ),
              alignment: Alignment.center,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    listening ? Icons.hearing_rounded : Icons.touch_app_rounded,
                    color: Colors.white,
                    size: small ? 40 : 56,
                  ),
                  SizedBox(height: small ? 4 : 8),
                  Text(
                    listening ? tr('Hör zu …', 'Listen …') : tr('Tippen', 'Tap'),
                    style: display(small ? 22 : 30, color: Colors.white),
                  ),
                  if (desktop && !small)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(tr('oder', 'or'), style: body(15, color: Colors.white.withValues(alpha: .85))),
                          const SizedBox(width: 8),
                          const KeyCap(),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Karte auf dem Ergebnis: Treffer nach Art, ob eher zu früh oder zu spät,
/// und wenn es gleichmässig daneben lag, der Vorschlag, die Verzögerung
/// anzupassen.
class RhythmSummary extends StatefulWidget {
  const RhythmSummary({super.key, required this.round, required this.shift, required this.offset});
  final RhythmRound round;

  /// Vorschlag (Sekunden) oder null.
  final double? shift;

  /// Verzögerung während der Runde (Sekunden).
  final double offset;

  @override
  State<RhythmSummary> createState() => _RhythmSummaryState();
}

class _RhythmSummaryState extends State<RhythmSummary> {
  bool _applied = false;

  Future<void> _apply() async {
    final state = SuonaScope.read(context);
    final ms = RhythmOffset.clampMs((widget.offset + widget.shift!) * 1000).roundToDouble();
    await state.updateSettings((s) => s.rhythmOffsetMs = ms);
    if (mounted) setState(() => _applied = true);
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.round;
    final small = context.compact;
    // Wie beim Vorschlag: Median ohne Ausreisser, damit beide Zahlen passen.
    final deltas = [
      for (final n in r.notes)
        if (n.hit != null && n.hit != Hit.miss) n.delta,
    ];
    final mean = (Calibration.measure(deltas, minimum: 4)?.offset ?? r.meanDelta) * 1000;
    final hint = r.hits < 4
        ? null
        : mean.abs() < 20
        ? tr('Genau im Takt!', 'Right on the beat!')
        : mean < 0
        ? tr('Eher etwas zu früh (${mean.abs().round()} ms)', 'A little early (${mean.abs().round()} ms)')
        : tr('Eher etwas zu spät (${mean.round()} ms)', 'A little late (${mean.round()} ms)');
    // Ein Balken: Anteil jeder Trefferart an allen Noten, darunter die Legende.
    final parts = [
      (tr('Perfekt', 'Perfect'), r.count(Hit.perfect), SuonaColors.mint),
      (tr('Gut', 'Good'), r.count(Hit.good), SuonaColors.sky),
      (tr('Knapp', 'Close'), r.count(Hit.close), SuonaColors.sun),
      (tr('Verpasst', 'Missed'), r.count(Hit.miss), [SuonaColors.wrong, SuonaColors.wrong]),
    ];
    final barHeight = small ? 12.0 : 16.0;
    final bar = ClipRRect(
      borderRadius: BorderRadius.circular(barHeight / 2),
      child: SizedBox(
        height: barHeight,
        width: double.infinity,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (_, n, colors) in parts)
              if (n > 0)
                Expanded(
                  flex: n,
                  child: DecoratedBox(decoration: BoxDecoration(gradient: gradientOf(colors, horizontal: true))),
                ),
          ],
        ),
      ),
    );
    Widget legend(String label, int n, List<Color> colors) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: small ? 10 : 12,
          height: small ? 10 : 12,
          decoration: BoxDecoration(shape: BoxShape.circle, gradient: gradientOf(colors)),
        ),
        const SizedBox(width: 6),
        Text(
          '$label ',
          style: body(small ? 13 : 15, color: SuonaColors.muted, weight: FontWeight.w600),
        ),
        Text('$n', style: display(small ? 14 : 16)),
      ],
    );
    final shift = widget.shift;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: SuonaCard(
        padding: EdgeInsets.symmetric(horizontal: small ? 12 : 18, vertical: small ? 10 : 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (r.notes.isNotEmpty) bar,
            SizedBox(height: small ? 8 : 10),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: small ? 12 : 18,
              runSpacing: 6,
              children: [
                for (final (label, n, colors) in parts) legend(label, n, colors),
                if (r.extra > 0) legend(tr('Zu viel', 'Extra'), r.extra, [SuonaColors.muted, SuonaColors.muted]),
              ],
            ),
            if (hint != null) ...[
              SizedBox(height: small ? 6 : 8),
              Text(
                hint,
                textAlign: TextAlign.center,
                style: body(small ? 14 : 16, weight: FontWeight.w600),
              ),
            ],
            if (shift != null) ...[
              SizedBox(height: small ? 8 : 12),
              if (_applied)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle_rounded, color: SuonaColors.ok, size: 22),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        tr('Angepasst. Nächstes Mal passt es besser.', 'Adjusted. It’ll fit better next time.'),
                        style: body(small ? 14 : 15, weight: FontWeight.w600),
                      ),
                    ),
                  ],
                )
              else ...[
                Text(
                  tr(
                    'Du warst ganz gleichmässig ${shift < 0 ? 'zu früh' : 'zu spät'}. Das kann am Gerät liegen.',
                    'You were evenly ${shift < 0 ? 'early' : 'late'}. That may be the device.',
                  ),
                  textAlign: TextAlign.center,
                  style: body(small ? 13 : 15, color: SuonaColors.muted),
                ),
                const SizedBox(height: 8),
                GradientButton(
                  label: tr('Gerät anpassen', 'Adjust device'),
                  icon: Icons.tune_rounded,
                  colors: SuonaColors.sky,
                  height: small ? 40 : 46,
                  fontSize: small ? 15 : 16,
                  onPressed: _apply,
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

/// Tempo-Vorschlag nach Stufe des Kindes.
int defaultRhythmTempo(Profile p) => switch (p.difficulty) {
  Difficulty.mini => 70,
  Difficulty.junior => 80,
  Difficulty.teen => 90,
  Difficulty.pro => 100,
};

/// Die Leertaste als kleine Taste gezeichnet (auf der Tippfläche).
class KeyCap extends StatelessWidget {
  const KeyCap({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(7),
        border: Border(
          left: BorderSide(color: Colors.white.withValues(alpha: .6)),
          top: BorderSide(color: Colors.white.withValues(alpha: .6)),
          right: BorderSide(color: Colors.white.withValues(alpha: .6)),
          bottom: BorderSide(color: Colors.white.withValues(alpha: .6), width: 3),
        ),
      ),
      child: Text(
        tr('Leertaste', 'Space'),
        style: body(14, color: Colors.white, weight: FontWeight.w600),
      ),
    );
  }
}
