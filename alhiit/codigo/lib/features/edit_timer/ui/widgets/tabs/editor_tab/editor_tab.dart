import 'package:alhiit/core/providers/phase_colors_provider.dart';
import 'package:alhiit/core/ui/brush_icons.dart';
import 'package:flutter/material.dart';
import 'package:alhiit/core/models/interval_display_model.dart';
import 'package:alhiit/core/providers/timer_creation_provider/timer_creation_provider.dart';
import 'package:alhiit/core/utils/interval_calculation.dart';
import 'package:alhiit/features/edit_timer/ui/widgets/start_save_toggle.dart';
import 'package:alhiit/features/edit_timer/ui/widgets/tabs/editor_tab/widgets/interval_list_tile.dart';
import 'package:provider/provider.dart';

class EditorTab extends StatelessWidget {
  final bool controllersUpdated;
  final List<TextEditingController> controllers;
  final ValueChanged<StartSaveState> onEdited;
  final ValueChanged<StartSaveState> setButtonState;
  final ScrollController scrollController;

  const EditorTab({
    super.key,
    required this.controllersUpdated,
    required this.controllers,
    required this.onEdited,
    required this.setButtonState,
    required this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TimerCreationProvider>();

    return FutureBuilder<List<IntervalDisplayModel>>(
      future: controllersUpdated
          ? generateIntervalDisplaysForTimer(provider.timer,
              singleIteration: true)
          : null,
      builder: (BuildContext context,
          AsyncSnapshot<List<IntervalDisplayModel>> snapshot) {
        List<Widget> children;
        if (snapshot.hasData) {
          final items = snapshot.data!;
          final totalTiles = items.length + 1;

          return ListView.builder(
            controller: scrollController,
            itemCount: items.length + 1,
            itemBuilder: (context, index) {
              if (index == totalTiles - 1) {
                return SizedBox(height: 80);
              }

              final interval = items[index];

              // Break (or rest) between series: show "Repetir N veces".
              final endsSet = interval.endsSet;

              // Build the normal tile
              final tile = IntervalListTile(
                formFieldKey: 'activity-${interval.activeIndex - 1}',
                interval: interval,
                backgroundColor: context
                    .watch<PhaseColorsProvider>()
                    .colorOfKind(interval.kind)
                    .withAlpha(220),
                editing: true,
                nameController: interval.activeIndex != 0
                    ? controllers[interval.activeIndex - 1]
                    : null,
                onNameChanged: interval.activeIndex != 0
                    ? (newName) {
                        provider.timer.activities = controllers
                            .map((c) =>
                                c.text.trim().isEmpty ? "Trabajo" : c.text.trim())
                            .toList();

                        setButtonState(StartSaveState.save);
                      }
                    : null,
              );

              // If this interval completes the sequence, show both
              if (endsSet) {
                return Column(
                  children: [
                    tile, // original Break/Rest
                    ListTile(
                        title: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            vertical: 16.0), // top & bottom padding
                        child: Row(
                          mainAxisSize:
                              MainAxisSize.min, // keep row centered & tight
                          children: [
                            const Icon(BrushIcons.replay, size: 24),
                            const SizedBox(
                                width: 8), // spacing between icon and text
                            Text(
                              "Repetir ${provider.timer.timeSettings.restarts} veces",
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )),
                  ],
                );
              }

              return tile;
            },
          );
        } else if (snapshot.hasError) {
          children = <Widget>[
            const Icon(BrushIcons.error_outline, color: Colors.red, size: 60),
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text('Error: ${snapshot.error}'),
            ),
          ];
        } else {
          children = const <Widget>[
            SizedBox(width: 60, height: 60, child: CircularProgressIndicator()),
            Padding(
                padding: EdgeInsets.only(top: 16),
                child: Text('Generando intervalos...')),
          ];
        }
        return Center(
          child: Column(
              mainAxisAlignment: MainAxisAlignment.center, children: children),
        );
      },
    );
  }
}
