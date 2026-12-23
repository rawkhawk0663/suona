# Suona – Hinweise für die Entwicklung

Suona ist ein Spiel, mit dem Kinder und Jugendliche (6 bis etwa 20 Jahre) das Notenlesen auf der Gitarre üben. Der Besitzer ist Gitarrenlehrer und programmiert nicht selbst. Erkläre Änderungen deshalb in einfacher Sprache und ohne Fachjargon. Schwester-App: Volti (`rawkhawk0663/volti`), von dort stammen Updater, Fehlerprotokoll, Build und Installer.

Der Bauplan (fünf Pakete) liegt als Artifact „Suona Bauplan“ beim Besitzer. Kurzfassung:
1. **Erste Töne** (fertig): Notensystem, „Wie heisst die Note?“, Profile, Münzen/Combo/Streak, einfacher Arcade, Lehrerbereich, Lehrpläne, Mikrofon-Test.
2. **Griffbrett** (fertig): vier Fragearten (`QuestionType`), Griffbrett-Übung auf der Startseite, Arcade mit Spielart, Lehrplan oder Saiten/Bünde, Vorzeichen, „Saite vorgeben“, Vorlagen.
3. **Abenteuer** (fertig): Weltkarte mit 8 Stationen, je 5 Level + Auftritt, Publikums-Balken, Shop mit Kleidung, Gitarren und Pedalen, freies Aussehen, Abzeichen. Siehe „Abenteuer und Shop“.
3+. **Akkord-Tour** (fertig, Wunsch des Besitzers): zweites Abenteuer mit Akkorden, von drei Saiten bis sechs. Siehe „Akkorde“.
4. **Echt spielen** (Teil 1 fertig): mit der Gitarre antworten (Schalter „Gitarre“ beim Üben). Offen: Stimmgerät, Akkorde per Mikrofon. Siehe „Echt spielen“.
5. **Rhythmus, Tabs & Band** (Rhythmus fertig, Kachel „Rhythmus“ auf der Startseite). Offen: Tabs, eigene Band. Siehe „Rhythmus“.

## Kinderschutz und Datenschutz (nie brechen)
- **Keine Daten verlassen das Gerät.** Kein Konto, kein Server, keine Analyse, keine Absturzberichte nach aussen, keine Werbung, keine Käufe, keine Links nach aussen, kein Chat.
- Ein Profil hat nur **Spitzname und Figur** (Luna oder Fuzz). Kein echter Name, kein Alter, keine Fotos. Statt des Alters wählt die Lehrperson eine **Stufe** (`Difficulty`), gespeichert wird nur die Stufe.
- **Internet nur für „Nach Updates suchen“** im gesperrten Lehrerbereich, nur auf Knopfdruck. Suona sucht **nie** von selbst (anders als Volti).
- **Mikrofon** nur im Mikrofon-Test und wenn beim Üben der Schalter „Gitarre“ an ist („Echt spielen“). Ton wird nur im Speicher ausgewertet, nie aufgenommen oder gespeichert. Sichtbar anzeigen, wann es an ist. Android fragt die Berechtigung erst beim Öffnen.
- **Lehrerbereich** hinter einer Rechenaufgabe (`teacher_gate.dart`). Löschen von Profilen nur dort. Profile stehen dort als Pillen (Gesicht + Spitzname, alphabetisch, ab 10 mit Suche), erst ein Antippen öffnet die Karte darunter (`_ProfilesTab`, Wunsch des Besitzers: über 30 Kinder).
- **Fair belohnen:** keine Zufalls-Kisten, kein Druck. Verpasste Tage kosten nur die Zählung, nie Münzen. Streak-Schutz (alle 7 Tage einer, höchstens 2) rettet Lücken automatisch.
- Datenschutz-Erklärung in zwei Fassungen (Kinder/Eltern): `features/teacher/privacy.dart`. Bei neuen Daten oder Berechtigungen dort nachtragen.

## Sprache
- Oberfläche Deutsch (Grundsprache, Schweizer Schreibweise: „ss“ statt „ß“) und Englisch (britisch). **Jeder sichtbare Text** als `tr('Deutsch', 'English')` (`lib/app/l10n.dart`, wie bei Volti). Kein `const` um Widgets mit `tr(...)`.
- Code-Kommentare deutsch, Bezeichner englisch. Ordner- und Dateinamen auf der Festplatte und JSON-Schlüssel nie übersetzen.
- Kindgerecht schreiben: kurze Sätze, grosse Knöpfe. Die Jüngsten lernen gerade lesen.
- **Beschreibung** in diesem (öffentlichen) Projekt: `README.md` (Deutsch) und `README.en.md` (Englisch), Bilder in `bilder/` (`suona_icon.png`, `luna_und_fuzz.png`, `startseite.png`). **Bei jeder sichtbaren Änderung der App ungefragt nachführen** (ausdrücklicher Wunsch des Besitzers): neue Funktionen, geänderte Wege in der Bedienung, „Kommt bald“ abhaken, neues Symbol oder neue Figuren auch als Bild. Das frühere Download-Projekt `suona-releases` wird nicht mehr benutzt (Wunsch des Besitzers).

