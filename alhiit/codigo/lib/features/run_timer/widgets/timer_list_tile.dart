import 'package:alhiit/core/ui/brush_icons.dart';
import 'package:flutter/material.dart';
import 'package:alhiit/core/models/timer_type.dart';

class TimerListTile extends StatefulWidget {
  final TimerType timer;

  final Function? onTap;

  final int index;

  const TimerListTile({
    super.key,
    required this.timer,
    required this.onTap,
    required this.index,
  });

  @override
  TimerListTileState createState() => TimerListTileState();
}

class TimerListTileState extends State<TimerListTile>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  String timeString(int showMinutes, int seconds) {
    if (showMinutes == 1) {
      int secondsRemainder = seconds % 60;
      int minutes = ((seconds - secondsRemainder) / 60).round();

      if (minutes == 0) {
        return "${seconds.toString()} seconds";
      }

      String secondsString = secondsRemainder.toString();
      if (secondsRemainder < 10) {
        secondsString = "0$secondsRemainder";
      }

      return "$minutes:$secondsString";
    } else {
      return "${seconds.toString()} seconds";
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
        key: Key('$widget.index'),
        color: Color(widget.timer.color),
        child: ListTile(
          title: Text(widget.timer.name),
          titleTextStyle: const TextStyle(
            fontSize: 20,
          ),
          subtitle: Text(
              '''${widget.timer.activities.isNotEmpty ? 'Ejercicios - ${widget.timer.activeIntervals}' : 'Intervalos - ${widget.timer.activeIntervals}'}
Tiempo de ejercicio - ${timeString(widget.timer.showMinutes, widget.timer.timeSettings.workTime)}
Descanso entre tandas - ${timeString(widget.timer.showMinutes, widget.timer.timeSettings.restTime)}
Total - ${(widget.timer.totalTime / 60).round()} minutos'''),
          subtitleTextStyle: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
          minVerticalPadding: 15.0,
          onTap: () {
            widget.onTap!();
          },
          trailing: ReorderableDragStartListener(
            index: widget.index,
            child: const Icon(BrushIcons.drag_handle),
          ),
        ));
  }
}
