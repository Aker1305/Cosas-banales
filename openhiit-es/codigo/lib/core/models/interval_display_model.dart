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

  IntervalDisplayModel({
    required this.index,
    required this.activeIndex,
    required this.name,
    required this.seconds,
    this.showMinutes = false,
    this.isPart = false,
    this.endsSet = false,
  });
}
