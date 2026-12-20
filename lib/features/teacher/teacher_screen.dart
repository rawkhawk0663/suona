import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../app/error_log.dart';
import '../../app/l10n.dart';
import '../../app/theme.dart';
import '../../app/version.dart';
import '../../core/game/adventure.dart';
import '../../core/game/chord_adventure.dart';
import '../../core/game/difficulty.dart';
import '../../core/game/note_stats.dart';
import '../../core/music/chords.dart';
import '../../core/game/question.dart';
import '../../core/music/curriculum.dart';
import '../../core/music/note_names.dart';
import '../../core/music/teacher_song.dart';
import '../../core/profiles/profile.dart';
import '../../core/rhythm/rhythm.dart';
import '../../core/suona_state.dart';
import '../../widgets/visuals.dart';
import 'chord_curriculum_editor.dart';
import 'curriculum_editor.dart';
import 'mic_test.dart';
import 'privacy.dart';
import 'update_section.dart';

/// Lehrerbereich: Profile verwalten, Lehrpläne, Einstellungen,
/// Mikrofon-Test und „Über Suona“.
class TeacherScreen extends StatelessWidget {
  const TeacherScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Handy quer: niedrigere Leiste, Reiter nur mit Text.
    final small = context.compact;
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: small ? 44 : null,
          title: Text(tr('Lehrerbereich', 'Teacher area')),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelStyle: display(17),
            unselectedLabelStyle: display(17, weight: FontWeight.w600),
            tabs: [
              small ? Tab(text: tr('Profile', 'Profiles')) : Tab(icon: const Icon(Icons.people_alt_rounded), text: tr('Profile', 'Profiles')),
              small ? Tab(text: tr('Lehrpläne', 'Curricula')) : Tab(icon: const Icon(Icons.route_rounded), text: tr('Lehrpläne', 'Curricula')),
              small ? Tab(text: tr('Einstellungen', 'Settings')) : Tab(icon: const Icon(Icons.tune_rounded), text: tr('Einstellungen', 'Settings')),
              small ? Tab(text: tr('Mikrofon-Test', 'Mic test')) : Tab(icon: const Icon(Icons.mic_rounded), text: tr('Mikrofon-Test', 'Mic test')),
              small ? Tab(text: tr('Über Suona', 'About Suona')) : Tab(icon: const Icon(Icons.info_outline_rounded), text: tr('Über Suona', 'About Suona')),
            ],
          ),
        ),
        body: const TabBarView(
          children: [_ProfilesTab(), _CurriculaTab(), _SettingsTab(), MicTestPanel(), _AboutTab()],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- Profile

/// Alle Profile als Pillen (Gesicht + Spitzname, alphabetisch). Erst ein
/// Antippen öffnet das Profil darunter, so bleibt es auch bei über 30
/// Kindern übersichtlich (Wunsch des Besitzers). Ab 10 Profilen mit Suche.
class _ProfilesTab extends StatefulWidget {
  const _ProfilesTab();

  @override
  State<_ProfilesTab> createState() => _ProfilesTabState();
}

class _ProfilesTabState extends State<_ProfilesTab> {
  String? _selected;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final state = SuonaScope.of(context);
    if (state.profiles.isEmpty) {
      return Center(
        child: Text(
          tr(
            'Noch keine Profile. Die Kinder legen sie auf dem Startbildschirm an.',
            'No profiles yet. Children create them on the start screen.',
          ),
        ),
      );
    }
    final all = [...state.profiles]..sort((a, b) => a.nickname.toLowerCase().compareTo(b.nickname.toLowerCase()));
    final q = _query.trim().toLowerCase();
    final shown = q.isEmpty ? all : all.where((p) => p.nickname.toLowerCase().contains(q)).toList();
    final selected = all.where((p) => p.id == _selected).firstOrNull;
    final small = context.compact;
    return ListView(
      padding: EdgeInsets.all(small ? 14 : 20),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                tr('${all.length} Profile', '${all.length} profiles'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            if (all.length >= 10)
              SizedBox(
                width: 260,
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    isDense: true,
                    prefixIcon: const Icon(Icons.search_rounded),
                    hintText: tr('Spitzname suchen', 'Search nickname'),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final p in shown)
              _ProfilePill(
                profile: p,
                selected: p.id == _selected,
                onTap: () => setState(() => _selected = p.id == _selected ? null : p.id),
              ),
            if (shown.isEmpty)
              Text(tr('Kein Profil gefunden.', 'No profile found.'), style: body(15, color: SuonaColors.muted)),
          ],
        ),
        const SizedBox(height: 18),
        if (selected != null)
          _ProfileCard(key: ValueKey(selected.id), profile: selected)
        else
          Text(
            tr('Tippe ein Profil an, um es zu öffnen.', 'Tap a profile to open it.'),
            style: body(15, color: SuonaColors.muted),
          ),
      ],
    );
  }
}

