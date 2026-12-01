import 'package:alhiit/core/ui/brush_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:alhiit/core/utils/display_names.dart';
import 'package:alhiit/core/logs/logs.dart';
import 'package:alhiit/core/providers/timer_creation_provider/timer_creation_provider.dart';
import 'package:alhiit/core/providers/timer_provider/timer_provider.dart';
import 'package:alhiit/core/providers/timer_provider/utils/functions.dart';
import 'package:alhiit/core/utils/interval_calculation.dart';
import 'package:alhiit/features/edit_timer/ui/widgets/snackbars.dart';
import 'package:alhiit/features/edit_timer/ui/widgets/start_save_toggle.dart';
import 'package:alhiit/features/edit_timer/ui/widgets/tabs/editor_tab/editor_tab.dart';
import 'package:alhiit/features/edit_timer/ui/widgets/tabs/general_tab/general_tab.dart';
import 'package:alhiit/features/edit_timer/ui/widgets/tabs/sound_tab/sound_tab.dart';
import 'package:alhiit/features/import_export_timers/utils/functions.dart';
import 'package:alhiit/features/run_timer/workout.dart';
import 'package:provider/provider.dart';
import 'package:unit_number_input/unit_number_input.dart';

class EditTimer extends StatefulWidget {
  final bool editing;

  const EditTimer({super.key, this.editing = false});

  @override
  State<EditTimer> createState() => _EditTimerState();
}

class _EditTimerState extends State<EditTimer> with TickerProviderStateMixin {
  late TabController _tabController;
  late bool editing;

  final nameController = TextEditingController();
  final activeIntervalsController = TextEditingController();
  final restartsController = TextEditingController();
  Map<String, UnitNumberInputController> timeSettingsControllers = {};
  final List<TextEditingController> editorTabTextControllers = [];
  final formKey = GlobalKey<FormState>();

  late StartSaveState buttonState;

  final ScrollController _scrollController = ScrollController();
  bool _isExpanded = true;

  bool controllersUpdated = false;

  bool _isTablet(BuildContext context) {
    final size = MediaQuery.of(context).size;
    // A common breakpoint for tablets is 600dp
    return size.shortestSide >= 600;
  }

