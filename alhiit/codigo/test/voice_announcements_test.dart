import 'package:flutter_test/flutter_test.dart';
import 'package:openhiit/core/models/asymmetric_settings.dart';
import 'package:openhiit/core/models/interval_info.dart';
import 'package:openhiit/core/models/timer_sound_settings.dart';
import 'package:openhiit/core/models/timer_time_settings.dart';
import 'package:openhiit/core/models/timer_type.dart';
import 'package:openhiit/core/utils/interval_calculation.dart';
import 'package:openhiit/features/run_timer/voice/voice_announcements.dart';

TimerType _timer({
  required int activeIntervals,
  required int restarts,
  int workTime = 20,
  int breakTime = 0,
  int warmupTime = 0,
  int cooldownTime = 0,
  int getReadyTime = 10,
  AsymmetricSettings asymmetric = AsymmetricSettings.disabled,
}) {
  final time = TimerTimeSettings.empty()
    ..workTime = workTime
    ..restTime = 10
    ..breakTime = breakTime
    ..warmupTime = warmupTime
    ..cooldownTime = cooldownTime
    ..getReadyTime = getReadyTime
    ..restarts = restarts;
  return TimerType(
    id: 't',
    name: 'test',
    timerIndex: 0,
    timeSettings: time,
    soundSettings: TimerSoundSettings.empty(),
    activeIntervals: activeIntervals,
    asymmetric: asymmetric,
  );
}

Map<int, String> _build(TimerType t) => buildVoiceAnnouncements(
      infos: generateIntervalPlan(t).map((p) => p.info).toList(),
      totalTandas: t.activeIntervals,
      totalSets: t.timeSettings.restarts + 1,
    );

/// `"<interval name>: <spoken text>"` for every announced interval.
List<String> _spoken(TimerType t) {
  final intervals = generateIntervalsFromTimer(t);
  final a = _build(t);
  return [
    for (int i = 0; i < intervals.length; i++)
      if (a.containsKey(i)) '${intervals[i].name}: ${a[i]}'
  ];
}

const _asym302010 = AsymmetricSettings(
  enabled: true,
  parts: [
    AsymmetricPart(name: 'Sprint', seconds: 30),
    AsymmetricPart(name: '', seconds: 20),
    AsymmetricPart(name: 'Suave', seconds: 10),
  ],
);

