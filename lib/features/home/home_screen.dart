import 'package:flutter/material.dart';

import '../../app/l10n.dart';
import '../../app/theme.dart';
import '../../core/profiles/profile.dart';
import '../../core/suona_state.dart';
import '../../widgets/stage.dart';
import '../../widgets/tile_previews.dart';
import '../../widgets/visuals.dart';
import '../../core/game/adventure.dart';
import '../../core/game/badges.dart';
import '../adventure/adventure_map_screen.dart';
import '../arcade/arcade_setup_screen.dart';
import '../chords/chords_screen.dart';
import '../shop/shop_screen.dart';
import 'badges_dialog.dart';
import '../quiz/quiz_screen.dart';
import '../rhythm/rhythm_screen.dart';
import '../adventure/tour.dart';

/// Das Zuhause eines Profils: links die Figur auf der Bühne ihrer Station mit
/// „Weiter im Abenteuer“, rechts die Übungen (Kacheln mit Vorschau), Arcade
/// und Shop, darunter „Heute“.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.profileId});
  final String profileId;

  @override
  Widget build(BuildContext context) {
    final state = SuonaScope.of(context);
    final profile = state.profiles.where((p) => p.id == profileId).firstOrNull;
    if (profile == null) {
      // Profil wurde im Lehrerbereich gelöscht.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
      });
      return const Scaffold();
    }
    final curriculum = state.curriculumOf(profile);
    final step = profile.step.clamp(0, curriculum.steps.length - 1);

    void open(Widget page) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
    // Handy quer: wenig Höhe, Kacheln mit Symbol links und ohne Vorschau.
    final small = context.compact;

    final notes = _Entry(
      title: tr('Noten lesen', 'Read notes'),
      subtitle: tr('Wie heisst die Note?', 'Name that note'),
      icon: Icons.music_note_rounded,
      colors: SuonaColors.brand,
      preview: TilePreview.notes,
      onTap: () => open(QuizScreen(profileId: profile.id, config: QuizConfig.practice())),
    );
    final fretboard = _Entry(
      title: tr('Griffbrett', 'Fretboard'),
      subtitle: tr('Wo liegt die Note?', 'Where is the note?'),
      icon: Icons.grid_on_rounded,
      colors: SuonaColors.sky,
      preview: TilePreview.fretboard,
      onTap: () => open(QuizScreen(profileId: profile.id, config: QuizConfig.fretboardPractice())),
    );
    final chords = _Entry(
      title: tr('Akkorde', 'Chords'),
      subtitle: tr('Griffe und Akkord-Tour', 'Shapes and chord tour'),
      icon: Icons.library_music_rounded,
      colors: SuonaColors.mint,
      preview: TilePreview.chords,
      onTap: () => open(ChordsScreen(profileId: profile.id)),
    );
    final rhythm = _Entry(
      title: tr('Rhythmus', 'Rhythm'),
      subtitle: tr('Mit der Band im Takt', 'In time with the band'),
      icon: Icons.graphic_eq_rounded,
      colors: SuonaColors.brand,
      preview: TilePreview.rhythm,
      onTap: () => open(RhythmScreen(profileId: profile.id)),
    );
    final arcade = _Entry(
      title: 'Arcade',
      subtitle: profile.arcadeBest > 0
          ? tr('Rekord ${profile.arcadeBest}', 'Best ${profile.arcadeBest}')
          : tr('Endlos, bis 3 Fehler', 'Endless, until 3 mistakes'),
      icon: Icons.bolt_rounded,
      colors: SuonaColors.sun,
      onTap: () => open(ArcadeSetupScreen(profileId: profile.id)),
    );
    final shop = _Entry(
      title: 'Shop',
      subtitle: tr('Outfits, Gitarren, Amps', 'Outfits, guitars, amps'),
      icon: Icons.storefront_rounded,
      colors: SuonaColors.sun,
      onTap: () => open(ShopScreen(profileId: profile.id, startTab: 1)),
    );
    final practice = [notes, fretboard, chords, rhythm];

    final stage = _StageCard(profile: profile);

    // Übungen als 2 × 2 Kacheln mit Vorschau, Arcade und Shop als Zeilen.
    Widget previewGrid({double? tileHeight}) => LayoutBuilder(
      builder: (context, c) {
        const gap = 16.0;
        final w = (c.maxWidth - gap) / 2;
        final h = tileHeight ?? (c.maxHeight - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [for (final e in practice) SizedBox(width: w, height: h, child: _PreviewTile(e))],
        );
      },
    );
    final rows = Row(
      children: [
        Expanded(child: _RowTile(arcade)),
        const SizedBox(width: 16),
        Expanded(child: _RowTile(shop)),
      ],
    );

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: context.screenPadding,
          child: Column(
            children: [
              _TopBar(
                profile: profile,
                subtitle:
                    '${curriculum.name}, ${tr('Schritt', 'step')} ${step + 1} ${tr('von', 'of')} ${curriculum.steps.length}: ${curriculum.steps[step].title}',
              ),
              SizedBox(height: small ? 10 : 18),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, c) {
                    if (small && c.maxWidth >= 600) {
                      // Handy quer: Bühne links, rechts alles zum Scrollen.
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(width: (c.maxWidth * 0.36).clamp(240.0, 340.0), child: stage),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SingleChildScrollView(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  LayoutBuilder(
                                    builder: (context, cc) {
                                      final cols = cc.maxWidth >= 520 ? 3 : 2;
                                      final w = (cc.maxWidth - 10 * (cols - 1)) / cols;
                                      return Wrap(
                                        spacing: 10,
                                        runSpacing: 10,
                                        children: [
                                          for (final e in [...practice, arcade, shop])
                                            SizedBox(
                                              width: w,
                                              height: 70,
                                              child: MenuTile(
                                                compact: true,
                                                title: e.title,
                                                subtitle: e.subtitle,
                                                icon: e.icon,
                                                colors: e.colors,
                                                onTap: e.onTap,
                                              ),
                                            ),
                                        ],
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 10),
                                  _TodayStrip(profile: profile),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    }
                    if (c.maxWidth >= 900 && c.maxHeight >= 560) {
                      return Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1480),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SizedBox(width: (c.maxWidth * 0.42).clamp(380.0, 620.0), child: stage),
                              const SizedBox(width: 24),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(child: previewGrid()),
                                    const SizedBox(height: 16),
                                    rows,
                                    const SizedBox(height: 16),
                                    _TodayStrip(profile: profile),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    // Schmal oder niedrig: alles untereinander zum Scrollen.
                    final narrow = c.maxWidth < 600;
                    return SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(height: narrow ? 440 : 520, child: stage),
                          const SizedBox(height: 16),
                          previewGrid(tileHeight: narrow ? 190 : 230),
                          const SizedBox(height: 16),
                          if (narrow) ...[_RowTile(arcade), const SizedBox(height: 12), _RowTile(shop)] else rows,
                          const SizedBox(height: 16),
                          _TodayStrip(profile: profile),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Eine Spielart auf der Startseite.
class _Entry {
  const _Entry({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.colors,
    required this.onTap,
    this.preview,
  });
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> colors;
  final VoidCallback onTap;
  final TilePreview? preview;
}

/// Kachel mit gemalter Vorschau oben, darunter Symbol, Titel und Satz.
class _PreviewTile extends StatelessWidget {
  const _PreviewTile(this.entry);
  final _Entry entry;

  @override
  Widget build(BuildContext context) {
    return SuonaCard(
      onTap: entry.onTap,
      radius: 20,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: TilePreviewView(entry.preview!)),
          const SizedBox(height: 12),
          Row(
            children: [
              GradientIcon(entry.icon, colors: entry.colors, size: 40),
              const SizedBox(width: 12),
              Expanded(child: _TileText(entry)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Schmale Zeile mit Symbol (Arcade, Shop).
class _RowTile extends StatelessWidget {
  const _RowTile(this.entry);
  final _Entry entry;

  @override
  Widget build(BuildContext context) {
    return SuonaCard(
      onTap: entry.onTap,
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          GradientIcon(entry.icon, colors: entry.colors, size: 40),
          const SizedBox(width: 14),
          Expanded(child: _TileText(entry, small: true)),
          Icon(Icons.chevron_right_rounded, color: SuonaColors.muted),
        ],
      ),
    );
  }
}

class _TileText extends StatelessWidget {
  const _TileText(this.entry, {this.small = false});
  final _Entry entry;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(entry.title, maxLines: 1, style: display(small ? 18 : 20)),
        ),
        Text(
          entry.subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: body(small ? 14 : 15, color: SuonaColors.muted),
        ),
      ],
    );
  }
}

/// Die Bühne der Station mit der Figur, darunter „Weiter im Abenteuer“.
class _StageCard extends StatelessWidget {
  const _StageCard({required this.profile});
  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final state = SuonaScope.of(context);
    final station = homeStage(state, profile);
    final earned = badgesOf(profile).where((b) => b.earned).length;
    final small = context.compact;
    void open(Widget page) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

    Widget chip(IconData icon, String? label, VoidCallback onTap, String tooltip) => Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black.withValues(alpha: 0.45),
        shape: StadiumBorder(side: BorderSide(color: Colors.white.withValues(alpha: 0.12))),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: small ? 10 : 14, vertical: small ? 6 : 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: Colors.white, size: small ? 18 : 20),
                if (label != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: body(small ? 13 : 15, color: Colors.white, weight: FontWeight.w600),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    return SuonaCard(
      radius: 24,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: StageView(
              station: station,
              look: profile.look,
              // Figur antippen: Aussehen ändern.
              onFigureTap: () => open(ShopScreen(profileId: profile.id)),
              overlay: Positioned(
                left: small ? 10 : 16,
                top: small ? 10 : 16,
                child: Row(
                  children: [
                    chip(
                      Icons.palette_rounded,
                      small ? null : tr('Aussehen', 'Looks'),
                      () => open(ShopScreen(profileId: profile.id)),
                      tr('Aussehen', 'Looks'),
                    ),
                    const SizedBox(width: 8),
                    chip(
                      Icons.military_tech_rounded,
                      small ? '$earned' : tr('Abzeichen $earned', 'Badges $earned'),
                      () => showBadges(context, profile),
                      tr('Abzeichen', 'Badges'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          _AdventureBand(profile: profile),
        ],
      ),
    );
  }
}

/// Streifen im Bühnen-Verlauf unter der Bühne: hier geht es im Abenteuer weiter.
class _AdventureBand extends StatelessWidget {
  const _AdventureBand({required this.profile});
  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final state = SuonaScope.of(context);
    final small = context.compact || context.narrow;
    const tour = NoteTour();
    final next = nextStop(tour, state, profile);
    final info = next.done ? null : tour.levelInfo(state, profile, next.station, next.level);
    // Die nächste Station wartet nur noch auf Sterne in der vorigen.
    final starsWait = next.waiting && tour.lockOf(state, profile, next.station) == StationLock.stars;
    final missing = starsWait ? tour.missingStars(state, profile, next.station) : 0;
    final have = starsWait ? tour.starsIn(state, profile, next.station - 1) : 0;
    final need = tour.starsNeeded(profile);
    final prevName = next.station > 0 ? tour.stationName(next.station - 1) : '';
    final playing = !next.done && !next.waiting;

    final label = next.done
        ? tr('Weiter im Abenteuer', 'Continue the adventure')
        : starsWait
        ? tr('Weiter im Abenteuer: $prevName', 'Continue the adventure: $prevName')
        : tr(
            'Weiter im Abenteuer: ${tour.stationName(next.station)}',
            'Continue the adventure: ${tour.stationName(next.station)}',
          );
    final title = next.done
        ? tr('Alles geschafft!', 'All done!')
        : starsWait
        ? (missing == 1
              ? tr(
                  'Noch 1 Stern bis „${tour.stationName(next.station)}“',
                  '1 more star to “${tour.stationName(next.station)}”',
                )
              : tr(
                  'Noch $missing Sterne bis „${tour.stationName(next.station)}“',
                  '$missing more stars to “${tour.stationName(next.station)}”',
                ))
        : next.waiting
        ? tour.stationName(next.station)
        : tour.levelName(next.level);
    final line = next.done
        ? tr(
            'Du hast im Stadion gespielt. Spiel Level nochmals für mehr Sterne.',
            'You played the stadium. Replay levels for more stars.',
          )
        : starsWait
        ? tr(
            'Spiel Level im „$prevName“ nochmals, das beste Ergebnis zählt. ($have von $need)',
            'Replay levels at “$prevName”, your best result counts. ($have of $need)',
          )
        : next.waiting
        ? (tour.lockText(state, profile, next.station) ?? '')
        : [
            tr(
              'Level ${next.level + 1} von ${tour.levelsPerStation}',
              'Level ${next.level + 1} of ${tour.levelsPerStation}',
            ),
            if (info?.time != null) info!.time!,
          ].join(', ');

    void openMap() =>
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => AdventureMapScreen(profileId: profile.id)));
    final stars = tour.progress(state, profile)[next.station.clamp(0, tour.stationCount - 1)];
    final white = Colors.white.withValues(alpha: 0.9);

    // Sechs Level als Plektren: gefüllt = geschafft, Rand = jetzt dran.
    final plectrums = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var l = 0; l < tour.levelsPerStation; l++) ...[
          if (l > 0) const SizedBox(width: 5),
          stars[l] > 0
              ? Plectrum(size: small ? 14 : 18, color: Colors.white)
              : Plectrum(
                  size: small ? 14 : 18,
                  color: l == next.level ? Colors.white : Colors.white.withValues(alpha: 0.4),
                  outline: true,
                ),
        ],
      ],
    );

    final button = Material(
      color: Colors.white,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: playing ? () => tour.startLevel(context, state, profile, next.station, next.level) : openMap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: small ? 16 : 22, vertical: small ? 10 : 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(playing ? Icons.play_arrow_rounded : Icons.map_rounded, color: const Color(0xFF2A0F66)),
              const SizedBox(width: 6),
              Text(
                playing ? tr('Weiter', 'Go') : tr('Zur Karte', 'Map'),
                style: display(small ? 15 : 17, color: const Color(0xFF2A0F66)),
              ),
            ],
          ),
        ),
      ),
    );

    final colors = [
      SuonaColors.brand[1],
      Color.lerp(SuonaColors.brand[1], SuonaColors.brand[0], 0.55)!,
      SuonaColors.brand[0],
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: colors, begin: Alignment.centerLeft, end: Alignment.centerRight),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: openMap,
          child: Padding(
            padding: small ? const EdgeInsets.fromLTRB(14, 10, 12, 10) : const EdgeInsets.fromLTRB(24, 18, 20, 18),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: body(small ? 12 : 14, color: white, weight: FontWeight.w600),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(title, maxLines: 1, style: display(small ? 20 : 30, color: Colors.white)),
                      ),
                      SizedBox(height: small ? 4 : 6),
                      if (playing)
                        Row(
                          children: [
                            plectrums,
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                line,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: body(small ? 12 : 14, color: white),
                              ),
                            ),
                          ],
                        )
                      else
                        Text(
                          line,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: body(small ? 12 : 14, color: white),
                        ),
                    ],
                  ),
                ),
                SizedBox(width: small ? 8 : 14),
                button,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// „Heute“: ob der Tag schon zählt, daneben die Übungstage der Woche.