/// Pille mit Gesicht und Spitzname. Gewählt im Bühnen-Verlauf.
class _ProfilePill extends StatelessWidget {
  const _ProfilePill({required this.profile, required this.selected, required this.onTap});
  final Profile profile;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        gradient: selected ? gradientOf(SuonaColors.brand, horizontal: true) : null,
        color: selected ? null : SuonaColors.cardHigh,
        border: selected ? null : Border.all(color: SuonaColors.line),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(5, 5, 16, 5),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                FaceBadge(profile.look, size: 34),
                const SizedBox(width: 8),
                Text(
                  profile.nickname,
                  style: body(16, weight: FontWeight.w600, color: selected ? Colors.white : SuonaColors.ink),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({super.key, required this.profile});
  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final state = SuonaScope.of(context);
    final curriculum = state.curriculumOf(profile);
    final step = profile.step.clamp(0, curriculum.steps.length - 1);
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                FaceBadge(profile.look, size: 58),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(profile.nickname, style: theme.textTheme.headlineSmall),
                      Text(
                        tr(
                          '${profile.coins} Münzen · ${profile.roundsPlayed} Runden · ${profile.totalCorrect} Töne richtig · Streak ${profile.streak.currentDays(DateTime.now())} (Rekord ${profile.streak.best})',
                          '${profile.coins} coins · ${profile.roundsPlayed} rounds · ${profile.totalCorrect} notes right · streak ${profile.streak.currentDays(DateTime.now())} (best ${profile.streak.best})',
                        ),
                        style: TextStyle(color: SuonaColors.muted),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: tr('Mehr', 'More'),
                  onSelected: (v) => _menu(context, v),
                  itemBuilder: (_) => [
                    PopupMenuItem(value: 'rename', child: Text(tr('Umbenennen', 'Rename'))),
                    PopupMenuItem(value: 'character', child: Text(tr('Figur wechseln', 'Switch character'))),
                    PopupMenuItem(value: 'reset', child: Text(tr('Lernstand zurücksetzen', 'Reset progress'))),
                    PopupMenuItem(value: 'adventure', child: Text(tr('Abenteuer neu beginnen', 'Restart adventure'))),
                    PopupMenuItem(value: 'chordtour', child: Text(tr('Akkord-Tour neu beginnen', 'Restart chord tour'))),
                    PopupMenuItem(value: 'delete', child: Text(tr('Profil löschen', 'Delete profile'))),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 16,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _LabeledDropdown<String>(
                  label: tr('Lehrplan', 'Curriculum'),
                  value: curriculum.id,
                  items: {for (final c in state.curricula) c.id: c.name},
                  onChanged: (id) {
                    profile
                      ..curriculumId = id
                      ..step = 0;
                    state.saveProfile(profile);
                  },
                ),
                _LabeledDropdown<int>(
                  label: tr('Ist bei', 'Currently at'),
                  value: step,
                  items: {
                    for (var i = 0; i < curriculum.steps.length; i++) i: '${i + 1}. ${curriculum.steps[i].title}',
                  },
                  onChanged: (s) {
                    profile.step = s;
                    state.saveProfile(profile);
                  },
                ),
                _LabeledDropdown<Difficulty>(
                  label: tr('Stufe', 'Level'),
                  value: profile.difficulty,
                  items: {for (final d in Difficulty.values) d: d.label},
                  onChanged: (d) {
                    profile.difficulty = d;
                    state.saveProfile(profile);
                  },
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              tr(
                'Stufe im Abenteuer: ${profile.difficulty.help} Die nächste Station geht von selbst auf, wenn der Auftritt geschafft ist und ${profile.difficulty.starsToAdvance} von 18 Sternen gesammelt sind. Gespeichert wird nur die Stufe, nicht das Alter.',
                'Adventure level: ${profile.difficulty.help} The next station opens by itself once the concert is played and ${profile.difficulty.starsToAdvance} of 18 stars are collected. Only the level is stored, not the age.',
              ),
              style: TextStyle(color: SuonaColors.muted),
            ),
            const SizedBox(height: 14),
            _AdventureLine(profile: profile, curriculum: curriculum),
            const SizedBox(height: 8),
            _RhythmLine(profile: profile),
            const SizedBox(height: 12),
            Text(tr('Lernstand Noten lesen', 'Progress: reading notes'), style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            _Mastery(profile: profile, curriculum: curriculum, step: step, naming: state.naming),
            const SizedBox(height: 12),
            Text(tr('Lernstand Griffbrett', 'Progress: fretboard'), style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            _Mastery(
              profile: profile,
              curriculum: curriculum,
              step: step,
              naming: state.naming,
              prefix: NoteStatsPrefix.fretboard,
              legend: false,
            ),
            const Divider(height: 34),
            _ChordSection(profile: profile),
          ],
        ),
      ),
    );
  }