  @override
  void initState() {
    super.initState();
    Log.info("EditTimer screen initialized (editing: ${widget.editing})");

    editing = widget.editing;

    _tabController = TabController(length: 3, vsync: this);

    _tabController.addListener(() {
      // Only trigger when the user finishes changing tabs
      if (_tabController.indexIsChanging == false) {
        Log.debug("tab changed to index ${_tabController.index}");
        if (_tabController.index == 2) {
          _onEditorTabAccessed();
        } else {
          setState(() {
            controllersUpdated = false;
          });
        }
      }
    });

    _scrollController.addListener(() {
      if (_scrollController.position.userScrollDirection ==
          ScrollDirection.reverse) {
        if (_isExpanded) setState(() => _isExpanded = false);
      } else if (_scrollController.position.userScrollDirection ==
          ScrollDirection.forward) {
        if (!_isExpanded) setState(() => _isExpanded = true);
      }
    });

    buttonState = editing ? StartSaveState.start : StartSaveState.save;

    var timerCreationProvider = context.read<TimerCreationProvider>();
    final timer = timerCreationProvider.timer;
    final showMinutes = timer.showMinutes == 1;
    final ts = timer.timeSettings;

    nameController.text = timer.name;
    activeIntervalsController.text =
        timer.activeIntervals == 0 ? '' : timer.activeIntervals.toString();
    restartsController.text = ts.restarts == 0 ? '' : ts.restarts.toString();

    timeSettingsControllers = {
      'work': UnitNumberInputController(
        initialSeconds: ts.workTime,
        startInMinutesMode: showMinutes,
      ),
      'rest': UnitNumberInputController(
        initialSeconds: ts.restTime,
        startInMinutesMode: showMinutes,
      ),
      'get-ready': UnitNumberInputController(
        initialSeconds: ts.getReadyTime,
        startInMinutesMode: showMinutes,
      ),
      'warm-up': UnitNumberInputController(
        initialSeconds: ts.warmupTime,
        startInMinutesMode: showMinutes,
      ),
      'cool-down': UnitNumberInputController(
        initialSeconds: ts.cooldownTime,
        startInMinutesMode: showMinutes,
      ),
      'break': UnitNumberInputController(
        initialSeconds: ts.breakTime,
        startInMinutesMode: showMinutes,
      ),
    };
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scrollController.dispose();
    nameController.dispose();
    activeIntervalsController.dispose();
    restartsController.dispose();
    for (var controller in timeSettingsControllers.values) {
      controller.dispose();
    }
    for (var controller in editorTabTextControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _onEditorTabAccessed() {
    Log.info("editor tab accessed, updating text controllers");

    var timerCreationProvider = context.read<TimerCreationProvider>();
    final activities = timerCreationProvider.timer.activities;

    if (editorTabTextControllers.isEmpty) {
      // Add new controllers based on active intervals
      for (var i = 0; i < timerCreationProvider.timer.activeIntervals; i++) {
        final text = (i < activities.length && activities[i].trim().isNotEmpty)
            ? displayIntervalName(activities[i].trim())
            : 'Trabajo';

        editorTabTextControllers.add(TextEditingController(text: text));
      }
    } else if (editorTabTextControllers.length <
        timerCreationProvider.timer.activeIntervals) {
      // Add more controllers if active intervals increased
      for (var i = editorTabTextControllers.length;
          i < timerCreationProvider.timer.activeIntervals;
          i++) {
        final text = (i < activities.length && activities[i].trim().isNotEmpty)
            ? displayIntervalName(activities[i].trim())
            : 'Trabajo';

        editorTabTextControllers.add(TextEditingController(text: text));
      }
    } else if (editorTabTextControllers.length >
        timerCreationProvider.timer.activeIntervals) {
      // Remove controllers if active intervals decreased
      editorTabTextControllers
          .sublist(timerCreationProvider.timer.activeIntervals)
          .forEach((controller) => controller.dispose());
      editorTabTextControllers.removeRange(
          timerCreationProvider.timer.activeIntervals,
          editorTabTextControllers.length);
    }

    setState(() {
      controllersUpdated = true;
    });
  }

  Future<void> _handleSubmit() async {
    final isSaving = buttonState == StartSaveState.save;
    setButtonState(StartSaveState.saving);

    final timerCreation = context.read<TimerCreationProvider>();
    final timerProvider = context.read<TimerProvider>();

    final intervals = generateIntervalsFromTimer(timerCreation.timer);

    if (!mounted) return;

    if (intervals.isEmpty) {
      Log.warning('no intervals generated from timer.');
      setButtonState(StartSaveState.save);
      showErrorToast(
        context,
        'Al menos un intervalo debe durar más de 0 segundos.',
      );
      return;
    }

    if (timerCreation.timer.asymmetric
        .exceeds(timerCreation.timer.timeSettings.workTime)) {
      Log.warning('asymmetric parts exceed work time.');
      setButtonState(StartSaveState.save);
      showErrorToast(
        context,
        'Las partes de la serie asimétrica suman más que el tiempo de trabajo.',
      );
      return;
    }

    timerCreation.setTotalTime(getTotalTime(intervals));

    if (!isSaving) {
      Log.info("starting timer: ${timerCreation.timer.name}");
      setButtonState(StartSaveState.start);
      Navigator.push(context, MaterialPageRoute(builder: (_) {
        return RunTimer(
          timer: timerCreation.timer,
          intervals: intervals,
        );
      }));
      return;
    }

    // Saving flow
    if (!formKey.currentState!.validate()) {
      setButtonState(StartSaveState.save);
      return;
    }

    Log.info(
      "submitting timer: ${timerCreation.timer.name} (editing: $editing)",
    );

    if (editing) {
      await timerProvider.updateTimer(timerCreation.timer);
    } else {
      await timerProvider.pushTimer(timerCreation.timer);
      editing = true;
    }

    Log.info(
      "timer ${editing ? 'updated' : 'created'}: ${timerCreation.timer.name}",
    );
    setButtonState(StartSaveState.start);
  }

  ValueChanged<bool> get unitNumberInputState => (bool state) {
        for (var controller in timeSettingsControllers.values) {
          controller.toggleMode();
        }
      };

  ValueChanged<StartSaveState> get setButtonState => (StartSaveState state) {
        if (buttonState != state) {
          setState(() {
            buttonState = state;
          });
        }
      };

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isLandscape = constraints.maxWidth > constraints.maxHeight;
        final isTablet = _isTablet(context);

        if (isLandscape || isTablet) {
          return _buildLandscapeLayout();
        } else {
          return _buildPortraitLayout();
        }
      },
    );
  }

  Widget _buildTabView() {
    return Form(
        key: formKey,
        child: TabBarView(
          controller: _tabController,
          children: [
            GeneralTab(
              nameController: nameController,
              activeIntervalsController: activeIntervalsController,
              restartsController: restartsController,
              timeSettingsControllers: timeSettingsControllers,
              editing: editing,
              onEdited: setButtonState,
              onUnitToggle: unitNumberInputState,
              scrollController: _scrollController,
            ),
            SoundTab(
              onEdited: setButtonState,
              scrollController: _scrollController,
            ),
            EditorTab(
              controllers: editorTabTextControllers,
              onEdited: setButtonState,
              controllersUpdated: controllersUpdated,
              scrollController: _scrollController,
              setButtonState: setButtonState,
            ),
          ],
        ));
  }

  Widget _buildSubmitButton() {
    return StartSaveToggle(
        state: buttonState, onPressed: _handleSubmit, isExpanded: _isExpanded);
  }

  Widget _buildKebabMenu({bool horizontal = false}) {
    return PopupMenuButton<int>(
      icon: horizontal
          ? const Icon(BrushIcons.more_horiz)
          : const Icon(BrushIcons.more_vert),
      onSelected: (item) async {
        if (item == 0) {
          if (buttonState == StartSaveState.save) {
            showInfoToast(context, 'Guardando el temporizador antes de copiarlo...');
            await _handleSubmit();
          }

          if (!mounted) return;
          final timerCreation = context.read<TimerCreationProvider>();
          final timerProvider = context.read<TimerProvider>();

          await timerProvider.pushTimerCopy(timerCreation.timer);
          if (!mounted) return;
          Navigator.of(context).pop(); // go back after copying
        } else if (item == 1) {
          if (buttonState == StartSaveState.save) {
            showInfoToast(context, 'Guardando el temporizador antes de exportarlo...',
                margin: 100);
            await _handleSubmit();
          }

          if (mounted) {
            final timerCreation = context.read<TimerCreationProvider>();
            onExportPressed(context, [timerCreation.timer]);
          }
        } else if (item == 2) {
          final confirm = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('¿Eliminar temporizador?'),
              content: Text(
                  '¿Seguro que quieres eliminar ${context.read<TimerCreationProvider>().timer.name}? Esta acción no se puede deshacer.'),
              actions: [
                TextButton(
                  onPressed: () {
                    Log.info("delete timer cancelled by user");
                    Navigator.of(ctx).pop(false);
                  },
                  child: const Text('Cancelar'),
                ),
                TextButton(
                  onPressed: () {
                    Log.info("user confirmed timer deletion");
                    Navigator.of(ctx).pop(true);
                  },
                  child: const Text(
                    'Eliminar',
                    style: TextStyle(color: Colors.red),
                  ),
                ),
              ],
            ),
          );

          if (confirm == true && mounted) {
            final timerCreation = context.read<TimerCreationProvider>();
            final timerProvider = context.read<TimerProvider>();

            await timerProvider.deleteTimer(timerCreation.timer);

            if (!mounted) return;
            Navigator.of(context).pop(); // go back after deletion
          }
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<int>(
          value: 0,
          child: Row(
            children: const [
              Icon(BrushIcons.content_copy),
              SizedBox(width: 8),
              Text('Copiar'),
            ],
          ),
        ),
        PopupMenuItem<int>(
          value: 1,
          child: Row(
            children: const [
              Icon(BrushIcons.share),
              SizedBox(width: 8),
              Text('Exportar'),
            ],
          ),
        ),
        PopupMenuItem<int>(
          value: 2,
          child: Row(
            children: const [
              Icon(BrushIcons.delete),
              SizedBox(width: 8),
              Text('Eliminar'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPortraitLayout() {
    return Scaffold(
      appBar: AppBar(
        actions: [_buildKebabMenu()],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(
                key: Key('general-tab'),
                icon: Icon(
                  BrushIcons.timer,
                )),
            Tab(
                key: Key('sound-tab'),
                icon: Icon(
                  BrushIcons.music_note,
                )),
            Tab(
                key: Key('edit-tab'),
                icon: Icon(
                  BrushIcons.fitness_center,
                )),
          ],
        ),
      ),
      floatingActionButton: _buildSubmitButton(),
      body: _buildTabView(),
    );
  }

  Widget _buildLandscapeLayout() {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        toolbarHeight: 1.0,
      ),
      body: Row(
        children: [
          NavigationRail(
            leading: IconButton(
              icon: const Icon(BrushIcons.arrow_back),
              onPressed: () {
                Navigator.of(context).maybePop();
              },
            ),
            selectedIndex: _tabController.index,
            onDestinationSelected: (i) =>
                setState(() => _tabController.index = i),
            minWidth: 100,
            labelType: NavigationRailLabelType.all,
            destinations: const [
              NavigationRailDestination(
                  icon: Icon(BrushIcons.timer), label: Text('General')),
              NavigationRailDestination(
                  icon: Icon(BrushIcons.music_note), label: Text('Sonidos')),
              NavigationRailDestination(
                  icon: Icon(BrushIcons.fitness_center), label: Text('Intervalos')),
            ],
            trailing: _buildKebabMenu(horizontal: true),
          ),
          Expanded(child: _buildTabView()),
        ],
      ),
      floatingActionButton: _buildSubmitButton(),
    );
  }
}