class _TodayStrip extends StatelessWidget {
  const _TodayStrip({required this.profile});
  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final monday = today.subtract(Duration(days: today.weekday - 1));
    final streak = profile.streak;
    final days = streak.currentDays(now);
    // Geübt: die Tage der laufenden Serie bis zum letzten Übungstag.
    final last = streak.lastDay == null ? null : DateTime.tryParse(streak.lastDay!);
    bool practiced(DateTime d) {
      if (last == null || days == 0) return false;
      final ago = DateTime(last.year, last.month, last.day).difference(d).inDays;
      return ago >= 0 && ago < days;
    }

    final names = L10n.isEnglish
        ? ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su']
        : ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'];
    final practicedToday = streak.practicedOn(now);
    final small = context.compact;
    final info = Row(
      children: [
        practicedToday
            ? GradientIcon(Icons.check_rounded, colors: SuonaColors.mint, size: 40, circle: true)
            : GradientIcon(Icons.music_note_rounded, colors: SuonaColors.brand, size: 40, circle: true),
        const SizedBox(width: 14),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(tr('Heute', 'Today'), style: display(18)),
              Text(
                practicedToday
                    ? tr('Geübt, der Tag zählt', 'Practised, today counts')
                    : tr('Noch eine Runde, dann zählt der Tag', 'One more round and today counts'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: body(14, color: SuonaColors.muted),
              ),
            ],
          ),
        ),
      ],
    );
    final week = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 7; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          _DayDot(
            name: names[i],
            done: practiced(monday.add(Duration(days: i))),
            today: monday.add(Duration(days: i)) == today,
          ),
        ],
      ],
    );
    return SuonaCard(
      radius: 20,
      padding: small
          ? const EdgeInsets.symmetric(horizontal: 14, vertical: 10)
          : const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: LayoutBuilder(
        builder: (context, c) => c.maxWidth >= 560
            ? Row(
                children: [
                  Expanded(child: info),
                  const SizedBox(width: 16),
                  week,
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [info, const SizedBox(height: 12), week],
              ),
      ),
    );
  }
}