  Future<void> _menu(BuildContext context, String action) async {
    final state = SuonaScope.read(context);
    switch (action) {
      case 'rename':
        final name = await _askText(context, tr('Neuer Spitzname', 'New nickname'), profile.nickname);
        if (name != null && name.trim().isNotEmpty) {
          profile.nickname = name.trim();
          await state.saveProfile(profile);
        }
      case 'character':
        profile.character = profile.character == Character.luna ? Character.fuzz : Character.luna;
        await state.saveProfile(profile);
      case 'adventure':
        if (await _confirm(
          context,
          tr('Abenteuer von ${profile.nickname} neu beginnen?', 'Restart ${profile.nickname}’s adventure?'),
          tr(
            'Alle Sterne auf der Weltkarte dieses Lehrplans gehen verloren. Münzen und gekaufte Teile bleiben.',
            'All stars on the world map for this curriculum are lost. Coins and bought items stay.',
          ),
        )) {
          profile.adventure.remove(profile.curriculumId);
          await state.saveProfile(profile);
        }
      case 'chordtour':
        if (await _confirm(
          context,
          tr('Akkord-Tour von ${profile.nickname} neu beginnen?', 'Restart ${profile.nickname}’s chord tour?'),
          tr(
            'Alle Sterne der Akkord-Tour gehen verloren. Münzen und gekaufte Teile bleiben.',
            'All chord tour stars are lost. Coins and bought items stay.',
          ),
        )) {
          profile.chordAdventure.remove(profile.chordCurriculumId);
          await state.saveProfile(profile);
        }
      case 'reset':
        if (await _confirm(
          context,
          tr('Lernstand von ${profile.nickname} zurücksetzen?', 'Reset ${profile.nickname}’s progress?'),
          tr(
            'Die App vergisst, welche Töne schon sicher sitzen. Münzen und Streak bleiben.',
            'The app forgets which notes are already secure. Coins and streak stay.',
          ),
        )) {
          profile.stats.map.clear();
          await state.saveProfile(profile);
        }
      case 'delete':
        if (await _confirm(
          context,
          tr('Profil ${profile.nickname} löschen?', 'Delete profile ${profile.nickname}?'),
          tr(
            'Alles von diesem Profil wird von diesem Gerät gelöscht: Münzen, Streak und Lernstand. Das lässt sich nicht rückgängig machen.',
            'Everything of this profile is deleted from this device: coins, streak and progress. This can’t be undone.',
          ),
        )) {
          await state.deleteProfile(profile);
        }
    }
  }
}

/// Töne des Lehrplans bis zum aktuellen Schritt, gefärbt nach Lernstand.
class _Mastery extends StatelessWidget {
  const _Mastery({
    required this.profile,
    required this.curriculum,
    required this.step,
    required this.naming,
    this.prefix = '',
    this.legend = true,
  });
  final Profile profile;
  final Curriculum curriculum;
  final int step;
  final NoteNaming naming;
  final String prefix;
  final bool legend;

  @override
  Widget build(BuildContext context) {
    final notes = curriculum.notesUpTo(step);
    Color colorOf(int box, int seen) {
      if (seen == 0) return SuonaColors.line;
      if (box >= 4) return SuonaColors.ok;
      if (box >= 2) return SuonaColors.gold;
      return SuonaColors.wrong;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final n in notes)
              Builder(
                builder: (_) {
                  final s = profile.stats.of(n, prefix: prefix);
                  return Tooltip(
                    message: tr('${s.correct} von ${s.seen} richtig', '${s.correct} of ${s.seen} right'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: colorOf(s.box, s.seen), borderRadius: BorderRadius.circular(10)),
                      child: Text(pitchNameWithOctave(n, naming), style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  );
                },
              ),
          ],
        ),
        if (legend) const SizedBox(height: 6),
        if (legend)
          Text(
            tr(
              'Grün: sitzt · Gelb: wird sicherer · Rot: noch unsicher · Grau: noch nie gezeigt',
              'Green: secure · Yellow: getting there · Red: still unsure · Grey: not shown yet',
            ),
            style: TextStyle(color: SuonaColors.muted, fontSize: 13),
          ),
      ],
    );
  }
}

