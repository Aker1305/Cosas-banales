import 'package:background_hiit_timer/models/interval_type.dart';
import 'package:openhiit/core/models/interval_display_model.dart';
import 'package:openhiit/core/models/interval_info.dart';
import 'package:openhiit/core/models/timer_type.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

/// Internal name of the pause between parts of an asymmetric work interval.
/// Like "Rest" or "Break" it is a key, shown in Spanish via
/// displayIntervalName().
const String partPauseIntervalName = "Pause";

/// Default (untranslated) names of a work interval without exercise name.
const List<String> _defaultWorkNames = ["", "work", "trabajo"];

/// Builds every interval of [timer] in order, each with its description.
List<PlannedInterval> generateIntervalPlan(TimerType timer,
    {bool singleIteration = false}) {
  final List<PlannedInterval> plan = [];
  int idx = 0;
  final sounds = timer.soundSettings;
  final times = timer.timeSettings;

  void add(IntervalInfo info,
      {required String name,
      required String startSound,
      String countdownSound = "",
      String halfwaySound = ""}) {
    if (info.seconds <= 0) return;
    plan.add(PlannedInterval(
      IntervalType(
        id: Uuid().v4(),
        workoutId: timer.id,
        time: info.seconds,
        name: name,
        color: timer.color,
        intervalIndex: idx++,
        startSound: startSound,
        countdownSound: countdownSound,
        halfwaySound: halfwaySound,
        endSound: "",
      ),
      info,
    ));
  }

  add(IntervalInfo(kind: IntervalKind.getReady, seconds: times.getReadyTime),
      name: "Get Ready", startSound: "", countdownSound: sounds.countdownSound);

  add(IntervalInfo(kind: IntervalKind.warmup, seconds: times.warmupTime),
      name: "Warmup",
      startSound: sounds.workSound,
      countdownSound: sounds.countdownSound);

  if (times.warmupTime > 0) {
    add(IntervalInfo(kind: IntervalKind.rest, seconds: times.restTime),
        name: "Rest",
        startSound: sounds.restSound,
        countdownSound: sounds.countdownSound);
  }

  final int iterations =
      (times.restarts > 0 && !singleIteration) ? times.restarts + 1 : 1;
  final asym = timer.asymmetric;
  final parts =
      asym.isActive ? asym.effectiveParts(times.workTime) : const [];

  for (int iteration = 0; iteration < iterations; iteration++) {
    final int serie = iteration + 1;
    for (int i = 0; i < timer.activeIntervals; i++) {
      final int tanda = i + 1;
      final String activity =
          timer.activities.isEmpty || i >= timer.activities.length
              ? "Work"
              : timer.activities[i];

      if (parts.isEmpty) {
        add(
            IntervalInfo(
                kind: IntervalKind.work,
                seconds: times.workTime,
                serie: serie,
                tanda: tanda),
            name: activity,
            startSound: sounds.workSound,
            countdownSound: sounds.countdownSound,
            halfwaySound: sounds.halfwaySound);
      } else {
        for (int k = 0; k < parts.length; k++) {
          if (k > 0) {
            add(
                IntervalInfo(
                    kind: IntervalKind.partPause,
                    seconds: asym.pauseSeconds,
                    serie: serie,
                    tanda: tanda),
                name: partPauseIntervalName,
                startSound: sounds.restSound,
                countdownSound: sounds.countdownSound);
          }
          final String partLabel = parts[k].name.trim().isNotEmpty
              ? parts[k].name.trim()
              : "Parte ${k + 1}";
          final bool defaultActivity =
              _defaultWorkNames.contains(activity.trim().toLowerCase());
          add(
              IntervalInfo(
                  kind: IntervalKind.part,
                  seconds: parts[k].seconds,
                  serie: serie,
                  tanda: tanda,
                  part: k + 1,
                  partCount: parts.length,
                  partName: parts[k].name.trim()),
              name: defaultActivity ? partLabel : "$activity · $partLabel",
              startSound: sounds.workSound,
              countdownSound: sounds.countdownSound);
        }
      }

      if (i < timer.activeIntervals - 1) {
        add(
            IntervalInfo(
                kind: IntervalKind.rest,
                seconds: times.restTime,
                serie: serie,
                tanda: tanda),
            name: "Rest",
            startSound: sounds.restSound,
            countdownSound: sounds.countdownSound);
      }
    }

    // Rest after the serie. With "descanso tras cada serie" (breakTime) it
    // comes after every serie, the last one included. Without it, series
    // are separated by the normal rest, as in the original app.
    if (times.breakTime > 0) {
      add(
          IntervalInfo(
              kind: IntervalKind.setBreak,
              seconds: times.breakTime,
              serie: serie),
          name: "Break",
          startSound: sounds.breakSound,
          countdownSound: sounds.countdownSound);
    } else if (iteration < times.restarts) {
      add(
          IntervalInfo(
              kind: IntervalKind.setBreak,
              seconds: times.restTime,
              serie: serie),
          name: "Rest",
          startSound: sounds.restSound,
          countdownSound: sounds.countdownSound);
    }
  }

  add(IntervalInfo(kind: IntervalKind.cooldown, seconds: times.cooldownTime),
      name: "Cooldown",
      startSound: sounds.restSound,
      countdownSound: sounds.countdownSound);

  if (plan.isNotEmpty) {
    plan.last.interval.endSound = sounds.endSound;
  }

  return plan;
}

