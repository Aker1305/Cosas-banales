import 'package:alhiit/core/logs/logs.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What to do with music when a workout starts.
enum MusicStartMode {
  /// Do nothing (default).
  none,

  /// Resume the last music player that was playing.
  lastPlayer,

  /// Start a specific app, e.g. Spotify.
  app,
}

/// An installed music app.
class MusicApp {
  final String package;
  final String label;

  const MusicApp({required this.package, required this.label});
}

/// The user's choice in Settings.
class MusicStartChoice {
  final MusicStartMode mode;
  final MusicApp? app;

  const MusicStartChoice(this.mode, [this.app]);

  static const MusicStartChoice none = MusicStartChoice(MusicStartMode.none);

  /// Text shown in Settings.
  String get label => switch (mode) {
        MusicStartMode.none => 'No',
        MusicStartMode.lastPlayer => 'Último reproductor usado',
        MusicStartMode.app => app?.label ?? 'No',
      };
}

/// Starts the music app chosen in Settings when a workout begins
/// (Android only, through MainActivity's "alhiit/music" channel).
class MusicPlayerService {
  static const MethodChannel _channel = MethodChannel('alhiit/music');

  static const String modeKey = 'musicStartMode';
  static const String packageKey = 'musicStartPackage';
  static const String labelKey = 'musicStartLabel';

  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Installed music apps, sorted by name. Empty on error or off Android.
  static Future<List<MusicApp>> listPlayers() async {
    if (!_isAndroid) return [];
    try {
      final result = await _channel.invokeListMethod<Map>('listPlayers') ?? [];
      return result
          .map((m) => MusicApp(
                package: m['package'].toString(),
                label: m['label'].toString(),
              ))
          .toList();
    } catch (e) {
      Log.error('could not list music apps', e);
      return [];
    }
  }

  static Future<MusicStartChoice> loadChoice() async {
    final prefs = await SharedPreferences.getInstance();
    final mode = MusicStartMode.values.firstWhere(
      (m) => m.name == prefs.getString(modeKey),
      orElse: () => MusicStartMode.none,
    );
    if (mode != MusicStartMode.app) return MusicStartChoice(mode);

    final package = prefs.getString(packageKey);
    if (package == null || package.isEmpty) return MusicStartChoice.none;
    return MusicStartChoice(
      mode,
      MusicApp(package: package, label: prefs.getString(labelKey) ?? package),
    );
  }

  static Future<void> saveChoice(MusicStartChoice choice) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(modeKey, choice.mode.name);
    if (choice.mode == MusicStartMode.app && choice.app != null) {
      await prefs.setString(packageKey, choice.app!.package);
      await prefs.setString(labelKey, choice.app!.label);
    } else {
      await prefs.remove(packageKey);
      await prefs.remove(labelKey);
    }
  }

  /// Called when a workout starts. Never throws.
  static Future<void> startIfConfigured() async => play(await loadChoice());

  /// Starts music as [choice] says (also used by "Probar" in Settings).
  /// With a specific app, it is opened for a few seconds and AlHiit comes
  /// back to the front. Never throws.
  static Future<void> play(MusicStartChoice choice) async {
    if (!_isAndroid) return;
    try {
      switch (choice.mode) {
        case MusicStartMode.none:
          return;
        case MusicStartMode.lastPlayer:
          await _channel.invokeMethod('play', {'package': null});
        case MusicStartMode.app:
          await _channel.invokeMethod('play', {'package': choice.app!.package});
      }
      Log.info('music start requested: ${choice.label}');
    } catch (e) {
      Log.error('could not start music', e);
    }
  }
}