class _LabeledDropdown<T> extends StatelessWidget {
  const _LabeledDropdown({required this.label, required this.value, required this.items, required this.onChanged});
  final String label;
  final T value;
  final Map<T, String> items;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$label: ', style: const TextStyle(fontWeight: FontWeight.w700)),
        DropdownButton<T>(
          value: items.containsKey(value) ? value : items.keys.first,
          items: [for (final e in items.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- Lehrpläne

class _CurriculaTab extends StatelessWidget {
  const _CurriculaTab();

  @override
  Widget build(BuildContext context) {
    final state = SuonaScope.of(context);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          tr(
            'Ein Lehrplan legt fest, in welcher Reihenfolge die Töne kommen. Jedes Profil bekommt seinen eigenen Lehrplan (unter „Profile“).',
            'A curriculum sets the order in which notes are learned. Each profile gets its own curriculum (under “Profiles”).',
          ),
          style: const TextStyle(fontSize: 16),
        ),
        const SizedBox(height: 14),
        for (final c in state.curricula)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
              leading: Icon(c.builtIn ? Icons.menu_book_rounded : Icons.edit_note_rounded, size: 32),
              title: Text(c.name, style: Theme.of(context).textTheme.titleLarge),
              subtitle: Text(
                '${c.steps.length} ${tr('Schritte', 'steps')} · ${c.allNotes.length} ${tr('Töne', 'notes')}'
                '${c.builtIn ? ' · ${tr('eingebaut', 'built in')}' : ''}'
                ' · ${tr('genutzt von', 'used by')} ${state.profiles.where((p) => p.curriculumId == c.id).length}',
              ),
              onTap: () =>
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CurriculumEditor(curriculum: c))),
              trailing: c.builtIn
                  ? const Icon(Icons.chevron_right_rounded)
                  : IconButton(
                      tooltip: tr('Löschen', 'Delete'),
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () async {
                        if (await _confirm(
                          context,
                          tr('Lehrplan „${c.name}“ löschen?', 'Delete curriculum “${c.name}”?'),
                          tr(
                            'Profile mit diesem Lehrplan bekommen wieder guitarTALKS.',
                            'Profiles using it switch back to guitarTALKS.',
                          ),
                        )) {
                          await state.deleteCurriculum(c);
                        }
                      },
                    ),
            ),
          ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: () {
              final c = Curriculum(
                id: state.newCurriculumId(),
                name: '',
                steps: [CurriculumStep(title: tr('Erste Töne', 'First notes'), notes: const [])],
              );
              Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CurriculumEditor(curriculum: c)));
            },
            icon: const Icon(Icons.add_rounded),
            label: Text(tr('Neuer Lehrplan', 'New curriculum')),
          ),
        ),
        const SizedBox(height: 32),
        Text(tr('Akkord-Lehrpläne', 'Chord curricula'), style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          tr(
            'In welcher Reihenfolge die Akkorde kommen und auf wie vielen Saiten. Jedes Profil bekommt seinen eigenen (unter „Profile“).',
            'The order in which chords come and on how many strings. Each profile gets its own (under “Profiles”).',
          ),
          style: TextStyle(color: SuonaColors.muted),
        ),
        const SizedBox(height: 8),
        for (final c in state.chordCurricula)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
              leading: Icon(c.builtIn ? Icons.library_music_rounded : Icons.edit_note_rounded, size: 32),
              title: Text(c.name, style: Theme.of(context).textTheme.titleLarge),
              subtitle: Text(
                '${c.steps.length} ${tr('Schritte', 'steps')} · ${c.steps.isEmpty ? 0 : c.chordsUpTo(c.steps.length - 1).length} ${tr('Akkorde', 'chords')}'
                '${c.builtIn ? ' · ${tr('eingebaut', 'built in')}' : ''}'
                ' · ${tr('genutzt von', 'used by')} ${state.profiles.where((p) => p.chordCurriculumId == c.id).length}',
              ),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => ChordCurriculumEditor(curriculum: c)),
              ),
              trailing: c.builtIn
                  ? const Icon(Icons.chevron_right_rounded)
                  : IconButton(
                      tooltip: tr('Löschen', 'Delete'),
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () async {
                        if (await _confirm(
                          context,
                          tr('Akkord-Lehrplan „${c.name}“ löschen?', 'Delete chord curriculum “${c.name}”?'),
                          tr(
                            'Profile mit diesem Akkord-Lehrplan bekommen wieder die Akkord-Tour.',
                            'Profiles using it switch back to the chord tour.',
                          ),
                        )) {
                          await state.deleteChordCurriculum(c);
                        }
                      },
                    ),
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: () {
              final c = ChordCurriculum(
                id: state.newCurriculumId(),
                name: '',
                steps: [ChordStep(title: tr('Erste Akkorde', 'First chords'), chords: const [], strings: 3)],
              );
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => ChordCurriculumEditor(curriculum: c)),
              );
            },
            icon: const Icon(Icons.add_rounded),
            label: Text(tr('Neuer Akkord-Lehrplan', 'New chord curriculum')),
          ),
        ),
        const SizedBox(height: 32),
        const _SongsSection(),
        const SizedBox(height: 32),
        Text(tr('Arcade-Vorlagen', 'Arcade presets'), style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          tr(
            'Eigene Vorlagen speicherst du in den Arcade-Einstellungen eines Profils („Als Vorlage speichern“). Sie stehen dann allen Profilen auf diesem Gerät zur Verfügung.',
            'Save your own presets in a profile’s arcade settings (“Save as preset”). They are then available to all profiles on this device.',
          ),
          style: TextStyle(color: SuonaColors.muted),
        ),
        const SizedBox(height: 8),
        if (state.customArcadePresets.isEmpty) Text(tr('Noch keine eigenen Vorlagen.', 'No presets of your own yet.')),
        for (final p in state.customArcadePresets)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: const Icon(Icons.bookmark_rounded),
              title: Text(p.name, style: Theme.of(context).textTheme.titleMedium),
              subtitle: Text(
                '${p.settings.answer.label} · ${p.settings.byCurriculum ? tr('nach Lehrplan', 'by curriculum') : tr('Bund ${p.settings.range.minFret}–${p.settings.range.maxFret}', 'frets ${p.settings.range.minFret}–${p.settings.range.maxFret}')} · ${p.settings.speed.label}',
              ),
              trailing: IconButton(
                tooltip: tr('Löschen', 'Delete'),
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () async {
                  if (await _confirm(
                    context,
                    tr('Vorlage „${p.name}“ löschen?', 'Delete preset “${p.name}”?'),
                    tr(
                      'Die Spielstände bleiben, nur die Vorlage verschwindet.',
                      'Game progress stays, only the preset is removed.',
                    ),
                  )) {
                    await state.deleteArcadePreset(p);
                  }
                },
              ),
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------- Lieder aus Scrivi

