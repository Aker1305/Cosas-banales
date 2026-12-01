import 'package:background_hiit_timer/models/interval_type.dart';

/// What an interval is, independent of its (user editable) name.
enum IntervalKind {
  getReady,
  warmup,

  /// A whole work interval ("tanda").
  work,

  /// One part of an asymmetric work interval.
  part,

  /// Pause between two parts of an asymmetric work interval.
  partPause,

  /// Rest between work intervals.
  rest,

  /// Break (or rest) between two series.
  setBreak,
  cooldown,
}

/// Position of an interval in the workout. Serie, tanda and part numbers
/// start at 1; 0 means "not applicable".
class IntervalInfo {
  final IntervalKind kind;
  final int serie;
  final int tanda;
  final int part;
  final int partCount;
  final String partName;
  final int seconds;

  const IntervalInfo({
    required this.kind,
    required this.seconds,
    this.serie = 0,
    this.tanda = 0,
    this.part = 0,
    this.partCount = 0,
    this.partName = "",
  });

  /// Work time: a normal work interval or a part of an asymmetric one.
  bool get isWork => kind == IntervalKind.work || kind == IntervalKind.part;
}

/// An interval for the timer service plus its description.
class PlannedInterval {
  final IntervalType interval;
  final IntervalInfo info;

  const PlannedInterval(this.interval, this.info);
}
