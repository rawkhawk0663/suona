import 'package:flutter/foundation.dart';

import '../../core/suona_state.dart';

/// Verzögerung zwischen „Ton kommt aus dem Gerät“ und „Tipper kommt an“.
///
/// Eingestimmt (Lehrerbereich oder Rhythmus → Einstimmen) gilt der gemessene
/// Wert, sonst eine Schätzung je nach Gerät. Gespeichert nur auf diesem Gerät
/// (`einstellungen.json`, `rhythmOffsetMs`).
class RhythmOffset {
  /// Schätzung ohne Messung, in Sekunden.
  static double get estimate => switch (defaultTargetPlatform) {
    TargetPlatform.android => .09,
    TargetPlatform.iOS => .06,
    _ => .04,
  };

  /// Gültige Verzögerung in Sekunden.
  static double of(SuonaSettings s) {
    final ms = s.rhythmOffsetMs;
    return ms == null ? estimate : ms / 1000;
  }

  static bool measured(SuonaSettings s) => s.rhythmOffsetMs != null;

  /// Sinnvoller Bereich für gemessene Werte.
  static double clampMs(double ms) => ms.clamp(-40.0, 300.0);
}
