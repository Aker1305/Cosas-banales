import 'package:alhiit/core/models/interval_info.dart';

class IntervalDisplayModel {
  final int index;

  /// Work interval number (tanda) when the name is editable, otherwise 0.
  final int activeIndex;
  final String name;
  final int seconds;
  final bool showMinutes;

  /// Part (or pause between parts) of an asymmetric work interval.
  final bool isPart;

  /// Last interval of a serie (break or rest between series).
  final bool endsSet;

  /// What the interval is (for its colour).
  final IntervalKind kind;

  IntervalDisplayModel({
    required this.index,
    required this.activeIndex,
    required this.name,
    required this.seconds,
    this.showMinutes = false,
    this.isPart = false,
    this.endsSet = false,
    this.kind = IntervalKind.work,
  });
}
