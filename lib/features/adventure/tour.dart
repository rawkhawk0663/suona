import 'package:flutter/material.dart';

import '../../app/l10n.dart';
import '../../app/theme.dart';
import '../../core/game/adventure.dart';
import '../../core/game/question.dart';
import '../../core/music/note_names.dart';
import '../../core/profiles/profile.dart';
import '../../core/suona_state.dart';
import '../../widgets/staff.dart';
import 'adventure_launch.dart';

/// Was eine Level-Kachel anzeigt.
class LevelInfo {
  const LevelInfo({required this.what, required this.count, this.time, this.concert = false});
  final String what;
  final String count;
  final String? time;
  final bool concert;
}

/// Ein Abenteuer mit Karte, acht Stationen und sechs Leveln pro Station.
/// Weltkarte ([AdventureMapScreen]) und Station ([StationScreen]) gelten
/// für das Noten-Abenteuer und die Akkord-Tour gleichermassen.
abstract class TourSpec {
  const TourSpec();

  int get stationCount => Adventure.stationCount;
  int get levelsPerStation => Adventure.levelsPerStation;
  int get concertLevel => Adventure.concertLevel;

  String get title;
  String subtitle(SuonaState s, Profile p);
  String stationName(int station);
  IconData stationIcon(int station);
  String levelName(int level);

  /// Akkord-Tour (Etappen) statt Noten-Abenteuer (Stationen): nur für die Texte.
  bool chordTour() => false;

  /// So viele Sterne braucht eine Station, damit die nächste aufgeht (nach Stufe).
  int starsNeeded(Profile p) => p.difficulty.starsToAdvance;

  /// Sterne in einer Station.
  int starsIn(SuonaState s, Profile p, int station) => progress(s, p)[station].fold(0, (a, b) => a + b);

  /// Wie viele Sterne in der Station vor [station] noch fehlen (0 = genug).
  int missingStars(SuonaState s, Profile p, int station) =>
      station == 0 ? 0 : (starsNeeded(p) - starsIn(s, p, station - 1)).clamp(0, 99);

  /// Kindgerechter Satz, warum [station] noch zu ist (null = offen).
  String? lockText(SuonaState s, Profile p, int station) {
    final lock = lockOf(s, p, station);
    if (lock == null) return null;
    final prev = stationName(station - 1);
    if (lock == StationLock.previous) {
      return tr('Schaff zuerst den Auftritt in „$prev“.', 'First play the concert at “$prev”.');
    }
    final missing = missingStars(s, p, station);
    final have = starsIn(s, p, station - 1);
    final need = starsNeeded(p);
    return missing == 1
        ? tr(
            'Noch 1 Stern in „$prev“, dann geht es weiter! ($have von $need)',
            'Just 1 more star at “$prev” and you can go on! ($have of $need)',
          )
        : tr(
            'Sammle noch $missing Sterne in „$prev“, dann geht es weiter. ($have von $need) Spiel Level nochmals für mehr Sterne.',
            'Collect $missing more stars at “$prev” to go on. ($have of $need) Replay levels for more stars.',
          );
  }

  List<List<int>> progress(SuonaState s, Profile p);
  StationLock? lockOf(SuonaState s, Profile p, int station);
  bool levelOpen(SuonaState s, Profile p, int station, int level);
  LevelInfo levelInfo(SuonaState s, Profile p, int station, int level);

  /// Linke Seite der Station: was hier neu ist.
  Widget stationInfo(BuildContext context, SuonaState s, Profile p, int station);

  Future<void> startLevel(
    BuildContext context,
    SuonaState s,
    Profile p,
    int station,
    int level, {
    bool replace = false,
  });
}

/// Das Noten-Abenteuer: vom Kinderzimmer ins Stadion.
class NoteTour extends TourSpec {
  const NoteTour();

  @override
  String get title => tr('Abenteuer', 'Adventure');

  @override
  String subtitle(SuonaState s, Profile p) => tr(
    'Vom Kinderzimmer ins Stadion · ${s.curriculumOf(p).name}',
    'From the bedroom to the stadium · ${s.curriculumOf(p).name}',
  );

  @override
  String stationName(int station) => Adventure.stationName(station);

  @override
  IconData stationIcon(int station) => noteStationIcon(station);

  @override
  String levelName(int level) => Adventure.levelName(level);

  @override
  List<List<int>> progress(SuonaState s, Profile p) => Adventure.progressOf(p, s.curriculumOf(p).id);

