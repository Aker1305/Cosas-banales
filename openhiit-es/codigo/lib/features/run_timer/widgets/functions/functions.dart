import 'package:background_hiit_timer/models/interval_type.dart';
import 'package:openhiit/core/models/timer_type.dart';
import 'package:openhiit/core/utils/interval_calculation.dart';
import 'package:openhiit/features/run_timer/widgets/models/timer_list_tile_model.dart';

/// Builds the rows of the run screen list, one per interval in [intervals].
///
/// Work intervals (and parts of asymmetric ones) show their work interval
/// number ("tanda"); other intervals show none.
List<TimerListTileModel> listItems(
    TimerType timer, List<IntervalType> intervals) {
  final infos = describeIntervals(timer, intervals);

  return [
    for (int i = 0; i < intervals.length; i++)
      TimerListTileModel(
        action: intervals[i].name,
        showMinutes: timer.showMinutes,
        interval: infos[i].isWork ? infos[i].tanda : 0,
        total: timer.activeIntervals,
        seconds: intervals[i].time,
        part: infos[i].part,
        partCount: infos[i].partCount,
      ),
  ];
}
