import 'package:alhiit/core/models/interval_info.dart';
import 'package:alhiit/core/providers/phase_colors_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('every interval kind has a phase; parts use the work colour', () {
    for (final kind in IntervalKind.values) {
      expect(Phase.of(kind), isA<Phase>());
    }
    expect(Phase.of(IntervalKind.part), Phase.work);
    final p = PhaseColorsProvider();
    expect(p.colorOfKind(IntervalKind.part), p.colorOf(Phase.work));
  });

  test('custom colours are saved, reloaded and reset', () async {
    final p = PhaseColorsProvider();
    expect(p.isDefault, true);
    await p.setColor(Phase.rest, const Color(0xFF00FF00));

    final reloaded = PhaseColorsProvider();
    await reloaded.loadFromPrefs();
    expect(reloaded.colorOf(Phase.rest), const Color(0xFF00FF00));
    expect(reloaded.colorOf(Phase.work), PhaseColorsProvider.defaults[Phase.work]);
    expect(reloaded.isDefault, false);

    await reloaded.reset();
    final again = PhaseColorsProvider();
    await again.loadFromPrefs();
    expect(again.isDefault, true);
  });
}