void main() {
  group('normal timers', () {
    test('announces serie and tanda on each work interval', () {
      final t = _timer(activeIntervals: 3, restarts: 1, breakTime: 30);
      expect(_spoken(t), [
        'Work: Serie 1 de 2. Tanda 1 de 3.',
        'Work: Serie 1 de 2. Tanda 2 de 3.',
        'Work: Serie 1 de 2. Tanda 3 de 3.',
        'Break: Descanso. Siguiente: serie 2 de 2.',
        'Work: Serie 2 de 2. Tanda 1 de 3.',
        'Work: Serie 2 de 2. Tanda 2 de 3.',
        'Work: Serie 2 de 2. Tanda 3 de 3.',
        'Break: Descanso final.',
      ]);
    });

    test('warmup, rest, cooldown and get ready are not announced', () {
      final t = _timer(
          activeIntervals: 2, restarts: 0, warmupTime: 30, cooldownTime: 30);
      expect(_build(t).values.toList(), ['Tanda 1 de 2.', 'Tanda 2 de 2.']);
    });

    test('custom activity names are announced as work, even "Rest"', () {
      final t = _timer(activeIntervals: 2, restarts: 1)
        ..activities = ['Burpees', 'Rest'];
      expect(_build(t).values.toList(), [
        'Serie 1 de 2. Tanda 1 de 2.',
        'Serie 1 de 2. Tanda 2 de 2.',
        'Descanso. Siguiente: serie 2 de 2.',
        'Serie 2 de 2. Tanda 1 de 2.',
        'Serie 2 de 2. Tanda 2 de 2.',
      ]);
    });

    test('intervals are unchanged when asymmetric mode is off', () {
      final off = _timer(
          activeIntervals: 2,
          restarts: 1,
          workTime: 60,
          asymmetric: _asym302010.copyWith(enabled: false));
      final names = generateIntervalsFromTimer(off).map((i) => i.name);
      expect(names, [
        'Get Ready', 'Work', 'Rest', 'Work', 'Rest', 'Work', 'Rest', 'Work'
      ]);
    });
  });

  group('asymmetric timers', () {
    test('tandas back to back, rest after every serie, repeated', () {
      // 3 asymmetric tandas, no rest between them, 30 s rest, 2 repeats.
      final t = _timer(
        activeIntervals: 3,
        restarts: 2,
        workTime: 60,
        breakTime: 30,
        getReadyTime: 0,
        asymmetric: _asym302010,
      )..timeSettings.restTime = 0;
      final seq = generateIntervalPlan(t)
          .map((p) => p.info.kind == IntervalKind.part
              ? '${p.info.tanda}.${p.info.part}'
              : '${p.info.kind.name}(${p.interval.time})')
          .join(' ');
      const block = '1.1 1.2 1.3 2.1 2.2 2.3 3.1 3.2 3.3 setBreak(30)';
      expect(seq, '$block $block $block');
      expect(_build(t).values.where((v) => v.startsWith('Descanso')).toList(), [
        'Descanso. Siguiente: serie 2 de 3.',
        'Descanso. Siguiente: serie 3 de 3.',
        'Descanso final.',
      ]);
    });

    test('rest between tandas is kept when set', () {
      final t = _timer(
          activeIntervals: 2, restarts: 0, workTime: 60, getReadyTime: 0,
          asymmetric: _asym302010);
      final kinds = generateIntervalPlan(t).map((p) => p.info.kind.name);
      expect(kinds, ['part', 'part', 'part', 'rest', 'part', 'part', 'part']);
    });

    test('splits each tanda into parts with pauses, remainder at the end', () {
      final t = _timer(
        activeIntervals: 2,
        restarts: 0,
        workTime: 60,
        asymmetric: const AsymmetricSettings(
          enabled: true,
          parts: [
            AsymmetricPart(name: 'Sprint', seconds: 30),
            AsymmetricPart(seconds: 20),
          ],
          pauseSeconds: 5,
        ),
      );
      final plan = generateIntervalPlan(t);
      expect(
          plan.map((p) => '${p.interval.name} ${p.interval.time}').toList(), [
        'Get Ready 10',
        'Sprint 30',
        'Pause 5',
        'Parte 2 20',
        'Pause 5',
        'Parte 3 10', // automatic remainder: 60 - 50
        'Rest 10',
        'Sprint 30',
        'Pause 5',
        'Parte 2 20',
        'Pause 5',
        'Parte 3 10',
      ]);
      final parts = plan.where((p) => p.info.kind == IntervalKind.part);
      expect(parts.every((p) => p.info.partCount == 3), true);
      expect(parts.map((p) => p.info.tanda).toList(), [1, 1, 1, 2, 2, 2]);
    });

    test('exact parts add no remainder and no pause when pause is 0', () {
      final t = _timer(
          activeIntervals: 1, restarts: 0, workTime: 60, asymmetric: _asym302010);
      expect(generateIntervalsFromTimer(t).map((i) => i.name).toList(),
          ['Get Ready', 'Sprint', 'Parte 2', 'Suave']);
    });

    test('voice: serie/tanda on the first part, then name and duration', () {
      final t = _timer(
          activeIntervals: 2,
          restarts: 1,
          workTime: 60,
          breakTime: 30,
          asymmetric: _asym302010);
      expect(_spoken(t).take(7).toList(), [
        'Sprint: Serie 1 de 2. Tanda 1 de 2. Sprint, 30 segundos.',
        'Parte 2: Parte 2 de 3, 20 segundos.',
        'Suave: Suave, 10 segundos.',
        'Sprint: Serie 1 de 2. Tanda 2 de 2. Sprint, 30 segundos.',
        'Parte 2: Parte 2 de 3, 20 segundos.',
        'Suave: Suave, 10 segundos.',
        'Break: Descanso. Siguiente: serie 2 de 2.',
      ]);
    });

    test('exercise names are kept in part names', () {
      final t = _timer(
          activeIntervals: 1, restarts: 0, workTime: 60, asymmetric: _asym302010)
        ..activities = ['Burpees'];
      expect(generateIntervalsFromTimer(t).skip(1).map((i) => i.name).toList(),
          ['Burpees · Sprint', 'Burpees · Parte 2', 'Burpees · Suave']);
    });

    test('exceeds() detects parts longer than the work time', () {
      expect(_asym302010.exceeds(60), false);
      expect(_asym302010.exceeds(59), true);
      expect(_asym302010.copyWith(enabled: false).exceeds(10), false);
    });

    test('settings survive database map and export JSON round trips', () {
      final t = _timer(
          activeIntervals: 2,
          restarts: 0,
          workTime: 60,
          asymmetric: _asym302010.copyWith(pauseSeconds: 3));

      final fromMap = TimerType.fromMap(t.toMap()).asymmetric;
      final fromJson = TimerType.fromJson(t.toJson()).asymmetric;
      for (final a in [fromMap, fromJson]) {
        expect(a.enabled, true);
        expect(a.pauseSeconds, 3);
        expect(a.parts.map((p) => '${p.name}:${p.seconds}').toList(),
            ['Sprint:30', ':20', 'Suave:10']);
      }
    });

    test('old timers without the setting load as disabled', () {
      final map = _timer(activeIntervals: 1, restarts: 0).toMap()
        ..remove('asymmetric');
      expect(TimerType.fromMap(map).asymmetric.enabled, false);
      final json = _timer(activeIntervals: 1, restarts: 0).toJson()
        ..remove('asymmetric');
      expect(TimerType.fromJson(json).asymmetric.enabled, false);
    });
  });

  test('spokenDuration', () {
    expect(spokenDuration(1), '1 segundo');
    expect(spokenDuration(30), '30 segundos');
    expect(spokenDuration(60), '1 minuto');
    expect(spokenDuration(90), '1 minuto y 30 segundos');
    expect(spokenDuration(121), '2 minutos y 1 segundo');
  });

  test('workAnnouncement short forms', () {
    expect(workAnnouncement(serie: 2, totalSets: 4, tanda: 1, totalTandas: 1),
        'Serie 2 de 4.');
    expect(workAnnouncement(serie: 1, totalSets: 1, tanda: 1, totalTandas: 1),
        'Adelante.');
  });
}
