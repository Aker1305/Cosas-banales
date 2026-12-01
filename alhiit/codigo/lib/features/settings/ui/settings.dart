// settings_page.dart
import 'package:alhiit/core/ui/brush_icons.dart';
import 'package:background_hiit_timer/utils/voice.dart';
import 'package:flutter/material.dart';
import 'package:flutter_material_color_picker/flutter_material_color_picker.dart';
import 'package:alhiit/core/providers/theme_provider/theme_provider.dart';
import 'package:alhiit/core/services/music_player_service.dart';
import 'package:alhiit/features/settings/ui/phase_colors_page.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:settings_ui/settings_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  void _showColorPicker(BuildContext context, Color currentColor) {
    Color pickedColor = currentColor;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Color de énfasis'),
          content: MaterialColorPicker(
            allowShades: false,
            selectedColor: pickedColor,
            onMainColorChange: (swatch) {
              setState(() => pickedColor = swatch!);
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                context.read<ThemeProvider>().setSeedColor(pickedColor);
                Navigator.of(context).pop();
              },
              child: const Text('Aplicar'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final seedColor = context.watch<ThemeProvider>().seedColor;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ajustes'),
      ),
      body: SettingsList(
        sections: [
          SettingsSection(
            title: const Text('Apariencia', style: _settingsFont),
            tiles: [
              SettingsTile(
                leading: const Icon(BrushIcons.brightness_6_outlined),
                title: const Text('Tema', style: _settingsFont),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _themeModeLabel(context.watch<ThemeProvider>().themeMode),
                      style: TextStyle(
                        fontFamily: markerFont,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(BrushIcons.chevron_right),
                  ],
                ),
                onPressed: (context) => _showThemePicker(context),
              ),
              CustomSettingsTile(
                child: _InkTile(ListTile(
                  leading: const Icon(BrushIcons.palette_outlined),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 25),
                  title: const Text('Color de énfasis'),
                  subtitle: const Text('Color principal de la app'),
                  trailing: CircleColor(
                    color: seedColor,
                    circleSize: 32,
                  ),
                  onTap: () => _showColorPicker(context, seedColor),
                )),
              ),
            ],
          ),
          SettingsSection(
            title: const Text('Entrenamiento', style: _settingsFont),
            tiles: [
              CustomSettingsTile(
                child: _InkTile(ListTile(
                  key: const Key('phaseColorsTile'),
                  leading: const Icon(BrushIcons.color_lens),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 25),
                  title: const Text('Colores del entreno'),
                  subtitle: const Text('Color de cada fase: trabajo, descansos…'),
                  trailing: const Icon(BrushIcons.chevron_right),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => const PhaseColorsPage())),
                )),
              ),
            ],
          ),
          SettingsSection(
            title: const Text('Audio', style: _settingsFont),
            tiles: [
              CustomSettingsTile(
                  child: const _InkTile(_VoiceAnnouncementsTile())),
              CustomSettingsTile(child: const _InkTile(_MusicStartTile())),
            ],
          ),
          SettingsSection(
            title: const Text('Acerca de', style: _settingsFont),
            tiles: [
              SettingsTile(
                leading: const Icon(BrushIcons.code),
                title: const Text('Basada en OpenHIIT', style: _settingsFont),
                description:
                    const Text('Licencia MIT · © Abby Mabe', style: _settingsFont),
                trailing: const Icon(BrushIcons.open_in_new),
                onPressed: (context) async {
                  final Uri url =
                      Uri.parse('https://github.com/a-mabe/OpenHIIT');
                  if (!await launchUrl(url)) {
                    throw Exception('Could not launch $url');
                  }
                },
              ),
              SettingsTile(
                leading: const Icon(BrushIcons.info_outline),
                title: const Text('Versión', style: _settingsFont),
                trailing: FutureBuilder<PackageInfo>(
                  future: PackageInfo.fromPlatform(),
                  builder: (context, snapshot) => Text(
                    snapshot.hasData
                        ? '${snapshot.data!.version} (${snapshot.data!.buildNumber})'
                        : '—',
                    style: _settingsFont,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _themeModeLabel(ThemeMode mode) => switch (mode) {
        ThemeMode.light => 'Claro',
        ThemeMode.dark => 'Oscuro',
        ThemeMode.system => 'Sistema',
      };

  void _showThemePicker(BuildContext context) {
    final current = context.read<ThemeProvider>().themeMode;

    showDialog(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Tema'),
        children: [
          RadioGroup<ThemeMode>(
            groupValue: current,
            onChanged: (ThemeMode? value) {
              if (value != null) {
                context.read<ThemeProvider>().setThemeMode(value);
                Navigator.of(context).pop();
              }
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: ThemeMode.values.map((mode) {
                return RadioListTile<ThemeMode>(
                  title: Text(_themeModeLabel(mode)),
                  value: mode,
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

/// On/off switch for spoken set/round announcements during a workout.
class _VoiceAnnouncementsTile extends StatefulWidget {
  const _VoiceAnnouncementsTile();

  @override
  State<_VoiceAnnouncementsTile> createState() =>
      _VoiceAnnouncementsTileState();
}

class _VoiceAnnouncementsTileState extends State<_VoiceAnnouncementsTile> {
  bool _enabled = true;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      if (!mounted) return;
      setState(() {
        _enabled = prefs.getBool(voiceAnnouncementsPrefKey) ?? true;
      });
    });
  }

  Future<void> _set(bool value) async {
    setState(() => _enabled = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(voiceAnnouncementsPrefKey, value);
  }

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      key: const Key('voiceAnnouncementsSwitch'),
      secondary: const Icon(BrushIcons.record_voice_over_outlined),
      contentPadding: const EdgeInsets.symmetric(horizontal: 25),
      title: const Text('Anuncios por voz'),
      subtitle: const Text('Dice en voz alta la serie y la tanda actuales'),
      value: _enabled,
      onChanged: _set,
    );
  }
}

/// Music app started together with the workout.
class _MusicStartTile extends StatefulWidget {
  const _MusicStartTile();

  @override
  State<_MusicStartTile> createState() => _MusicStartTileState();
}

class _MusicStartTileState extends State<_MusicStartTile> {
  MusicStartChoice _choice = MusicStartChoice.none;

  @override
  void initState() {
    super.initState();
    MusicPlayerService.loadChoice().then((choice) {
      if (mounted) setState(() => _choice = choice);
    });
  }

  String _key(MusicStartChoice c) =>
      c.mode == MusicStartMode.app ? 'app:${c.app?.package}' : c.mode.name;

  Future<void> _pick() async {
    final apps = await MusicPlayerService.listPlayers();
    if (!mounted) return;

    final options = <MusicStartChoice>[
      MusicStartChoice.none,
      const MusicStartChoice(MusicStartMode.lastPlayer),
      for (final app in apps) MusicStartChoice(MusicStartMode.app, app),
    ];

    final picked = await showDialog<MusicStartChoice>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Música al empezar'),
        children: [
          RadioGroup<String>(
            groupValue: _key(_choice),
            onChanged: (value) => Navigator.of(context)
                .pop(options.firstWhere((o) => _key(o) == value)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final o in options)
                  RadioListTile<String>(
                    key: Key('music-option-${_key(o)}'),
                    value: _key(o),
                    title: Text(o.mode == MusicStartMode.none
                        ? 'No iniciar música'
                        : o.label),
                  ),
                if (apps.isEmpty)
                  const Padding(
                    padding: EdgeInsets.fromLTRB(24, 8, 24, 8),
                    child: Text('No se han encontrado apps de música.'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );

    if (picked == null) return;
    await MusicPlayerService.saveChoice(picked);
    if (mounted) setState(() => _choice = picked);
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      key: const Key('musicStartTile'),
      leading: const Icon(BrushIcons.queue_music),
      contentPadding: const EdgeInsets.symmetric(horizontal: 25),
      title: const Text('Música al empezar el entreno'),
      subtitle: Text(_choice.label),
      trailing: _choice.mode == MusicStartMode.none
          ? const Icon(BrushIcons.chevron_right)
          : TextButton.icon(
              key: const Key('musicTestButton'),
              onPressed: () => MusicPlayerService.play(_choice),
              icon: const Icon(BrushIcons.play_arrow),
              label: const Text('Probar'),
            ),
      onTap: _pick,
    );
  }
}

/// Gives list tiles placed in a settings section their own Material, so the
/// tap ripple is visible over the section background.
class _InkTile extends StatelessWidget {
  final Widget child;

  const _InkTile(this.child);

  @override
  Widget build(BuildContext context) =>
      Material(type: MaterialType.transparency, child: child);
}

/// settings_ui sets its own text style without the theme font.
const TextStyle _settingsFont = TextStyle(fontFamily: markerFont);
