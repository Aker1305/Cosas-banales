import 'package:alhiit/core/providers/phase_colors_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_material_color_picker/flutter_material_color_picker.dart';
import 'package:provider/provider.dart';

/// Settings > Colores del entreno: background colour of each phase.
class PhaseColorsPage extends StatelessWidget {
  const PhaseColorsPage({super.key});

  Future<void> _pick(BuildContext context, Phase phase) async {
    final provider = context.read<PhaseColorsProvider>();
    Color picked = provider.colorOf(phase);

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(phase.label),
          content: SingleChildScrollView(
            child: MaterialColorPicker(
              allowShades: true,
              selectedColor: picked,
              onColorChange: (c) => setState(() => picked = c),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Aplicar'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) await provider.setColor(phase, picked);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.watch<PhaseColorsProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Colores del entreno'),
        actions: [
          TextButton(
            key: const Key('phase-colors-reset'),
            onPressed: colors.isDefault ? null : colors.reset,
            child: const Text('Restaurar'),
          ),
        ],
      ),
      body: ListView(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text('Color de fondo de cada fase durante el entreno. '
                'Las partes de una serie asimétrica usan el de Trabajo.'),
          ),
          for (final phase in Phase.values)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Material(
                color: colors.colorOf(phase),
                borderRadius: BorderRadius.circular(12),
                child: ListTile(
                  key: Key('phase-color-${phase.name}'),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  title: Text(
                    phase.label,
                    style: const TextStyle(color: Colors.white, fontSize: 18),
                  ),
                  trailing: const Text('Cambiar',
                      style: TextStyle(color: Colors.white70)),
                  onTap: () => _pick(context, phase),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