/// Lieder, die die Lehrperson in Scrivi geschrieben und mit „An Suona senden“ geschickt hat.
/// Übernommen wird nur auf Knopfdruck (Suona schaut nie von selbst nach).
class _SongsSection extends StatelessWidget {
  const _SongsSection();

  /// Nur am Computer: Unter Android haben die Apps keinen gemeinsamen Ordner.
  static bool get _available => Platform.isWindows || Platform.isLinux || Platform.isMacOS;

  Future<void> _import(BuildContext context) async {
    final state = SuonaScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final docs = await getApplicationDocumentsDirectory();
    final titles = await state.importScriviSongs(Directory(p.join(docs.path, 'Suona-Eingang')));
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          titles.isEmpty
              ? tr(
                  'Keine neuen Lieder. In Scrivi: Menü Datei → An Suona senden.',
                  'No new songs. In Scrivi: menu File → Send to Suona.',
                )
              : tr('Übernommen: ${titles.join(', ')}', 'Taken over: ${titles.join(', ')}'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = SuonaScope.of(context);
    final naming = state.naming;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tr('Lieder aus Scrivi', 'Songs from Scrivi'), style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          tr(
            'Lieder, die du in Scrivi schreibst und mit „An Suona senden“ schickst. In der Akkord-Tour begleitet '
                'das Kind beim Auftritt ein solches Lied, sobald es alle seine Akkorde kann. Aus der Melodie '
                'kannst du einen Lehrplan machen.',
            'Songs you write in Scrivi and send with “Send to Suona”. In the chord tour, the child accompanies '
                'such a song at the concert as soon as they know all its chords. You can turn the melody into a '
                'curriculum.',
          ),
          style: TextStyle(color: SuonaColors.muted),
        ),
        const SizedBox(height: 8),
        if (state.songs.isEmpty) Text(tr('Noch keine Lieder.', 'No songs yet.')),
        for (final s in state.songs)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
              leading: const Icon(Icons.queue_music_rounded, size: 32),
              title: Text(
                s.title.isEmpty ? tr('Ohne Titel', 'Untitled') : s.title,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              subtitle: Text(_summary(s, naming)),
              trailing: Wrap(
                spacing: 4,
                children: [
                  if (s.notes.isNotEmpty)
                    IconButton(
                      tooltip: tr('Lehrplan aus der Melodie', 'Curriculum from the melody'),
                      icon: const Icon(Icons.route_rounded),
                      onPressed: () {
                        final c = s.toCurriculum(state.newCurriculumId());
                        Navigator.of(
                          context,
                        ).push(MaterialPageRoute<void>(builder: (_) => CurriculumEditor(curriculum: c)));
                      },
                    ),
                  IconButton(
                    tooltip: tr('Löschen', 'Delete'),
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: () async {
                      if (await _confirm(
                        context,
                        tr('Lied „${s.title}“ löschen?', 'Delete song “${s.title}”?'),
                        tr('Lehrpläne daraus bleiben.', 'Curricula made from it stay.'),
                      )) {
                        await state.deleteSong(s);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        if (_available)
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: () => _import(context),
              icon: const Icon(Icons.download_rounded),
              label: Text(tr('Aus Scrivi übernehmen', 'Take over from Scrivi')),
            ),
          ),
      ],
    );
  }

  String _summary(TeacherSong s, NoteNaming naming) {
    final bars = s.chordBars;
    final parts = <String>[];
    if (s.chords.any((c) => c != null)) {
      if (bars == null) {
        parts.add(tr('Akkorde, die Suona nicht kennt', 'chords Suona doesn’t know'));
      } else {
        final names = <String>{for (final c in bars) chordName(c, naming)};
        parts.add('${tr('Akkorde', 'Chords')}: ${names.join(' ')}');
      }
    }
    if (s.notes.isNotEmpty) parts.add('${s.notes.toSet().length} ${tr('Töne', 'notes')}');
    return parts.join(' · ');
  }
}

// ---------------------------------------------------------------- Einstellungen

class _SettingsTab extends StatelessWidget {
  const _SettingsTab();

  @override
  Widget build(BuildContext context) {
    final state = SuonaScope.of(context);
    final s = state.settings;
    final theme = Theme.of(context);
    Widget section(String title, String help, Widget child) => Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleLarge),
          const SizedBox(height: 2),
          Text(help, style: TextStyle(color: SuonaColors.muted)),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        section(
          tr('Notennamen', 'Note names'),
          tr(
            'Wie die Töne auf den Tasten und in den Rückmeldungen heissen.',
            'How notes are named on the buttons and in feedback.',
          ),
          SegmentedButton<NoteNaming>(
            segments: [
              ButtonSegment(value: NoteNaming.german, label: Text(tr('Deutsch (H, B, Fis)', 'German (H, B, Fis)'))),
              ButtonSegment(
                value: NoteNaming.international,
                label: Text(tr('International (B, B♭, F♯)', 'International (B, B♭, F♯)')),
              ),
            ],
            selected: {s.naming},
            onSelectionChanged: (v) => state.updateSettings((x) => x.naming = v.first),
          ),
        ),
        section(
          tr('Vorzeichen', 'Sharps and flats'),
          tr(
            'Welche Schreibweise vorkommt, sobald ein Lehrplan Vorzeichen enthält.',
            'Which spelling appears once a curriculum contains sharps or flats.',
          ),
          SegmentedButton<AccidentalStyle>(
            segments: [
              ButtonSegment(value: AccidentalStyle.sharps, label: Text(tr('Nur ♯', 'Only ♯'))),
              ButtonSegment(value: AccidentalStyle.flats, label: Text(tr('Nur ♭', 'Only ♭'))),
              ButtonSegment(value: AccidentalStyle.mixed, label: Text(tr('♯ und ♭', '♯ and ♭'))),
            ],
            selected: {s.accidentals},
            onSelectionChanged: (v) => state.updateSettings((x) => x.accidentals = v.first),
          ),
        ),
        section(
          tr('Griffbrett', 'Fretboard'),
          tr('Welche Saite oben liegt.', 'Which string is at the top.'),
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(
                value: false,
                label: Text(tr('Hohe e-Saite oben (wie Tabulatur)', 'High E string on top (like tab)')),
              ),
              ButtonSegment(
                value: true,
                label: Text(tr('Tiefe E-Saite oben (Blick auf die Gitarre)', 'Low E string on top (looking down)')),
              ),
            ],
            selected: {s.lowStringOnTop},
            onSelectionChanged: (v) => state.updateSettings((x) => x.lowStringOnTop = v.first),
          ),
        ),
        section(
          tr('Ton', 'Sound'),
          tr('Gitarrentöne und Klänge im Spiel.', 'Guitar notes and sounds in the game.'),
          Switch(value: s.sound, onChanged: (v) => state.updateSettings((x) => x.sound = v)),
        ),
        section(
          tr('Darstellung', 'Appearance'),
          tr(
            'Dunkel ist Standard. Hell passt in sehr helle Räume.',
            'Dark is the default. Light suits very bright rooms.',
          ),
          SegmentedButton<ThemeMode>(
            segments: [
              ButtonSegment(value: ThemeMode.dark, icon: const Icon(Icons.dark_mode_rounded), label: Text(tr('Dunkel', 'Dark'))),
              ButtonSegment(value: ThemeMode.light, icon: const Icon(Icons.light_mode_rounded), label: Text(tr('Hell', 'Light'))),
              ButtonSegment(
                value: ThemeMode.system,
                icon: const Icon(Icons.brightness_auto_rounded),
                label: Text(tr('Wie das Gerät', 'Like the device')),
              ),
            ],
            selected: {s.themeMode},
            onSelectionChanged: (v) => state.updateSettings((x) => x.themeMode = v.first),
          ),
        ),
        section(
          'Sprache · Language',
          tr('Sprache der App.', 'Language of the app.'),
          SegmentedButton<AppLanguage?>(
            segments: [
              ButtonSegment(value: null, label: Text(tr('Wie das System', 'Like the system'))),
              for (final l in AppLanguage.values) ButtonSegment(value: l, label: Text(l.label)),
            ],
            selected: {s.language},
            onSelectionChanged: (v) => state.updateSettings((x) => x.language = v.first),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- Über Suona

class _AboutTab extends StatelessWidget {
  const _AboutTab();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Row(
          children: [
            const SuonaLogo(size: 64),
            const SizedBox(width: 16),
            Text('Suona', style: display(44)),
          ],
        ),
        Text('${tr('Version', 'Version')} $suonaVersion', style: theme.textTheme.titleMedium),
        const SizedBox(height: 18),
        Text(tr('Updates', 'Updates'), style: theme.textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          tr(
            'Suona sucht nie von selbst im Internet. Nur dieser Knopf fragt bei GitHub nach einer neuen Version. Dabei wird nichts über die Kinder gesendet.',
            'Suona never goes online by itself. Only this button asks GitHub for a new version. Nothing about the children is sent.',
          ),
          style: TextStyle(color: SuonaColors.muted),
        ),
        const SizedBox(height: 10),
        const UpdateSection(),
        if (!kIsWeb && Platform.isAndroid) ...[
          const SizedBox(height: 14),
          Text(tr('Automatische Updates auf Android', 'Automatic updates on Android'), style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            tr(
              'Mit der App Obtainium kommen neue Versionen von selbst: In Obtainium „App hinzufügen“ wählen und github.com/rawkhawk0663/suona eintragen.',
              'With the Obtainium app, new versions arrive by themselves: in Obtainium choose “Add app” and enter github.com/rawkhawk0663/suona.',
            ),
            style: TextStyle(color: SuonaColors.muted),
          ),
        ],
        const SizedBox(height: 26),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            OutlinedButton.icon(
              onPressed: () => showPrivacyDialog(context),
              icon: const Icon(Icons.shield_outlined),
              label: Text(tr('Datenschutz', 'Privacy')),
            ),
            OutlinedButton.icon(
              onPressed: () =>
                  showLicensePage(context: context, applicationName: 'Suona', applicationVersion: suonaVersion),
              icon: const Icon(Icons.description_outlined),
              label: Text(tr('Lizenzen', 'Licences')),
            ),
            OutlinedButton.icon(
              onPressed: () => _showErrorLog(context),
              icon: const Icon(Icons.bug_report_outlined),
              label: Text(tr('Fehlerprotokoll', 'Error log')),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _showErrorLog(BuildContext context) async {
    final text = await ErrorLog.read();
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(tr('Fehlerprotokoll', 'Error log')),
        content: SizedBox(
          width: 700,
          height: 420,
          child: text.isEmpty
              ? Center(child: Text(tr('Keine Fehler aufgezeichnet.', 'No errors recorded.')))
              : SingleChildScrollView(child: SelectableText(text, style: const TextStyle(fontSize: 12))),
        ),
        actions: [
          if (text.isNotEmpty)
            TextButton(
              onPressed: () async {
                await ErrorLog.clear();
                if (c.mounted) Navigator.pop(c);
              },
              child: Text(tr('Leeren', 'Clear')),
            ),
          if (text.isNotEmpty)
            TextButton(
              onPressed: () => Clipboard.setData(ClipboardData(text: text)),
              child: Text(tr('Kopieren', 'Copy')),
            ),
          FilledButton(onPressed: () => Navigator.pop(c), child: Text(tr('Schliessen', 'Close'))),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- Hilfen

Future<bool> _confirm(BuildContext context, String title, String text) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(text),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Abbrechen', 'Cancel'))),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Ja', 'Yes'))),
      ],
    ),
  );
  return ok == true;
}