/// Ein Tag der Woche: Mint = geübt, Ring = heute.
class _DayDot extends StatelessWidget {
  const _DayDot({required this.name, required this.done, required this.today});
  final String name;
  final bool done;
  final bool today;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: done ? gradientOf(SuonaColors.mint) : null,
        color: done ? null : SuonaColors.cardHigh,
        border: done ? null : Border.all(color: today ? SuonaColors.accent : SuonaColors.line, width: today ? 2 : 1),
      ),
      child: Text(
        name,
        style: body(
          12,
          weight: FontWeight.w600,
          color: done ? Colors.white : (today ? SuonaColors.ink : SuonaColors.muted),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.profile, required this.subtitle});
  final Profile profile;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final days = profile.streak.currentDays(now);
    final small = context.compact;
    // Wenig Breite: Name und „Tage“ weglassen, nur Gesicht und Zahl.
    final tight = context.screenSize.width < 760;
    final pill = small ? 18.0 : 21.0;
    return Row(
      children: [
        SuonaLogo(size: small ? 36 : 46),
        SizedBox(width: small ? 10 : 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Suona', style: display(small ? 20 : 26)),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: body(small ? 12 : 14, color: SuonaColors.muted),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        // Profil: antippen führt zurück zur Auswahl.
        Tooltip(
          message: tr('Anderes Profil', 'Switch profile'),
          child: InfoPill(
            onTap: () => Navigator.of(context).pop(),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                FaceBadge(profile.look, size: small ? 30 : 36),
                if (!tight) ...[
                  const SizedBox(width: 10),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 160),
                    child: Text(
                      profile.nickname,
                      overflow: TextOverflow.ellipsis,
                      style: body(16, weight: FontWeight.w600),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Tooltip(
          message: tr('Tage in Folge geübt', 'Days in a row'),
          child: InfoPill(
            child: StreakCount(
              days,
              size: pill,
              active: profile.streak.practicedOn(now),
              shields: tight ? 0 : profile.streak.shields,
              label: tight ? null : tr(days == 1 ? '1 Tag' : '$days Tage', days == 1 ? '1 day' : '$days days'),
            ),
          ),
        ),
        const SizedBox(width: 8),
        InfoPill(child: CoinCount(profile.coins, size: pill)),
      ],
    );
  }
}