## Musik
- `Pitch` speichert den **klingenden** Ton (C4 = c'). Gitarrennoten stehen eine Oktave höher (Violinschlüssel mit kleiner 8), das rechnet `staffStep` ein: 0 = unterste Linie, E2 = −7 (unter der 3. Hilfslinie), E5 = 14 (auf der 3. Hilfslinie oben).
- Notennamen (`note_names.dart`): deutsch H/B/Fis/Es und Helmholtz-Oktaven (E, e, e', e''), international B/B♭/F♯ und E2…E5. Einstellung im Lehrerbereich. Benannt wird nach dem **klingenden** Ton (so wie in guitarTALKS: leere e-Saite = e').
- Vorzeichen-Schreibweise (`AccidentalStyle`: nur ♯, nur ♭, gemischt) wird mit `applyAccidentalStyle` auf jeden Notenvorrat angewendet.
- Gefragt wird die Schreibweise (Fis ≠ Ges), nicht nur der Klang.
- Notenschrift: Bravura (SMuFL, `assets/fonts/Bravura.otf`, OFL). Grösse = 4 Linienabstände pro Schriftgrösse, Bezugspunkt der Zeichen ist die Grundlinie (`StaffPainter._glyph`). Das Notensystem malt Linien/Schlüssel und Noten getrennt (`drawStaff`/`drawNotes`), damit beim Wechsel nur die Note hereinrutscht.
- Standardstimmung und Griffbrett bis 12. Bund: `guitar.dart` (Saite 1 = hohe e-Saite).

## Griffbrett (Paket 2)
- Fragearten (`core/game/question.dart`): `nameFromStaff` (Note → Name), `fretFromStaff` (Note → Stelle antippen), `nameFromFret` (Punkt → Name), `staffFromFret` (Punkt → Note ins Notensystem setzen). `QuestionFactory` baut eine Frage zu einem Ton.
- Ohne Griffbrett-Bereich (Übung nach Lehrplan) zählt jede Stelle bis zum 12. Bund, und gezeigt wird die tiefste Stelle (so lernt man den Ton zuerst). Mit Bereich (`FretRange`: Saiten, Bünde) nur Stellen darin, gezeigt wird eine zufällige.
- Vom Griffbrett aus ist die Schreibweise offen: Fis und Ges zählen beide (`isRightName(enharmonicOk:)`, beim Setzen zählt der Klang).
- Lernkartei getrennt: Notenlesen ohne Präfix, Griffbrett mit `G:` (`NoteStatsPrefix.fretboard`). Der Lehrerbereich zeigt beides.
- `Fretboard` (`widgets/fretboard.dart`): gleich breite Bünde (leichter zu treffen), links die leeren Saiten, Einlagen 3/5/7/9/12. Einstellung „Tiefe E-Saite oben“ (`lowStringOnTop`), Standard wie Tabulatur (hohe e-Saite oben). Ein falsch angetippter Punkt zeigt, welcher Ton dort liegt.
- `StaffTapArea` (`widgets/staff.dart`) macht das Notensystem antippbar (`stepAt`), `pitchFromStaffStep` rechnet zurück.
- Arcade (`core/game/arcade_settings.dart`): Spielart `ArcadeAnswer` (Rekord pro Art in `Profile.arcadeBests`, altes Feld `arcadeBest` wird übernommen), Töne nach Lehrplan oder nach Saiten/Bünden, Tempo. Eingebaute Vorlagen ändern nur den Bereich, eigene Vorlagen (alles) speichert die Lehrperson hinter der Sperre (`passTeacherGate`) in `arcade_vorlagen.json`, löschen im Lehrerbereich unter „Lehrpläne“.

## Abenteuer und Shop (Paket 3)
- **Stationen** (`core/game/adventure.dart`): Kinderzimmer, Garage, Schulaula, Jugendclub, Stadtfest, Tonstudio, Festival, Stadion. Die Lehrplan-Schritte werden gleichmässig verteilt (`stepsOf`, bei 9 Schritten bekommt das Stadion zwei). Eine Station öffnet sich **von selbst** (Wunsch des Besitzers: Lehrperson und Eltern müssen nichts freischalten), wenn der Auftritt der vorigen geschafft ist **und** dort genug Sterne gesammelt sind (`Difficulty.starsToAdvance`: Mini 9, Junior 10, Teen 12, Profi 13 von 18; sonst `StationLock.stars`). Schon begonnene Stationen bleiben immer offen. Die Lehrperson kann vorziehen: Steht das Kind mit „Ist bei“ schon beim ersten neuen Schritt der Station, reicht der Auftritt. Nach jedem Level rückt der Lehrplan-Schritt bis zur letzten offenen Station nach (`Adventure.advance`, `openCount`), damit auch Üben die neuen Töne bringt. Meldungen: Karte („★ 6/10“ unter der Station, Text beim Antippen, `TourSpec.lockText`), Station (Karte „So geht … auf“), Ergebnis (`unlockNote`: „Neue Station frei“ oder fehlende Sterne), Startseite („Noch 4 Sterne bis …“), Lehrerbereich. Die Akkord-Tour (`ChordTour.lockOf`/`advance`, `chordStep`) funktioniert gleich.
- **Level** (`Adventure.plan`): 0 Aufwärmen (nur neue Töne, ohne Zeit), 1 Probe (Notenname), 2 Griffbrett, 3 Welcher Ton?, 4 Generalprobe (gemischt), 5 Auftritt (15 Töne, gemischt). Zeit pro Ton 12 s in der ersten bis 5 s in der letzten Station (`timeFor`). Sterne strenger als beim Üben (60/75/90 %). Erstes Schaffen gibt 15 Münzen, ein Auftritt 50. Das beste Ergebnis zählt. Gespeichert in `Profile.adventure[curriculumId]` (8 × 6 Sterne).
- **Publikum**: Stimmung startet bei 0.6, richtig +0.08, falsch −(0.14 + 0.01 × Station, Auftritt +0.04). Bei 0 ist das Level vorbei.
- **Stufen** (`core/game/difficulty.dart`, Wunsch des Besitzers: nach Alter): Mini (6–8), Junior (9–11, Standard), Teen (12–15), Profi (16+). Die Lehrperson stellt sie pro Profil im Lehrerbereich ein (`Profile.difficulty`). Sie verändert Zeit pro Ton (×1.6/1.3/1.0/0.8, mindestens 3 s), wie lange Probe und Griffbrett ohne Zeit bleiben, Publikum (Fehler ×0.6/0.8/1.0/1.2, richtig +0.10/0.09/0.08/0.07) und bei Mini die Länge der Level (6/8/12 statt 8/10/15). Die Zahlen oben gelten für Teen.
- **Pedale** (nur im Abenteuer, je einmal pro Level): Schild-Pedal (der nächste Fehler zählt nicht), Kapodaster (Zeit für einen Ton anhalten, nur mit Zeitdruck), Stimmgerät (streicht zwei falsche Namen oder zeigt die Saite, nicht bei „Note setzen“).
- **Shop** (`core/game/shop.dart`, `features/shop/shop_screen.dart`): Reiter Aussehen, Sets, Kopf, Brillen, Hals, Westen, Gitarren, Amps, Pedale. Rund 70 Teile. Nur Spiel-Münzen, keine Käufe mit Geld. Anprobieren vor dem Kauf, Kauf muss einmal bestätigt werden (gegen Versehen). Farben (Haut, Haare, Augen, Shirt) sind gratis.
- **Gitarren**: akustisch (`Shop.acousticGuitars`, muss zu `ACOUSTIC_GUITARS` im Figuren-Programm passen, der Test prüft das) oder E-Gitarre. Gratis sind die beiden E-Gitarren der Figuren und die Konzertgitarre (`Shop.starterAcoustic`). Beim neuen Profil wählt das Kind nach der Figur seine Startgitarre (E-Gitarre oder Konzertgitarre, Pflicht).
- **Amps** (Fach `amp`) stehen rechts neben der Figur, aber nur mit E-Gitarre. Mit akustischer Gitarre bleiben sie unsichtbar, der Shop zeigt dann einen Hinweis und in der Vorschau die E-Gitarre der Figur (`withElectric`).
- **Sets** (`Shop.sets`, `OutfitSet`): Strasse, Strand, Flower-Power, Country, Jazz-Gala, Heavy Metal, Weltall, Pirat, Winter, Magie, Disco, Rockstar. Jedes Teil gehört zu höchstens einem Set. Ein volles Set gibt ein Abzeichen (`set_<id>`), „Meine Teile anziehen“ zieht alle gekauften Teile eines Sets an. Kaufen geht direkt in der Set-Karte.
- **Abzeichen** (`core/game/badges.dart`): werden aus dem Spielstand berechnet, nicht gespeichert.

## Akkorde (Akkord-Tour)
- **Griffe** (`core/music/chords.dart`, `ChordLibrary`): rund 25 Griffe der offenen Lage ohne Barré, gespeichert als voller Griff auf 6 Saiten (Liederbuch-Schreibweise `x32010`, Finger `032010`). Für die ersten Etappen wird er auf die hohen Saiten gekürzt (`fretsOn(strings)`): der kleine C-Griff ist der grosse ohne d-, A- und E-Saite. So kennt das Kind die Griffe, wenn Saiten dazukommen. Auf 3 Saiten wird nie eine Saite gedämpft (Test). Töne mit Schreibweise aus den Intervallen (`pitches`: D-Dur mit Fis). Namen nach Einstellung (`chordName`: H7/B7). Sehen zwei Akkorde auf N Saiten gleich aus (E/E7, Em/Cmaj7 auf 3 Saiten), zählen beide (`sameShape`).
- **Akkord-Lehrplan** (`ChordCurriculum`, Format `suona-akkordplan` v1, `Akkordplaene/<id>.json`): Schritte mit Titel, neuen Akkorden und Saitenzahl (3–6). Eingebaut `BuiltInChordCurricula.tour`, Reihenfolge vom Besitzer: C G G7 · Em F · Am · D Dm D7 (alle 3 Saiten) · D D7 Dm F (4) · C Am A A7 (5) · Em E E7 G G7 (6) · H7 (6). Profil: `chordCurriculumId`, `chordStep` (setzt die Lehrperson), Sterne in `chordAdventure`. Lernkartei: `A:<id>` (erkennen), `AG:<id>` (Griff bauen).
- **Tour** (`core/game/chord_adventure.dart`, `ChordTour`): gleich gebaut wie das Noten-Abenteuer (8 Etappen: Lagerfeuer, Pausenplatz, Strassenmusik, Zeltlager, Strandparty, Musical-Bühne, Open-Air, Grosses Finale; Sperre durch Auftritt + Lehrperson; Stufen; Publikum). Level: 0 Aufwärmen (Griffbild → Name), 1 Griff bauen, 2 Aus den Noten (Notenstapel → Name), 3 Wechsel (zwei Akkorde abwechselnd bauen), 4 Generalprobe, 5 Lied begleiten (`Song.generate`: erfundene Titel und Akkordfolgen, nie zweimal derselbe Akkord hintereinander, keine echten Lieder wegen Urheberrecht). Zeit: Griff bauen 12 s bis 8,5 s, Erkennen 10 s bis 4,75 s, mal Stufe.
- **Weltkarte und Station** sind gemeinsam für beide Abenteuer (`features/adventure/tour.dart`: `TourSpec`, `NoteTour`, `ChordTourSpec` in `features/chords/chord_launch.dart`).
- **Griffbild** (`widgets/chord_board.dart`, `ChordBoard`): wie unser Griffbrett waagrecht (Wunsch des Besitzers), nur die nötigen Saiten, 5 Bünde, Fingernummern in den Punkten, links „o“/„x“. Beim Bauen: Punkt antippen setzt/entfernt (ein Punkt pro Saite), links antippen nimmt den Punkt weg oder schaltet „x“ (erst ab 4 Saiten). „Fertig“ prüft (kein automatisches Prüfen, sonst wäre Em auf leeren Saiten sofort richtig).
- **Spielbildschirm** `features/chords/chord_quiz_screen.dart` (eigener, nicht `QuizScreen`), Akkord-Seite `chords_screen.dart` (Kachel „Akkorde“ auf der Startseite: Üben, Akkord-Tour, Akkord-Arcade mit Rekord `arcadeBests['chords']`). `ResultScreen` gilt für beide (`again`, `next`, `arcade`, `concert`).
- Notensystem kann Akkorde (`StaffView(chord: true)`: Sekunden versetzt, Vorzeichen gestaffelt). Klang: `Sounds.strum` (Saiten 35 ms versetzt).
- Lehrerbereich: pro Profil Akkord-Lehrplan, „Ist bei“, Stand der Tour und Lernstand (Erkennen/Griff bauen), „Akkord-Tour neu beginnen“; Akkord-Lehrpläne unter „Lehrpläne“ (`chord_curriculum_editor.dart`).

## Echt spielen (Paket 4, Teil 1)
- Schalter **„Gitarre“** oben im Übungsbildschirm (`_PlayToggle` in `quiz_screen.dart`), gilt in Üben, Arcade und Abenteuer, gespeichert pro Kind (`Profile.playWithGuitar`). Ist er an, läuft `MicListener`, und statt der Notenknöpfe steht ein Zuhör-Feld (rotes Mikrofon = an, Lautstärke, „Ich höre …“, `_listenPanel`). Startet das Mikrofon nicht (oder keine Erlaubnis), erscheint eine Erklärung mit „Antippen“.
- Nur bei **Noten lesen** (`nameFromStaff`) und **Wo liegt die Note?** (`fretFromStaff`, Antippen geht weiter). Nicht bei „Welcher Ton ist das?“ (man müsste nur den Punkt nachspielen) und „Note setzen“.
- **Schiedsrichter** `core/audio/note_judge.dart` (`NoteJudge`): richtig nach 3 klaren gleichen Werten (≈0,15 s), falsch nach 4 (≈0,2 s), 8 Werte Schonzeit nach jeder Frage, der Ton der letzten Frage zählt erst nach einer Pause wieder (nachklingende Saite, Ton der App), nur Töne im Gitarrenbereich und höchstens 40 Cent daneben. Die Oktave zählt; die Rückmeldung sagt „eine Oktave zu hoch/tief“ oder welcher Ton gespielt wurde. Getestet auch mit erzeugten gezupften Saiten.

## Rhythmus (Paket 5, Teil 1)
- **Kachel „Rhythmus“** auf der Startseite (ersetzt die Kachel „Abenteuer“; das Abenteuer bleibt über die grosse Karte „Weiter im Abenteuer“ erreichbar). Einstellungen `features/rhythm/rhythm_screen.dart`: Spielart (`RhythmMode.read` Noten laufen zur Linie, `echo` Nachklatschen: Band spielt einen Takt vor, Kind tippt ihn nach), Stufe, Musik (`Groove` Rock/Pop/Reggae, erfunden), Tempo 56–140 (ohne Wahl nach `Difficulty`: 70/80/90/100, `defaultRhythmTempo`), Hilfe-Klick (Holzklötzchen auf jeder Note). Gemerkt pro Profil in `Profile.rhythm` (`RhythmProgress`, JSON `rhythm`: Wahl und beste Sterne pro Stufe).
- **Stufen** (`RhythmLevel.all`, `core/rhythm/rhythm.dart`): Viertel, Halbe, Achtel, Punktiert, Sechzehntel (mit Synkopen), Triolen (Wunsch des Besitzers; `RhythmCell.triplets`, `RhythmGlyph.tripletEighth`, Balken mit kursiver „3“). Neue Stufen immer hinten anhängen (Sterne werden nach Index gespeichert, `RhythmProgress._fill` ergänzt). Takte würfelt `generateBar` aus Bausteinen (`RhythmCell`, Gewichte pro Stufe), mindestens zwei Noten, höchstens zwei Pausen. Runde: 8 Takte bzw. 6 × Vorspielen/Nachtippen (`RhythmRound.plan`), vorher 4 Klicks zum Einzählen.
- **Band** (`core/rhythm/band.dart`, `renderBand`): eine einzige Tonspur (Schlagzeug, Bass, Gitarre C–G–Am–F, Einzähl-Klicks, Hilfe-Klicks), im Hintergrund gerechnet (`Isolate.run` in einer *statischen* Methode, sonst geht der ganze Bildschirm mit und es scheitert), einmal abgespielt. `RhythmPlayer` (`core/rhythm/rhythm_player.dart`): Uhr = Stoppuhr, sanft an `SoLoud.getPosition` angeglichen. Ohne Ton läuft nur die Uhr (`silent`).
- **Bewerten** (`RhythmRound.tap`/`sweep`): Fenster perfekt/gut/knapp 45/90/140 ms, mal Stufe (Mini 1.3, Junior 1.15, Teen 1.0, Profi 0.9, `HitWindows`). Tipper ohne Note = „Zu viel“ (Combo weg), ausser beim Einzählen und beim Vorspielen. Münzen: 1 pro Treffer mal Combo (nicht 5, eine Runde hat 20–60 Noten), dazu Sterne-Bonus; Sterne nach Genauigkeit 90/70/40 %. Ein Übungstag zählt nach einer Runde.
- **Spielbildschirm** `rhythm_game_screen.dart`: Notenband `RhythmLanePainter` (`rhythm_lane.dart`, Bravura, eine Linie, Ziellinie links, Taktstrich knapp vor der ersten Note, beim Nachtippen erscheinen die Noten erst nach dem Tippen; grün/gelb/rot), grosse Tippfläche (reagiert beim Herunterdrücken, `Listener.onPointerDown`, nicht erst beim Loslassen), Leertaste/Enter/F/J, Esc beendet. Handy quer: Band links, Tippfläche rechts. Ergebnis über `ResultScreen(summary:, extra: RhythmSummary)`: Treffer nach Art, „eher zu früh/spät“ und bei gleichmässiger Abweichung „Gerät anpassen“ (`suggestedShift`).
- **Verzögerung des Geräts** (`RhythmOffset`, `rhythm_offset.dart`): Ton + Berührung, abgezogen beim Bewerten (das Bild läuft 30 ms früher, `_visualLead`). Gespeichert nur auf dem Gerät (`SuonaSettings.rhythmOffsetMs`, null = Schätzung: Android 90, iOS 60, Computer 40 ms). **Einstimmen** (`rhythm_calibration.dart`, Wunsch des Besitzers: genauer als im Prototyp): 4 + 16 Klicks bei 100 Schlägen/min, nur Zuhören (kein eigener Tipp-Klang, der käme selbst verzögert), Median ohne Ausreisser (`Calibration.measure`), Punkte-Grafik früher/später, „gleichmässig“ ab Streuung ≤ 35 ms, −5/+5 ms von Hand, zurück zur Schätzung. Immer vor dem Klick (unter −40 ms) = nochmals tippen.
- Lehrerbereich: Zeile „Rhythmus“ mit Sternen pro Stufe (`_RhythmLine`). Datenschutz: in `privacy.dart` beschrieben.

## Lieder aus Scrivi (Wunsch des Besitzers: Scrivi als Werkzeug für Lehrpersonen)
- Scrivi (Notenschreibprogramm der Familie) legt mit „An Suona senden“ ein Lied in `<Dokumente>/Suona-Eingang/<id>.json` (Format `scrivi-suona` v1: `id`, `title`, `chords` = Akkordname pro Takt oder null, `notes` = Melodie als Ton-Schlüssel wie `E4`, `F#4`). Ordner- und Dateinamen nie übersetzen.
- Suona übernimmt **nur auf Knopfdruck** im Lehrerbereich (Lehrpläne → „Lieder aus Scrivi“ → „Aus Scrivi übernehmen“, nur am Computer; `SuonaState.importScriviSongs`, die Datei im Eingang wird danach gelöscht). Gespeichert in `Lieder/<id>.json` (`TeacherSong`, Format `suona-lied` v1, `core/music/teacher_song.dart`).
- Akkord-Tour, Level „Lied begleiten“: Passt ein Lied zu den Akkorden des Kindes (`TeacherSong.fits`: alle Takt-Akkorde im Vorrat, mindestens zwei Takte), wird es statt eines erfundenen gespielt (`SuonaState.songFor`, `Song.fromBars`: gleiche Takte hintereinander zusammengefasst, beim Wiederholen nie zweimal derselbe). Akkordnamen über `TeacherSong.chordFromName` (H → B, „min“/„-“ → m, Bass nach „/“ fällt weg; unbekannte → Lied passt nie).
- „Lehrplan aus der Melodie“: `TeacherSong.toCurriculum` (Töne in der Reihenfolge des ersten Auftretens, je drei pro Schritt), öffnet den Lehrplan-Editor zum Anpassen.
- Datenschutz: in `privacy.dart` beschrieben (keine Kinderdaten, nur dieses Gerät).

## Lehrpläne
- `Curriculum` = Schritte mit **neuen** Tönen. Eingebaut: guitarTALKS (Markus Engler), nur die Reihenfolge der Töne, keine Stücke oder Figuren aus dem Buch (Urheberrecht). Eigene Lehrpläne legt die Lehrperson an (`curriculum_editor.dart`), z. B. „Play Guitar Junior“ (macht der Besitzer selbst).
- Jedes Profil hat `curriculumId` und `step` (wie weit das Kind ist: rückt mit dem Abenteuer von selbst nach, die Lehrperson kann ihn im Lehrerbereich setzen). Üben nimmt alle Töne bis `step`, die neuen Töne des aktuellen Schritts kommen doppelt so oft.

## Spiel
- Lernkartei (`note_stats.dart`): pro Ton Fach 0–5, richtig = ein Fach höher, falsch = Fach 0. Unsichere Töne kommen öfter, nie zweimal derselbe hintereinander.
- Münzen: 5 pro richtigem Ton, Combo ×2 ab 5 und ×3 ab 10 in Folge. Sterne nach Trefferquote (90/70/40 %), Bonus 5/10/20.
- Ein Übungstag zählt nach einer ganzen Übungsrunde (10 Töne) oder ab 10 Tönen im Arcade.
- Klänge werden im Speicher erzeugt (`sounds.dart`, `flutter_soloud` 5.2.3 wie Volti): gezupfte Saite (Karplus-Strong), richtig, falsch, Münzen, Fanfare.
- Tonerkennung (`pitch_detector.dart`): YIN, getestet mit Sinustönen und gezupften Saiten E2–E5. Mikrofon über `flutter_recorder` (miniaudio, alle Plattformen, unter Linux braucht der Build `libasound2-dev`).

## Daten
Alles im Datenordner der App (`getApplicationSupportDirectory`, unter Windows `%APPDATA%\Suona\Suona`):
- `Spielstaende/<id>.json` (Format `suona-profil` v1, mit `difficulty`, `look` (auch `neck`, `amp`), `owned`, `adventure`, `chordCurriculum`, `chordStep`, `chordAdventure`, `rhythm`)
- `Lehrplaene/<id>.json` (Format `suona-lehrplan` v1), `Akkordplaene/<id>.json` (Format `suona-akkordplan` v1)
- `einstellungen.json`, `arcade_vorlagen.json`, `fehler.log`, `update.log`
Geschrieben wird immer über eine Zwischendatei (`json_files.dart`).

## Aufbau
```
lib/
  app/         l10n, Theme (Paletten dunkel/hell, Verläufe, Schriften Sora + IBM Plex Sans), Updater, Fehlerprotokoll, Version
  core/
    music/     Pitch, Notennamen, Gitarre, Lehrpläne
    game/      Lernkartei, Münzen/Combo/Sterne, Tages-Streak, Fragen, Arcade, Abenteuer, Shop, Abzeichen
    rhythm/    Rhythmus: Takte, Runde und Bewertung, Band (Tonspur), Player, Profil-Stand
    character/ Aussehen (CharacterLook, Farbpaletten), Figuren zusammensetzen (CharacterArt)
    profiles/  Profil, JSON-Dateien
    audio/     Klänge, Tonerkennung, Mikrofon
    suona_state.dart  Zustand der App (SuonaScope)
  features/    start (Wer spielt?), home (mit Abzeichen), quiz (Üben, Arcade, Abenteuer-Level, Ergebnis), arcade (Einstellungen),
               adventure (Weltkarte, Station, Tour), chords (Akkord-Seite, Akkord-Quiz, Akkord-Tour), rhythm (Einstellungen, Spiel, Notenband, Einstimmen), shop (Shop und Aussehen),
               teacher (Lehrerbereich)
  widgets/     visuals (Karten, Verlaufs-Knöpfe, Kacheln, Figuren, Münzen), game_parts (Antwortknöpfe, Rückmeldung, Zeit, Publikum, Notenblatt), Notensystem, Griffbrett, Griffbild für Akkorde
assets/characters/  Luna und Fuzz als SVG (ganz und nur Gesicht), erzeugt mit tool/make_characters.py.
tool/make_characters.py  zeichnet die Figuren (siehe „Figuren“)
tool/make_icon.py   erzeugt das App-Symbol wie Volti/Conti (Verlauf + weisse Marke: Plektrum mit Achtelnoten; Windows .ico, Android, assets/brand)
```

## Darstellung (Wunsch des Besitzers: wie Volti und Conti)
- **Farben** in `lib/app/theme.dart`: `Palette.dark` (Standard) und `Palette.light`, gleiche Werte wie Volti (Karten `#18191D` auf `#0D0E11`, hell Weiss auf `#F1F2F6`). `SuonaColors` liefert die gerade gültigen Farben (statische Getter). `SuonaApp` setzt die Palette nach hell/dunkel (`_PaletteSwitch`) und baut bei einem Wechsel alles neu auf. Darum kein `const` um Widgets mit `SuonaColors`.
- **Vier Verläufe mit fester Bedeutung:** `brand` Pink → Violett (Bühne: Logo, Hauptknöpfe, Abenteuer, Auswahl), `mint` Mint → Blau (richtig, geschafft, Übungstage), `sun` Gelb → Pink (Münzen, Streak, Combo, Sterne, Shop), `sky` Türkis → Blau (Zeit, Griffbrett, Hinweise). Schrift auf Verläufen immer weiss.
- **Hell/dunkel** stellt die Lehrperson im Lehrerbereich ein (Einstellungen → Darstellung, `SuonaSettings.themeMode`, Standard dunkel).
- **Schriften:** Sora (Überschriften, Antwortknöpfe, Zahlen, nur 600/700) und IBM Plex Sans (`Plex`, Text), feste Schnitte aus Volti, OFL-Texte unter Lizenzen. `display()` und `body()` in `theme.dart`.
- **Bausteine:** `widgets/visuals.dart` (`SuonaCard`, `MenuTile`, `GradientButton`, `GradientIcon`, `RoundIconButton`, `InfoPill`, `ChoiceCard`, `ScreenHeader`, `GradientBar`, `SuonaLogo`, `Plectrum` = Plektrum aus dem App-Symbol als Zeichen für „hier bist du“, `characterGlow` = weiches Leuchten hinter der Figur) und `widgets/game_parts.dart` (`AnswerButton`: richtig im Mint-Verlauf, falsch rot, Lösung mit Mint-Rand; `FeedbackBadge`, `ProgressDots` = Linie mit Punkten pro Frage, Plektrum an der aktuellen Stelle und „3 von 10“ bzw. „Takt 3 von 8“; `TimeBar`, `CrowdBar`, `ComboBadge`, `PaperCard`, `BoardCard`). Karten 20–24 Punkte rund mit feinem Rand. **Kein Leuchten (Glow) um Knöpfe, Pillen oder Logo** (Wunsch des Besitzers): Farbe kommt nur aus den Verläufen. Leuchten gibt es nur hinter der Figur (`characterGlow`) und als Lautstärke-Anzeige des Mikrofons. Gewählte Karten (`ChoiceCard`) haben einen Rand im Bühnen-Verlauf, mit `mark: true` dazu ein kleines Plektrum in der Ecke.
- Das **Notenblatt** bleibt in beiden Modi weiss (`SuonaColors.paper`, Noten `paperInk`, richtig `paperOk`, falsch `paperWrong`). Griffbrett und Griffbild bleiben Holz.
- **Startseite** (zweite Fassung nach dem Gestaltungs-Vorschlag des Besitzers): links eine Karte mit der Figur auf der **Bühne ihrer Station** (`StageView` in `widgets/stage.dart`, `StageBackdropPainter` malt die acht Stationen von Kinderzimmer bis Stadion, Station aus `homeStage` in `tour.dart`; oben „Aussehen“ und „Abzeichen“, Figur antippen = Aussehen), darunter der Streifen „Weiter im Abenteuer“ im Bühnen-Verlauf (`_AdventureBand`: Station, Level, sechs Plektren für die Level, weisser Knopf „Weiter“/„Zur Karte“, Meldungen zu fehlenden Sternen). Rechts vier Kacheln mit gemalter Vorschau (`TilePreviewView` in `widgets/tile_previews.dart`: Notenblatt, Griffbrett, Akkordgriff, Rhythmus), Arcade und Shop als schmale Zeilen, „Heute“ mit den Übungstagen der Woche.
- **Ergebnis** (`ResultScreen`): links dieselbe Bühne (im Noten-Abenteuer die gespielte Station, `AdventureOutcome.stage`), rechts Sterne, Münzen und Knöpfe. Rhythmus: Treffer als ein farbiger Balken mit Legende (Perfekt Mint, Gut Türkis, Knapp Gelb, Verpasst Rot). Rhythmus-Einstellungen mit fester Leiste unten (Zusammenfassung der Wahl und „Los“), im Spiel steht die Rückmeldung gleich rechts unter der Ziellinie, die Leertaste ist als Taste gezeichnet (`KeyCap`).
- **Handy** (Wunsch des Besitzers): Auf Android/iOS mit kürzerer Seite unter 600 Punkten ist Suona immer quer und ohne Systemleisten (`_prepareShortScreens` in `main.dart`), weil das Griffbrett hochkant zu schmale Bünde hätte. Tablets und Computer bleiben frei. Wenig Höhe (`context.compact`, Höhe unter 520, `ScreenFit` in `visuals.dart`) ordnet alles nebeneinander an: Startbildschirm Titel links/Profile rechts, Startseite Bühne links/Rest scrollbar mit kleinen Kacheln (Symbol links, ohne Vorschau), Übungen: „Noten lesen“ Notenblatt links, Notenknöpfe (4 + 3) rechts; „Welcher Ton ist das?“ Griffbrett über die ganze Breite und alle Knöpfe in einer Reihe darunter (♯ ♭ vorne, `_letterPad(oneRow: true)`, Wunsch des Besitzers: sonst zu eng); „Wo liegt die Note?“ schmales Notenblatt links, Griffbrett mit der Rückmeldung rechts (`_sideBySide` in `quiz_screen.dart`, ebenso im Akkord-Quiz), Ergebnis mit Knöpfen unter der Bühne, Arcade mit „Los!“ oben rechts, Rechenaufgabe mit Zahlen rechts. `GradientButton`, `RoundIconButton`, `InfoPill`, `MenuTile`, `ScreenHeader` und die Spiel-Bausteine werden dabei von selbst kleiner. Geprüft bei 800 × 370 und 740 × 340.
- **App-Symbol** wie Volti und Conti: Quadrat mit runden Ecken im Verlauf, weisse Marke: Plektrum in der klassischen Form mit runden Schultern und bauchigen Seiten (Wunsch des Besitzers, nach einem Bild von ihm), zwei Achtelnoten ausgeschnitten (`tool/make_icon.py`). Bei Änderungen auch `bilder/suona_icon.png` ersetzen.

## Figuren
- Stil „Mix 2“ (vom Besitzer gewählt, aus einem Vergleich von vier Stilen): grosse, glänzende Chibi-Augen und Bäckchen, dazu dicke dunkle Konturen (`#15121F`), harte Schatten als Sichel und Rock-Details. Luna: lange Haare, Stern im Haar (verschwindet unter Kopfbedeckungen) und auf dem Shirt, korallroter Rock, Ringelstrumpfhose, Stiefel, türkise Pfeil-Gitarre. Fuzz: oben stachlige Haare mit kurzen Seiten, Shirt mit Blitz, Jeans mit Riss, Turnschuhe, schwarzes Schweissband, rote Rock-Gitarre.
- **Baukasten:** `tool/make_characters.py` erzeugt `assets/characters/<figur>_template.svg` (Farben als Platzhalter `{{skin}}`, `{{hair}}` …, Stellen `<!--slot:guitar|vest|neck|glasses|hat|amp-->`, `<!--defs-->`) und `items.json` (Gitarren mit `kind` acoustic/electric und Amps für beide, übrige Teile pro Figur). Halsschmuck liegt im Körper über Shirt und Weste, der Amp ganz hinten in den Koordinaten der fertigen Figur (rechts der Füsse, Boden y = 296). `CharacterArt` (`core/character/character_art.dart`) setzt zur Laufzeit zusammen, `CharacterLook` (`core/character/look.dart`) hält Farben und Teile. `luna.svg`/`fuzz.svg` sind nur Vorschau und Download-Bild.
- Nie von Hand in den SVGs ändern, sondern im Python-Programm und neu erzeugen (`python3 tool/make_characters.py`). Ein neues Shop-Teil: im Programm zeichnen (für beide Figuren), in `Shop.items` mit Preis und Namen eintragen. Der Test prüft, dass jedes Shop-Teil für beide Figuren existiert.
- Grosse Hüte (`COVERING`, in `items.json` `covers`) sitzen auf der Krempen-Höhe `BRIM`. Darunter trägt Fuzz eine flache Frisur (`hathair`, ersetzt den Block `<!--slot:hairtop-->`), sonst stechen die Stacheln heraus. Krone, Bandana, Blumenkranz und Kopfhörer lassen die Stacheln. Anhänger und Halstücher (`HIDES_LOGO`, `hidesLogo`) blenden das Shirt-Bild aus (`<!--slot:logo-->`), sonst überlagern sie sich. Westen haben einen Kragen (`lapels`), damit man sie neben den Armen erkennt. Prüfbild aller Teile: jedes Teil gross an beiden Figuren rendern (`python3 tool/review_items.py <ordner>`) und ansehen, bevor es in den Shop kommt. `CharacterView(guitar: true)` zeigt nur Oberkörper und Gitarre (Gitarren im Shop, Startgitarre).
- Kopf und Körper sind getrennte Gruppen (`HEAD_SCALE` 1.16, `BODY_SCALE` 0.95), die Konturen bleiben trotzdem gleich dick (auch bei den Teilen).
- Der Anschlagarm liegt vor der Gitarre, der Greifarm hinter dem Hals (Wunsch des Besitzers).
- Keine Strichelung (`stroke-dasharray`) verwenden, `flutter_svg` kennt sie nicht. Schatten über `clipPath` funktionieren.
- Das Bild `bilder/luna_und_fuzz.png` bei Änderungen an den Grundfiguren neu erzeugen.

## Technik
- Flutter `3.47.9` (in `.github/workflows/build.yml`), Material 3. Hauptgerät: Microsoft Surface (Windows), danach Android, später evtl. iPad.
- Jeder Push auf `main` baut Windows (ZIP + `Suona-Setup.exe`) und Android (`Suona-Android.apk`) und legt sie als Release in diesem öffentlichen Projekt ab (zweisprachige Release-Texte). Von dort holt „Nach Updates suchen“ die neue Version (`Updater.repo`) (Ablauf wie Volti, siehe dort Punkt 33). Die Builds laden ihre Dateien direkt in einen Release-Entwurf (Job `draft`), der am Schluss veröffentlicht wird. Keine `upload-artifact`-Schritte: Der Speicher dafür ist im Konto voll (mit Volti geteilt).
- Versionsnummer `v0.1.<run_number>` über `--dart-define=SUONA_VERSION`, Android-versionName gleich (`--build-name`).
- **Android mit Obtainium** (Wunsch des Besitzers, wie Volti): Adresse `https://github.com/rawkhawk0663/suona`. Jede APK muss mit **demselben Schlüssel** signiert sein: Geheimnisse `SUONA_KEYSTORE` (Base64 der .jks) und `SUONA_KEYSTORE_PASSWORD` im GitHub-Projekt (`android/app/build.gradle.kts`, der Name des Schlüssels wird aus der Datei gelesen, der Schlüssel von Volti/Conti passt). Fehlen sie, wird mit dem Test-Schlüssel signiert (Warnung im Build). Hinweis auf Obtainium im Lehrerbereich unter „Über Suona“ (nur Android, ohne Link) und in den Release-Texten.
- Bedienung vollständig mit Finger möglich. Tastatur geht zusätzlich (Tasten c d e f g a h, `#` und `-` für die Vorzeichen).

## Prüfen
```bash
flutter analyze
flutter test
```
Sichtprüfung ohne Surface: `flutter build linux --debug`, unter Xvfb starten, mit `xdotool` bedienen, mit `import` Bildschirmfotos machen.