Future<String?> _askText(BuildContext context, String title, String initial) {
  final ctrl = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: TextField(controller: ctrl, autofocus: true, maxLength: 16, onSubmitted: (v) => Navigator.pop(c, v)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Abbrechen', 'Cancel'))),
        FilledButton(onPressed: () => Navigator.pop(c, ctrl.text), child: Text(tr('Speichern', 'Save'))),
      ],
    ),
  ).whenComplete(ctrl.dispose);
}

/// Wie weit ein Kind im Abenteuer ist, und ob es auf den Unterricht wartet.
/// Akkorde eines Profils: Akkord-Lehrplan, wie weit, Akkord-Tour, Lernstand.
class _ChordSection extends StatelessWidget {
  const _ChordSection({required this.profile});
  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final state = SuonaScope.of(context);
    final theme = Theme.of(context);
    final c = state.chordCurriculumOf(profile);
    final step = c.steps.isEmpty ? 0 : profile.chordStep.clamp(0, c.steps.length - 1);
    final chords = c.steps.isEmpty ? <Chord>[] : c.chordsUpTo(step);
    Color colorOf(NoteStat s) {
      if (s.seen == 0) return SuonaColors.line;
      if (s.box >= 4) return SuonaColors.ok;
      if (s.box >= 2) return SuonaColors.gold;
      return SuonaColors.wrong;
    }

