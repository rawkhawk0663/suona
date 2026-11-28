import 'chords.dart';
import 'curriculum.dart';
import 'pitch.dart';

/// Ein Lied der Lehrperson, geschrieben in Scrivi (Notenschreibprogramm der Familie) und von dort
/// übernommen: Titel, Akkord pro Takt und die Töne der Melodie (klingend, mit Schreibweise).
///
/// Liegt nur auf diesem Gerät (`Lieder/<id>.json`, Format `suona-lied` v1).
class TeacherSong {
  const TeacherSong({required this.id, required this.title, required this.chords, required this.notes});

  final String id;
  final String title;

  /// Akkordname pro Takt, wie in Scrivi geschrieben (null = kein Akkord in diesem Takt).
  final List<String?> chords;

  /// Melodie: die Töne nacheinander (ohne Pausen).
  final List<Pitch> notes;

  /// Akkorde pro Takt als Griffe: ein Takt ohne Akkord behält den vorigen, gleiche Takte
  /// hintereinander werden einer (beim Begleiten geht es ums Wechseln). Null, wenn ein Akkord
  /// fehlt, den Suona nicht kennt.
  List<Chord>? get chordBars {
    final out = <Chord>[];
    for (final name in chords) {
      if (name == null) continue;
      final c = chordFromName(name);
      if (c == null) return null;
      if (out.isEmpty || out.last != c) out.add(c);
    }
    return out;
  }

  /// Passt das Lied zu den Akkorden, die das Kind gerade kann?
  bool fits(Iterable<Chord> pool) {
    final bars = chordBars;
    if (bars == null || bars.length < 2) return false;
    final set = pool.toSet();
    return bars.every(set.contains);
  }

  /// Griff zu einem Akkordnamen aus Scrivi: deutsch (H, H7) oder international (B, B7), „min“ und
  /// „-“ für Moll, ein Bass nach „/“ fällt weg.
  static Chord? chordFromName(String name) {
    var n = name.trim().split('/').first.replaceAll(' ', '');
    if (n.isEmpty) return null;
    if (n.startsWith('H')) n = 'B${n.substring(1)}';
    n = n.replaceAll('min', 'm').replaceAll('Δ', 'maj7').replaceAll('M7', 'maj7');
    if (n.length > 1 && n[1] == '-') n = '${n[0]}m${n.substring(2)}';
    return ChordLibrary.byId(n);
  }

  /// Lehrplan aus der Melodie: die Töne in der Reihenfolge, in der sie zum ersten Mal vorkommen,
  /// je höchstens drei neue pro Schritt.
  Curriculum toCurriculum(String newId) {
    final seen = <Pitch>{};
    final steps = <CurriculumStep>[];
    var fresh = <Pitch>[];
    for (final p in notes) {
      if (!seen.add(p)) continue;
      fresh.add(p);
      if (fresh.length == 3) {
        steps.add(CurriculumStep(title: '${steps.length + 1}', notes: fresh));
        fresh = [];
      }
    }
    if (fresh.isNotEmpty) steps.add(CurriculumStep(title: '${steps.length + 1}', notes: fresh));
    return Curriculum(id: newId, name: title, steps: steps);
  }

  Map<String, dynamic> toJson() => {
    'format': 'suona-lied',
    'version': 1,
    'id': id,
    'title': title,
    'chords': chords,
    'notes': [for (final n in notes) n.key],
  };

  static TeacherSong? fromJson(Map<String, dynamic> j) {
    final id = j['id'];
    if (id is! String) return null;
    return TeacherSong(
      id: id,
      title: j['title'] as String? ?? '',
      chords: [for (final c in (j['chords'] as List<dynamic>? ?? const [])) c is String ? c : null],
      notes: [for (final k in (j['notes'] as List<dynamic>? ?? const [])) ?Pitch.tryParse('$k')],
    );
  }

  /// Ein Paket aus dem Eingang von Scrivi (Format `scrivi-suona` v1); null, wenn es keines ist.
  static TeacherSong? fromScrivi(Map<String, dynamic> j) {
    if (j['format'] != 'scrivi-suona') return null;
    return fromJson(j);
  }
}