List<IntervalType> generateIntervalsFromTimer(TimerType timer,
    {bool singleIteration = false}) {
  return generateIntervalPlan(timer, singleIteration: singleIteration)
      .map((p) => p.interval)
      .toList();
}

/// Descriptions for [intervals], which must come from
/// generateIntervalsFromTimer([timer]). If they do not match (should not
/// happen), falls back to guessing from the interval names.
List<IntervalInfo> describeIntervals(
    TimerType timer, List<IntervalType> intervals) {
  final plan = generateIntervalPlan(timer);
  if (plan.length == intervals.length) {
    return plan.map((p) => p.info).toList();
  }

  const nonWork = ["rest", "get ready", "warmup", "cooldown", "break", "pause"];
  final perSet = timer.activeIntervals > 0 ? timer.activeIntervals : 1;
  int workCount = 0;
  return intervals.map((interval) {
    if (nonWork.contains(interval.name.toLowerCase())) {
      return IntervalInfo(kind: IntervalKind.rest, seconds: interval.time);
    }
    final info = IntervalInfo(
      kind: IntervalKind.work,
      seconds: interval.time,
      serie: workCount ~/ perSet + 1,
      tanda: workCount % perSet + 1,
    );
    workCount++;
    return info;
  }).toList();
}

Future<List<IntervalDisplayModel>> generateIntervalDisplaysForTimer(
    TimerType timer,
    {bool singleIteration = false}) async {
  final plan = generateIntervalPlan(timer, singleIteration: singleIteration);
  final List<IntervalDisplayModel> items = [];
  final bool showMinutes = timer.showMinutes == 1;

  for (final p in plan) {
    final info = p.info;

    // Asymmetric work interval: one editable header (exercise name, total
    // time) before its parts.
    if (info.kind == IntervalKind.part && info.part == 1) {
      items.add(IntervalDisplayModel(
        index: -1,
        activeIndex: info.tanda,
        name: timer.activities.isEmpty ||
                info.tanda > timer.activities.length
            ? "Work"
            : timer.activities[info.tanda - 1],
        seconds: timer.timeSettings.workTime,
        showMinutes: showMinutes,
      ));
    }

    final bool isPart =
        info.kind == IntervalKind.part || info.kind == IntervalKind.partPause;
    items.add(IntervalDisplayModel(
      index: p.interval.intervalIndex,
      activeIndex: info.kind == IntervalKind.work ? info.tanda : 0,
      name: info.kind == IntervalKind.part
          ? (info.partName.isNotEmpty ? info.partName : "Parte ${info.part}")
          : p.interval.name,
      seconds: p.interval.time,
      showMinutes: showMinutes,
      isPart: isPart,
      endsSet: info.kind == IntervalKind.setBreak && timer.timeSettings.restarts > 0,
    ));
  }
  return items;
}

Color getIntervalColor(String name) {
  switch (name.toLowerCase()) {
    case 'rest':
      return Colors.red;
    case 'get ready':
      return Colors.black;
    case 'warmup':
      return Colors.orange;
    case 'cooldown':
      return Colors.blue;
    case 'break':
      return Colors.teal;
    case 'pause':
      return Colors.deepOrange;
    default:
      return Colors.green; // fallback color
  }
}