    Widget row(String title, String prefix) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 120, child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700))),
        Expanded(
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final ch in chords)
                Builder(
                  builder: (_) {
                    final st = profile.stats.ofKey('$prefix${ch.id}');
                    return Tooltip(
                      message: tr('${st.correct} von ${st.seen} richtig', '${st.correct} of ${st.seen} right'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: colorOf(st), borderRadius: BorderRadius.circular(10)),
                        child: Text(chordName(ch, state.naming), style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ],
    );

    var done = 0;
    for (var s = 0; s < ChordTour.stationCount; s++) {
      if (ChordTour.stationDone(profile, c.id, s)) done++;
    }
    final next = done < ChordTour.stationCount ? done : null;
    final waits = next != null && ChordTour.lockOf(profile, c, next) == StationLock.stars;
    final have = next == null || next == 0 ? 0 : ChordTour.starsIn(profile, c.id, next - 1);
    final need = profile.difficulty.starsToAdvance;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tr('Akkorde', 'Chords'), style: theme.textTheme.titleLarge),
        const SizedBox(height: 6),
        Wrap(
          spacing: 16,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _LabeledDropdown<String>(
              label: tr('Akkord-Lehrplan', 'Chord curriculum'),
              value: c.id,
              items: {for (final x in state.chordCurricula) x.id: x.name},
              onChanged: (id) {
                profile
                  ..chordCurriculumId = id
                  ..chordStep = 0;
                state.saveProfile(profile);
              },
            ),
            if (c.steps.isNotEmpty)
              _LabeledDropdown<int>(
                label: tr('Ist bei', 'Currently at'),
                value: step,
                items: {for (var i = 0; i < c.steps.length; i++) i: '${i + 1}. ${c.steps[i].title}'},
                onChanged: (s) {
                  profile.chordStep = s;
                  state.saveProfile(profile);
                },
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (c.steps.isNotEmpty)
          Row(
            children: [
              Icon(Icons.airport_shuttle_rounded, color: SuonaColors.muted),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  next == null
                      ? tr('Akkord-Tour: alle 8 Etappen geschafft!', 'Chord tour: all 8 stops done!')
                      : waits
                      ? tr(
                          'Akkord-Tour: $done von 8 Etappen. „${ChordTour.stationName(next)}“ geht auf bei $need Sternen in „${ChordTour.stationName(next - 1)}“ (jetzt $have). Mit „Ist bei“ kannst du vorziehen.',
                          'Chord tour: $done of 8 stops. “${ChordTour.stationName(next)}” opens at $need stars in “${ChordTour.stationName(next - 1)}” (now $have). Use “Currently at” to move ahead.',
                        )
                      : tr(
                          'Akkord-Tour: $done von 8 Etappen, jetzt in „${ChordTour.stationName(next)}“.',
                          'Chord tour: $done of 8 stops, now at “${ChordTour.stationName(next)}”.',
                        ),
                  style: TextStyle(
                    color: waits ? SuonaColors.accent : SuonaColors.muted,
                    fontWeight: waits ? FontWeight.w700 : null,
                  ),
                ),
              ),
            ],
          ),
        const SizedBox(height: 10),
        row(tr('Erkennen', 'Recognise'), ChordTask.name.statsPrefix),
        const SizedBox(height: 8),
        row(tr('Griff bauen', 'Build shape'), ChordTask.build.statsPrefix),
      ],
    );
  }
}

