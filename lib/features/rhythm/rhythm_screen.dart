import 'package:flutter/material.dart';

import '../../app/l10n.dart';
import '../../app/theme.dart';
import '../../core/profiles/profile.dart';
import '../../core/rhythm/rhythm.dart';
import '../../core/suona_state.dart';
import '../../widgets/visuals.dart';
import 'rhythm_calibration.dart';
import 'rhythm_game_screen.dart';
import 'rhythm_offset.dart';

/// Rhythmus vorbereiten: Spielart, Stufe, Musikstil, Tempo, Einstimmen.
/// Die Wahl merkt sich das Profil (`Profile.rhythm`).
class RhythmScreen extends StatefulWidget {
  const RhythmScreen({super.key, required this.profileId});
  final String profileId;

  @override
  State<RhythmScreen> createState() => _RhythmScreenState();
}

class _RhythmScreenState extends State<RhythmScreen> {
  static const _minTempo = 56, _maxTempo = 140;

  Profile? _p(SuonaState s) => s.profiles.where((p) => p.id == widget.profileId).firstOrNull;

  void _set(Profile p, void Function() change) {
    setState(change);
    SuonaScope.read(context).saveProfile(p);
  }

  int _tempo(Profile p) => (p.rhythm.tempo ?? defaultRhythmTempo(p)).clamp(_minTempo, _maxTempo);

