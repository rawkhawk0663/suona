import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:suona/core/game/chord_adventure.dart';
import 'package:suona/core/music/chords.dart';
import 'package:suona/core/music/pitch.dart';
import 'package:suona/core/music/teacher_song.dart';
import 'package:suona/core/suona_state.dart';

void main() {
  Map<String, dynamic> package() => {
    'format': 'scrivi-suona',
    'version': 1,
    'id': 'abc',
    'title': 'Mein Lied',
    'chords': ['C', null, 'G', 'G', 'Am', 'H7/D#'],
    'notes': ['E4', 'F4', 'G4', 'E4', 'C4', 'D4', 'B3'],
  };

  test('Lied aus Scrivi: Akkorde pro Takt, deutsche Namen, Lehrplan aus der Melodie', () {
    final s = TeacherSong.fromScrivi(package())!;
    expect(s.chordBars!.map((c) => c.id), ['C', 'G', 'Am', 'B7']);
    expect(s.fits(ChordLibrary.all), isTrue);
    expect(s.fits([ChordLibrary.byId('C')!, ChordLibrary.byId('G')!]), isFalse);
    final c = s.toCurriculum('x');
    expect(c.name, 'Mein Lied');
    expect(c.steps.map((st) => st.notes.map((p) => p.key).toList()), [
      ['E4', 'F4', 'G4'],
      ['C4', 'D4', 'B3'],
    ]);
    expect(TeacherSong.fromScrivi({'format': 'anderes'}), isNull);
    expect(TeacherSong.chordFromName('Xyz'), isNull);
    expect(TeacherSong.fromJson(s.toJson())!.notes, s.notes);
    expect(s.notes.first, Pitch.parse('E4'));
  });

  test('Begleiten: Akkordfolge der Lehrperson, nie zweimal derselbe hintereinander', () {
    final chords = [ChordLibrary.byId('C')!, ChordLibrary.byId('G')!, ChordLibrary.byId('C')!];
    final song = Song.fromBars('X', chords, 8);
    expect(song.bars.length, 8);
    for (var i = 1; i < song.bars.length; i++) {
      expect(song.bars[i], isNot(song.bars[i - 1]));
    }
  });

  test('Übernehmen aus dem Eingang: nur Pakete aus Scrivi, danach ist der Eingang leer', () async {
    final dir = await Directory.systemTemp.createTemp('suona-test');
    final inbox = Directory('${dir.path}/Suona-Eingang')..createSync();
    File('${inbox.path}/abc.json').writeAsStringSync(jsonEncode(package()));
    File('${inbox.path}/fremd.json').writeAsStringSync('{"format":"etwas"}');
    final state = SuonaState('${dir.path}/daten');
    await state.load();
    expect(await state.importScriviSongs(inbox), ['Mein Lied']);
    expect(state.songs.single.title, 'Mein Lied');
    expect(File('${inbox.path}/abc.json').existsSync(), isFalse);
    expect(File('${inbox.path}/fremd.json').existsSync(), isTrue);
    final again = SuonaState('${dir.path}/daten');
    await again.load();
    expect(again.songs.single.id, 'abc');
    expect(again.songFor([ChordLibrary.byId('C')!], Random(1)), isNull);
    dir.deleteSync(recursive: true);
  });
}