/// Rhythmus: Sterne pro Stufe.
class _RhythmLine extends StatelessWidget {
  const _RhythmLine({required this.profile});
  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final r = profile.rhythm;
    final parts = [
      for (var i = 0; i < RhythmLevel.all.length; i++) '${RhythmLevel.all[i].name} ${'★' * r.stars[i]}${'☆' * (3 - r.stars[i])}',
    ];
    final any = r.stars.any((s) => s > 0);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.graphic_eq_rounded, color: SuonaColors.muted),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            any
                ? '${tr('Rhythmus', 'Rhythm')}: ${parts.join(' · ')}'
                : tr('Rhythmus: noch nicht gespielt.', 'Rhythm: not played yet.'),
            style: TextStyle(color: SuonaColors.muted),
          ),
        ),
      ],
    );
  }
}

class _AdventureLine extends StatelessWidget {
  const _AdventureLine({required this.profile, required this.curriculum});
  final Profile profile;
  final Curriculum curriculum;

  @override
  Widget build(BuildContext context) {
    final p = profile, c = curriculum;
    var done = 0;
    for (var s = 0; s < Adventure.stationCount; s++) {
      if (Adventure.stationDone(p, c.id, s)) done++;
    }
    final next = done < Adventure.stationCount ? done : null;
    final waits = next != null && Adventure.lockOf(p, c, next) == StationLock.stars;
    final have = next == null || next == 0 ? 0 : Adventure.starsIn(p, c.id, next - 1);
    final need = p.difficulty.starsToAdvance;
    return Row(
      children: [
        Icon(Icons.map_rounded, color: SuonaColors.muted),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            next == null
                ? tr('Abenteuer: alle 8 Stationen geschafft!', 'Adventure: all 8 stations done!')
                : waits
                ? tr(
                    'Abenteuer: $done von 8 Stationen. „${Adventure.stationName(next)}“ geht auf bei $need Sternen in „${Adventure.stationName(next - 1)}“ (jetzt $have). Mit „Ist bei“ kannst du vorziehen.',
                    'Adventure: $done of 8 stations. “${Adventure.stationName(next)}” opens at $need stars in “${Adventure.stationName(next - 1)}” (now $have). Use “Currently at” to move ahead.',
                  )
                : tr(
                    'Abenteuer: $done von 8 Stationen, jetzt in „${Adventure.stationName(next)}“.',
                    'Adventure: $done of 8 stations, now at “${Adventure.stationName(next)}”.',
                  ),
            style: TextStyle(
              color: waits ? SuonaColors.accent : SuonaColors.muted,
              fontWeight: waits ? FontWeight.w700 : null,
            ),
          ),
        ),
      ],
    );
  }
}
