import 'dart:convert';

import 'package:background_hiit_timer/background_timer.dart';
import 'package:background_hiit_timer/background_timer_controller.dart';
import 'package:background_hiit_timer/models/interval_type.dart';
import 'package:background_hiit_timer/models/timer_state.dart';
import 'package:background_hiit_timer/utils/voice.dart';
import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:alhiit/core/models/interval_info.dart';
import 'package:alhiit/core/providers/phase_colors_provider.dart';
import 'package:provider/provider.dart';
import 'package:alhiit/core/logs/logs.dart';
import 'package:alhiit/core/models/timer_type.dart';
import 'package:alhiit/core/services/music_player_service.dart';
import 'package:alhiit/core/utils/interval_calculation.dart';
import 'package:alhiit/features/run_timer/widgets/functions/functions.dart';
import 'package:alhiit/features/run_timer/widgets/landscape_timer_view.dart';
import 'package:alhiit/features/run_timer/widgets/models/timer_list_model_animated.dart';
import 'package:alhiit/features/run_timer/widgets/models/timer_list_tile_model.dart';
import 'package:alhiit/features/run_timer/widgets/portrait_timer_view.dart';
import 'package:alhiit/features/run_timer/widgets/timer_card_animated.dart';
import 'package:alhiit/features/run_timer/widgets/timer_complete.dart';
import 'package:alhiit/features/run_timer/voice/voice_announcements.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class RunTimer extends StatefulWidget {
  final TimerType timer;
  final List<IntervalType> intervals;

  const RunTimer({
    super.key,
    required this.timer,
    required this.intervals,
  });

  @override
  RunTimerState createState() => RunTimerState();
}

class RunTimerState extends State<RunTimer> {
  final CountdownController _controller = CountdownController(autoStart: true);
  final GlobalKey<AnimatedListState> _listKey = GlobalKey<AnimatedListState>();
  bool _paused = false;
  bool _changeVolume = false;
  double _volume = .8;
  late ConfettiController _controllerCenter;
  late SharedPreferences prefs;
  late TimerListModelAnimated<TimerListTileModel> intervalTiles;
  late TimerListModelAnimated<TimerListTileModel> removedTiles;
  late List<IntervalInfo> _infos;

  @override
  void initState() {
    super.initState();
    Log.info("starting workout: ${widget.timer.name}");
    WakelockPlus.enable();
    loadPreferences();
    _infos = describeIntervals(widget.timer, widget.intervals);
    _saveVoiceAnnouncements();
    MusicPlayerService.startIfConfigured();
    _controllerCenter =
        ConfettiController(duration: const Duration(seconds: 10));
    intervalTiles = TimerListModelAnimated<TimerListTileModel>(
      listKey: _listKey,
      initialItems: listItems(widget.timer, widget.intervals),
      removedItemBuilder: _buildRemovedItem,
    );
    removedTiles = TimerListModelAnimated<TimerListTileModel>(
      listKey: _listKey,
      initialItems: [],
      removedItemBuilder: _buildRemovedItem,
    );
  }

  @override
  void dispose() {
    _controllerCenter.dispose();
    WakelockPlus.disable();
    super.dispose();
  }

  /// Stores the announcement texts for the background timer service, which
  /// speaks them (also with the screen locked).
  Future<void> _saveVoiceAnnouncements() async {
    final prefs = await SharedPreferences.getInstance();
    final texts = _buildAnnouncements()
        .map((index, text) => MapEntry(index.toString(), text));
    await prefs.setString(
      voiceAnnouncementTextsPrefKey,
      jsonEncode({'workoutId': widget.timer.id, 'texts': texts}),
    );
  }

  Map<int, String> _buildAnnouncements() {
    return buildVoiceAnnouncements(
      infos: describeIntervals(widget.timer, widget.intervals),
      totalTandas: widget.timer.activeIntervals,
      totalSets: widget.timer.timeSettings.restarts + 1,
    );
  }

  Widget _buildRemovedItem(TimerListTileModel item, BuildContext context,
      Animation<double> animation) {
    return TimerCardItemAnimated(
      animation: animation,
      item: item,
      fontColor: const Color.fromARGB(153, 255, 255, 255),
      fontWeight: FontWeight.normal,
      backgroundColor: Colors.transparent,
      sizeMultiplier: 1,
    );
  }

  Future<void> loadPreferences() async {
    prefs = await SharedPreferences.getInstance();
    setState(() {
      _volume = prefs.getDouble('volume') ?? .8;
      _changeVolume = prefs.getBool('changeVolume') ?? false;
    });
  }

  Future<void> toggleVolumeSlider() async {
    Log.debug("toggling volume slider to ${!_changeVolume}");
    setState(() {
      _changeVolume = !_changeVolume;
    });
    await prefs.setBool('changeVolume', _changeVolume);
  }

  Future<void> togglePause() async {
    Log.debug("toggling pause state to ${!_paused}");
    setState(() {
      _paused = !_paused;
    });
    _paused ? _controller.pause() : _controller.resume();
    _paused ? WakelockPlus.disable() : WakelockPlus.enable();
  }

  /// Background of the current interval, from the phase colours chosen in
  /// Settings (the interval kind, not its editable name).
  Color backgroundColor(int intervalIndex) {
    final colors = context.watch<PhaseColorsProvider>();
    if (intervalIndex < 0 || intervalIndex >= _infos.length) {
      return colors.colorOf(Phase.work);
    }
    return colors.colorOfKind(_infos[intervalIndex].kind);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      body: OrientationBuilder(
        builder: (context, orientation) {
          return Countdown(
            controller: _controller,
            intervals: widget.intervals,
            build: (_, TimerState timerState) {
              while (intervalTiles.length + timerState.currentInterval >
                  widget.intervals.length) {
                removedTiles.insert(removedTiles.length,
                    intervalTiles[0]); //add(intervalTiles[0]);
                intervalTiles.removeAt(0);
              }

              while (intervalTiles.length + timerState.currentInterval <
                  widget.intervals.length) {
                intervalTiles.insert(0, removedTiles[removedTiles.length - 1]);
                removedTiles.removeAt(removedTiles.length - 1);
              }

              Widget workoutView = orientation == Orientation.landscape
                  ? LandscapeWorkoutView(
                      timerState: timerState,
                      controller: _controller,
                      paused: _paused,
                      volume: _volume,
                      togglePause: togglePause,
                      changeVolume: _changeVolume,
                      toggleVolumeSlider: toggleVolumeSlider,
                      listKey: _listKey,
                      intervalTiles: intervalTiles,
                      showMinutes: widget.timer.showMinutes)
                  : PortraitWorkoutView(
                      timerState: timerState,
                      controller: _controller,
                      paused: _paused,
                      volume: _volume,
                      togglePause: togglePause,
                      changeVolume: _changeVolume,
                      toggleVolumeSlider: toggleVolumeSlider,
                      listKey: _listKey,
                      intervalTiles: intervalTiles,
                      showMinutes: widget.timer.showMinutes);

              return Stack(
                children: [
                  Container(
                    color: backgroundColor(timerState.currentInterval),
                    child: AnnotatedRegion<SystemUiOverlayStyle>(
                      value: SystemUiOverlayStyle.light,
                      child: SafeArea(child: workoutView),
                    ),
                  ),
                  TimerComplete(
                    controller: _controllerCenter,
                    visible: timerState.status == 'End',
                    onRestart: () => _controller.restart(),
                    timerName: widget.timer.name,
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
