import 'rhythm.dart';

/// Was sich ein Profil beim Rhythmus merkt: die letzte Wahl und die besten
/// Sterne pro Stufe (JSON-Feld `rhythm` im Spielstand).
class RhythmProgress {
  RhythmProgress({
    this.mode = RhythmMode.read,
    this.level = 0,
    this.groove = Groove.rock,
    this.tempo,
    this.help = false,
    List<int>? stars,
  }) : stars = _fill(stars);

  RhythmMode mode;
  int level;
  Groove groove;

  /// Null = Tempo nach Stufe.
  int? tempo;
  bool help;

  /// Beste Sterne pro Rhythmus-Stufe (Rhythmus lesen und Nachklatschen zusammen).
  final List<int> stars;

  static List<int> _fill(List<int>? s) {
    final l = [...?s];
    while (l.length < RhythmLevel.all.length) {
      l.add(0);
    }
    return l;
  }

  /// Bestes Ergebnis eintragen. True beim ersten Stern auf dieser Stufe.
  bool record(int level, int stars) {
    final first = this.stars[level] == 0 && stars > 0;
    if (stars > this.stars[level]) this.stars[level] = stars;
    return first;
  }

  Map<String, dynamic> toJson() => {
    'mode': mode.name,
    'level': level,
    'groove': groove.name,
    'tempo': tempo,
    'help': help,
    'stars': stars,
  };

  static RhythmProgress fromJson(Object? j) {
    if (j is! Map) return RhythmProgress();
    return RhythmProgress(
      mode: RhythmMode.values.asNameMap()[j['mode']] ?? RhythmMode.read,
      level: ((j['level'] as num?)?.toInt() ?? 0).clamp(0, RhythmLevel.all.length - 1),
      groove: Groove.fromName(j['groove'] as String?),
      tempo: (j['tempo'] as num?)?.toInt(),
      help: j['help'] as bool? ?? false,
      stars: [for (final x in (j['stars'] as List?) ?? const []) ((x as num?)?.toInt() ?? 0).clamp(0, 3)],
    );
  }
}
