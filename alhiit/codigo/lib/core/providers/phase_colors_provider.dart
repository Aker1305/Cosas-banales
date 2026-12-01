import 'package:alhiit/core/models/interval_info.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A workout phase with its own background colour. Parts of an asymmetric
/// work interval use the work colour.
enum Phase {
  getReady('Preparación'),
  warmup('Calentamiento'),
  work('Trabajo'),
  partPause('Pausa entre partes'),
  rest('Descanso entre tandas'),
  setBreak('Descanso de serie'),
  cooldown('Enfriamiento');

  final String label;
  const Phase(this.label);

  static Phase of(IntervalKind kind) => switch (kind) {
        IntervalKind.getReady => Phase.getReady,
        IntervalKind.warmup => Phase.warmup,
        IntervalKind.work || IntervalKind.part => Phase.work,
        IntervalKind.partPause => Phase.partPause,
        IntervalKind.rest => Phase.rest,
        IntervalKind.setBreak => Phase.setBreak,
        IntervalKind.cooldown => Phase.cooldown,
      };
}

/// Background colours of the workout phases, editable in Settings.
class PhaseColorsProvider extends ChangeNotifier {
  /// AlHiit default palette: dark tones with white text, red for work.
  static const Map<Phase, Color> defaults = {
    Phase.getReady: Color(0xFF212121),
    Phase.warmup: Color(0xFFBF360C),
    Phase.work: Color(0xFFC62828),
    Phase.partPause: Color(0xFF5D4037),
    Phase.rest: Color(0xFF37474F),
    Phase.setBreak: Color(0xFF1565C0),
    Phase.cooldown: Color(0xFF00695C),
  };

  static String _key(Phase p) => 'phaseColor.${p.name}';

  final Map<Phase, Color> _colors = Map.of(defaults);

  Color colorOf(Phase phase) => _colors[phase]!;

  Color colorOfKind(IntervalKind kind) => colorOf(Phase.of(kind));

  bool get isDefault => Phase.values.every((p) => _colors[p] == defaults[p]);

  Future<void> loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    for (final p in Phase.values) {
      final value = prefs.getInt(_key(p));
      if (value != null) _colors[p] = Color(value);
    }
    notifyListeners();
  }

  Future<void> setColor(Phase phase, Color color) async {
    _colors[phase] = color;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_key(phase), color.toARGB32());
  }

  Future<void> reset() async {
    _colors
      ..clear()
      ..addAll(defaults);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    for (final p in Phase.values) {
      await prefs.remove(_key(p));
    }
  }
}