  @override
  StationLock? lockOf(SuonaState s, Profile p, int station) => Adventure.lockOf(p, s.curriculumOf(p), station);

  @override
  bool levelOpen(SuonaState s, Profile p, int station, int level) =>
      Adventure.levelOpen(p, s.curriculumOf(p), station, level);

  @override
  LevelInfo levelInfo(SuonaState s, Profile p, int station, int level) {
    final plan = Adventure.plan(s.curriculumOf(p), s.settings.accidentals, station, level, p.difficulty);
    final what = plan.types.length > 1
        ? tr('Alles gemischt', 'Everything mixed')
        : switch (plan.types.first) {
            QuestionType.nameFromStaff => tr('Noten lesen', 'Read notes'),
            QuestionType.fretFromStaff => tr('Wo liegt die Note?', 'Where is the note?'),
            QuestionType.nameFromFret => tr('Welcher Ton ist das?', 'Which note is this?'),
            QuestionType.staffFromFret => tr('Note setzen', 'Write the note'),
          };
    return LevelInfo(
      what: what,
      count: tr('${plan.length} Töne', '${plan.length} notes'),
      time: plan.timeLimit == null
          ? null
          : tr('${plan.timeLimit!.inSeconds} s pro Ton', '${plan.timeLimit!.inSeconds} s per note'),
      concert: plan.isConcert,
    );
  }

  @override
  Widget stationInfo(BuildContext context, SuonaState s, Profile p, int station) {
    final plan0 = Adventure.plan(s.curriculumOf(p), s.settings.accidentals, station, 0, p.difficulty);
    final fresh = plan0.focus.toList()..sort();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(tr('Neue Töne hier', 'New notes here'), style: display(MediaQuery.sizeOf(context).height < 520 ? 16 : 20)),
        const SizedBox(height: 6),
        Container(
          height: MediaQuery.sizeOf(context).height < 520 ? 76 : 120,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(color: SuonaColors.paper, borderRadius: BorderRadius.circular(16)),
          child: StaffView(notes: [for (final n in fresh.take(8)) StaffNote(n)]),
        ),
        const SizedBox(height: 4),
        Text(
          fresh.map((n) => pitchNameWithOctave(n, s.naming)).join(' · '),
          style: TextStyle(color: SuonaColors.muted, fontSize: 15),
        ),
      ],
    );
  }

  @override
  Future<void> startLevel(
    BuildContext context,
    SuonaState s,
    Profile p,
    int station,
    int level, {
    bool replace = false,
  }) => startNoteLevel(context, s, p, station, level, replace: replace);
}

/// Wo es im Abenteuer weitergeht: das erste offene Level ohne Stern.
/// `waiting` = die nächste Station wartet auf die Lehrperson, `done` = alles geschafft.
({int station, int level, bool waiting, bool done}) nextStop(TourSpec tour, SuonaState s, Profile p) {
  final stars = tour.progress(s, p);
  for (var st = 0; st < tour.stationCount; st++) {
    for (var l = 0; l < tour.levelsPerStation; l++) {
      if (stars[st][l] > 0) continue;
      final open = tour.levelOpen(s, p, st, l);
      return (station: st, level: l, waiting: !open, done: false);
    }
  }
  return (station: tour.stationCount - 1, level: tour.concertLevel, waiting: false, done: true);
}

/// Was nach einem Level im Abenteuer über die nächste Station zu sagen ist.
/// [openBefore] = offene Stationen vor dem Eintragen des Ergebnisses.
String? unlockNote(TourSpec tour, SuonaState s, Profile p, int station, int openBefore, int openAfter) {
  final word = tour.chordTour() ? tr('Etappe', 'stop') : tr('Station', 'station');
  if (openAfter > openBefore) {
    final name = tour.stationName(openAfter - 1);
    return tr('Neue $word frei: „$name“!', 'New $word unlocked: “$name”!');
  }
  // Nur melden, wenn die nächste Station bloss noch auf Sterne wartet.
  final next = station + 1;
  if (next >= tour.stationCount || tour.lockOf(s, p, next) != StationLock.stars) return null;
  return tour.lockText(s, p, next);
}

/// Station, auf deren Bühne die Figur steht (Startseite, Ergebnis): die, in
/// der das Kind gerade spielt. Wartet die nächste noch, ist es die vorige.
int homeStage(SuonaState state, Profile profile) {
  const tour = NoteTour();
  final next = nextStop(tour, state, profile);
  if (next.done) return tour.stationCount - 1;
  return next.waiting ? (next.station - 1).clamp(0, tour.stationCount - 1) : next.station;
}