  void _start(Profile p) {
    final r = p.rhythm;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RhythmGameScreen(
          profileId: p.id,
          config: RhythmConfig(mode: r.mode, level: r.level, tempo: _tempo(p), groove: r.groove, help: r.help),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = SuonaScope.of(context);
    final p = _p(state);
    if (p == null) return const Scaffold();
    final small = context.compact;
    final gap = SizedBox(height: small ? 14 : 22);
    final r = p.rhythm;
    final summary = [
      r.mode.label,
      RhythmLevel.all[r.level].name,
      r.groove.label,
      tr('Tempo ${_tempo(p)}', 'tempo ${_tempo(p)}'),
    ].join(', ');
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: small
                        ? const EdgeInsets.fromLTRB(16, 10, 16, 24)
                        : const EdgeInsets.fromLTRB(28, 20, 28, 28),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 860),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ScreenHeader(
                            title: tr('Rhythmus', 'Rhythm'),
                            subtitle: tr('Mit der Band im Takt', 'In time with the band'),
                            trailing: [
                              if (small)
                                GradientButton(
                                  label: tr('Los', 'Go'),
                                  icon: Icons.play_arrow_rounded,
                                  onPressed: () => _start(p),
                                )
                              else
                                InfoPill(child: CoinCount(p.coins, size: 21)),
                            ],
                          ),
                          gap,
                          _label(tr('Was willst du spielen?', 'What do you want to play?')),
                          const SizedBox(height: 8),
                          _modes(p),
                          gap,
                          _label(tr('Welche Noten?', 'Which notes?')),
                          const SizedBox(height: 8),
                          _levels(p),
                          gap,
                          _label(tr('Welche Musik?', 'Which music?')),
                          const SizedBox(height: 8),
                          _grooves(p),
                          gap,
                          _tempoCard(p),
                          SizedBox(height: small ? 10 : 14),
                          _syncCard(state),
                          if (!state.settings.sound) ...[SizedBox(height: small ? 10 : 14), _soundOff()],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // Feste Leiste: was gewählt ist, daneben „Los“ (immer sichtbar).
              if (!small)
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: SuonaColors.card,
                    border: Border(top: BorderSide(color: SuonaColors.line)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 860),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                summary,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: body(16, color: SuonaColors.muted, weight: FontWeight.w600),
                              ),
                            ),
                            const SizedBox(width: 16),
                            GradientButton(
                              label: tr('Los', 'Go'),
                              icon: Icons.play_arrow_rounded,
                              height: 60,
                              fontSize: 22,
                              onPressed: () => _start(p),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Text(text, style: display(context.compact ? 18 : 21));

  Widget _modes(Profile p) {
    final small = context.compact;
    Widget card(RhythmMode m, IconData icon) => Expanded(
      child: ChoiceCard(
        selected: p.rhythm.mode == m,
        glow: false,
        mark: true,
        radius: 20,
        padding: EdgeInsets.symmetric(vertical: small ? 10 : 14, horizontal: 12),
        onTap: () => _set(p, () => p.rhythm.mode = m),
        child: Row(
          children: [
            GradientIcon(icon, colors: SuonaColors.brand, size: small ? 38 : 48, circle: true),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(m.label, style: display(small ? 17 : 20)),
                  Text(m.help, style: body(small ? 12.5 : 14, color: SuonaColors.muted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          card(RhythmMode.read, Icons.queue_music_rounded),
          const SizedBox(width: 10),
          card(RhythmMode.echo, Icons.hearing_rounded),
        ],
      ),
    );
  }

  /// Bravura-Beispiel pro Stufe.
  static const _samples = [
    '\u{E1D5}\u2002\u{E4E5}',
    '\u{E1D3}\u2002\u{E1D2}',
    '\u{E1D5}\u2002\u{E1D7}',
    '\u{E1D5}\u{E1E7}\u2002\u{E1D7}',
    '\u{E1D7}\u2002\u{E1D9}',
    '', // Triolen: [_TripletSample]
  ];

  Widget _levels(Profile p) {
    final small = context.compact;
    return Row(
      children: [
        for (var i = 0; i < RhythmLevel.all.length; i++) ...[
          if (i > 0) SizedBox(width: small ? 6 : 10),
          Expanded(
            child: ChoiceCard(
              selected: p.rhythm.level == i,
              glow: false,
              mark: true,
              radius: 18,
              padding: EdgeInsets.symmetric(vertical: small ? 8 : 12, horizontal: 4),
              onTap: () => _set(p, () => p.rhythm.level = i),
              child: Column(
                children: [
                  i == 5
                      ? SizedBox(
                          width: (small ? 26 : 34) * 1.7,
                          height: (small ? 26 : 34) * 1.35,
                          child: CustomPaint(painter: _TripletSample(SuonaColors.ink)),
                        )
                      : Text(
                          _samples[i],
                          style: TextStyle(
                            fontFamily: 'Bravura',
                            fontSize: small ? 26 : 34,
                            height: 1.35,
                            color: SuonaColors.ink,
                          ),
                        ),
                  Text(
                    RhythmLevel.all[i].name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: display(small ? 13 : 16),
                  ),
                  const SizedBox(height: 2),
                  _Stars(p.rhythm.stars[i]),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _grooves(Profile p) {
    final small = context.compact;
    IconData icon(Groove g) => switch (g) {
      Groove.rock => Icons.local_fire_department_rounded,
      Groove.pop => Icons.auto_awesome_rounded,
      Groove.reggae => Icons.wb_sunny_rounded,
    };
    return Row(
      children: [
        for (final g in Groove.values) ...[
          if (g.index > 0) SizedBox(width: small ? 6 : 10),
          Expanded(
            child: ChoiceCard(
              selected: p.rhythm.groove == g,
              glow: false,
              mark: true,
              radius: 18,
              padding: EdgeInsets.symmetric(vertical: small ? 8 : 12, horizontal: 8),
              onTap: () => _set(p, () => p.rhythm.groove = g),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  GradientTint(
                    colors: SuonaColors.sun,
                    child: Icon(icon(g), color: Colors.white, size: small ? 22 : 28),
                  ),
                  const SizedBox(width: 8),
                  Text(g.label, style: display(small ? 16 : 19)),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _tempoCard(Profile p) {
    final small = context.compact;
    final tempo = _tempo(p);
    final word = tempo < 72
        ? tr('gemütlich', 'relaxed')
        : tempo < 96
        ? tr('mittel', 'medium')
        : tempo < 118
        ? tr('flott', 'brisk')
        : tr('schnell', 'fast');
    return SuonaCard(
      padding: EdgeInsets.fromLTRB(small ? 14 : 20, small ? 10 : 14, small ? 14 : 20, small ? 6 : 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GradientIcon(Icons.speed_rounded, colors: SuonaColors.sky, size: small ? 32 : 40),
              const SizedBox(width: 10),
              Text(tr('Tempo', 'Tempo'), style: display(small ? 17 : 20)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '$tempo · $word',
                  style: body(small ? 14 : 16, color: SuonaColors.muted, weight: FontWeight.w600),
                ),
              ),
              if (p.rhythm.tempo != null)
                TextButton(
                  onPressed: () => _set(p, () => p.rhythm.tempo = null),
                  child: Text(
                    tr('Normal', 'Default'),
                    style: body(15, weight: FontWeight.w600, color: SuonaColors.accent),
                  ),
                ),
            ],
          ),
          Slider(
            value: tempo.toDouble(),
            min: _minTempo.toDouble(),
            max: _maxTempo.toDouble(),
            onChanged: (v) => setState(() => p.rhythm.tempo = v.round()),
            onChangeEnd: (_) => SuonaScope.read(context).saveProfile(p),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: small,
            title: Text(
              tr('Hilfe-Klick auf jeder Note', 'Helper click on every note'),
              style: body(small ? 15 : 17, weight: FontWeight.w600),
            ),
            subtitle: Text(
              tr('Ein leises Holzklötzchen spielt die Noten mit.', 'A soft woodblock plays the notes along.'),
              style: body(small ? 12.5 : 14, color: SuonaColors.muted),
            ),
            value: p.rhythm.help,
            onChanged: (v) => _set(p, () => p.rhythm.help = v),
          ),
        ],
      ),
    );
  }

  Widget _syncCard(SuonaState state) {
    final small = context.compact;
    final s = state.settings;
    final ms = (RhythmOffset.of(s) * 1000).round();
    return SuonaCard(
      padding: EdgeInsets.symmetric(horizontal: small ? 14 : 20, vertical: small ? 10 : 14),
      child: Row(
        children: [
          GradientIcon(Icons.headphones_rounded, colors: SuonaColors.sky, size: small ? 32 : 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr('Einstimmen', 'Tune in'), style: display(small ? 17 : 20)),
                Text(
                  RhythmOffset.measured(s)
                      ? tr('Eingestimmt auf $ms ms', 'Tuned in at $ms ms')
                      : tr(
                          'Noch nicht eingestimmt. Einmal pro Gerät, dann passt Tippen und Musik genau.',
                          'Not tuned in yet. Once per device, then taps and music line up exactly.',
                        ),
                  style: body(small ? 13 : 15, color: SuonaColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          GradientButton(
            label: RhythmOffset.measured(s) ? tr('Nochmal', 'Again') : tr('Einstimmen', 'Tune in'),
            icon: Icons.tune_rounded,
            colors: SuonaColors.sky,
            height: small ? 40 : 48,
            fontSize: small ? 15 : 17,
            onPressed: () =>
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const RhythmCalibrationScreen())),
          ),
        ],
      ),
    );
  }

  Widget _soundOff() {
    return SuonaCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      borderColor: SuonaColors.gold,
      child: Row(
        children: [
          Icon(Icons.volume_off_rounded, color: SuonaColors.gold),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              tr(
                'Der Ton ist ausgeschaltet. Rhythmus macht mit Musik viel mehr Spass. Die Lehrperson kann ihn im Lehrerbereich einschalten.',
                'Sound is off. Rhythm is much more fun with music. Your teacher can switch it on in the teacher area.',
              ),
              style: body(15, weight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _Stars extends StatelessWidget {
  const _Stars(this.n);
  final int n;

  @override
  Widget build(BuildContext context) {
    final size = context.compact ? 14.0 : 18.0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          i < n
              ? GradientTint(
                  colors: SuonaColors.sun,
                  child: Icon(Icons.star_rounded, size: size, color: Colors.white),
                )
              : Icon(Icons.star_rounded, size: size, color: SuonaColors.muted.withValues(alpha: .3)),
      ],
    );
  }
}

/// Drei Achtel mit Balken und „3“ (Beispiel für die Stufe „Triolen“).
class _TripletSample extends CustomPainter {
  _TripletSample(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height, w = size.width;
    final space = h / 1.35 / 4;
    final head = TextPainter(
      text: TextSpan(
        text: '\u{E0A4}',
        style: TextStyle(fontFamily: 'Bravura', fontSize: space * 4, color: color, height: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final base = head.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    final y = h * .8;
    final stemW = space * .13;
    final top = y - space * 2.6;
    final step = (w - head.width) / 2;
    final stems = <double>[];
    for (var k = 0; k < 3; k++) {
      final x = k * step;
      head.paint(canvas, Offset(x, y - base));
      final sx = x + head.width - stemW / 2;
      stems.add(sx);
      canvas.drawLine(
        Offset(sx, y - space * .2),
        Offset(sx, top),
        Paint()
          ..color = color
          ..strokeWidth = stemW,
      );
    }
    canvas.drawRect(
      Rect.fromLTRB(stems.first - stemW / 2, top, stems.last + stemW / 2, top + space * .5),
      Paint()..color = color,
    );
    final three = TextPainter(
      text: TextSpan(
        text: '3',
        style: display(space * 1.55, color: color).copyWith(fontStyle: FontStyle.italic),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    three.paint(canvas, Offset((stems.first + stems.last) / 2 - three.width / 2, top - three.height * .95));
  }

  @override
  bool shouldRepaint(_TripletSample old) => old.color != color;
}
