import 'package:alhiit/core/ui/brush_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:alhiit/core/models/asymmetric_settings.dart';
import 'package:alhiit/core/providers/timer_creation_provider/timer_creation_provider.dart';
import 'package:alhiit/features/edit_timer/ui/widgets/start_save_toggle.dart';
import 'package:provider/provider.dart';

/// "Serie asimétrica" settings: split every work interval into parts.
class AsymmetricSection extends StatefulWidget {
  final ValueChanged<StartSaveState> onEdited;

  const AsymmetricSection({super.key, required this.onEdited});

  @override
  State<AsymmetricSection> createState() => _AsymmetricSectionState();
}

class _PartRow {
  final TextEditingController name;
  final TextEditingController seconds;

  _PartRow(String name, int seconds)
      : name = TextEditingController(text: name),
        seconds =
            TextEditingController(text: seconds > 0 ? seconds.toString() : "");

  void dispose() {
    name.dispose();
    seconds.dispose();
  }
}

class _AsymmetricSectionState extends State<AsymmetricSection> {
  bool _enabled = false;
  final List<_PartRow> _rows = [];
  final TextEditingController _pause = TextEditingController();

  @override
  void initState() {
    super.initState();
    final settings = context.read<TimerCreationProvider>().timer.asymmetric;
    _enabled = settings.enabled;
    for (final p in settings.parts) {
      _rows.add(_PartRow(p.name, p.seconds));
    }
    if (settings.pauseSeconds > 0) {
      _pause.text = settings.pauseSeconds.toString();
    }
  }

  @override
  void dispose() {
    for (final r in _rows) {
      r.dispose();
    }
    _pause.dispose();
    super.dispose();
  }

  AsymmetricSettings _current() => AsymmetricSettings(
        enabled: _enabled,
        parts: _rows
            .map((r) => AsymmetricPart(
                  name: r.name.text.trim(),
                  seconds: int.tryParse(r.seconds.text) ?? 0,
                ))
            .toList(),
        pauseSeconds: int.tryParse(_pause.text) ?? 0,
      );

  void _save() {
    context.read<TimerCreationProvider>().setAsymmetric(_current());
    widget.onEdited(StartSaveState.save);
  }

  void _toggle(bool value) {
    setState(() {
      _enabled = value;
      // Start with three empty parts the first time.
      if (value && _rows.isEmpty) {
        _rows.addAll([_PartRow("", 0), _PartRow("", 0), _PartRow("", 0)]);
      }
    });
    _save();
  }

  void _addPart() {
    setState(() => _rows.add(_PartRow("", 0)));
    _save();
  }

  void _removePart(int index) {
    setState(() => _rows.removeAt(index).dispose());
    _save();
  }

  Widget _secondsField(TextEditingController controller, Key key) {
    return SizedBox(
      width: 80,
      child: TextField(
        key: key,
        controller: controller,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        maxLength: 4,
        textAlign: TextAlign.end,
        decoration: const InputDecoration(
          counterText: "",
          suffixText: "s",
          hintText: "0",
          isDense: true,
        ),
        onChanged: (_) => setState(_save),
      ),
    );
  }

  Widget _summary(BuildContext context, int workTime) {
    final settings = _current();
    final int sum = settings.partsSeconds;
    final error = Theme.of(context).colorScheme.error;

    String text;
    bool isError = false;
    if (workTime <= 0) {
      text = "Indica primero el tiempo de trabajo.";
    } else if (sum == 0) {
      text = "Añade al menos una parte con duración.";
    } else if (sum > workTime) {
      isError = true;
      text = "Las partes suman $sum s y la tanda dura $workTime s. "
          "Quita ${sum - workTime} s para poder guardar.";
    } else {
      final int remaining = workTime - sum;
      text = "Partes: $sum s de $workTime s.";
      if (remaining > 0) {
        text += " Se añade una parte final de $remaining s.";
      }
      final int pauses =
          (settings.effectiveParts(workTime).length - 1) * settings.pauseSeconds;
      if (pauses > 0) {
        text += " Las pausas añaden $pauses s a cada tanda.";
      }
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      child: Text(
        text,
        key: const Key("asymmetric-summary"),
        style: TextStyle(color: isError ? error : null),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final workTime =
        context.watch<TimerCreationProvider>().timer.timeSettings.workTime;

    return Column(
      children: [
        SwitchListTile(
          key: const Key("asymmetric-switch"),
          secondary: const Icon(BrushIcons.stacked_bar_chart),
          title: const Text('Serie asimétrica'),
          subtitle:
              const Text('Divide cada tanda en partes de distinta duración'),
          value: _enabled,
          onChanged: _toggle,
        ),
        if (_enabled) ...[
          for (int i = 0; i < _rows.length; i++)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 8, 0),
              child: Row(
                children: [
                  SizedBox(width: 28, child: Text('${i + 1}.')),
                  Expanded(
                    child: TextField(
                      key: Key("asymmetric-part-name-$i"),
                      controller: _rows[i].name,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'Parte ${i + 1} (nombre opcional)',
                        isDense: true,
                      ),
                      onChanged: (_) => _save(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  _secondsField(
                      _rows[i].seconds, Key("asymmetric-part-seconds-$i")),
                  IconButton(
                    tooltip: 'Quitar parte',
                    icon: const Icon(BrushIcons.remove_circle_outline),
                    onPressed: () => _removePart(i),
                  ),
                ],
              ),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(left: 12),
              child: TextButton.icon(
                key: const Key("asymmetric-add-part"),
                onPressed: _addPart,
                icon: const Icon(BrushIcons.add),
                label: const Text('Añadir parte'),
              ),
            ),
          ),
          ListTile(
            title: const Text('Pausa entre partes'),
            subtitle: const Text('Opcional, 0 = seguidas. No cuenta en el total'),
            trailing:
                _secondsField(_pause, const Key("asymmetric-pause-seconds")),
          ),
          _summary(context, workTime),
        ],
      ],
    );
  }
}
