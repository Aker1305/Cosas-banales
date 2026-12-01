// theme_provider.dart
import 'package:alhiit/core/ui/brush_icons.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Hand-lettered font for titles (bundled, Apache 2.0).
const String markerFont = 'PermanentMarker';

class ThemeProvider extends ChangeNotifier {
  static const _colorKey = 'seed_color';
  static const _themeModeKey = 'theme_mode';

  /// AlHiit red, the colour of the logo.
  static const Color defaultColor = Color(0xFFD60012);

  Color _seedColor = defaultColor;
  ThemeMode _themeMode = ThemeMode.dark;

  Color get seedColor => _seedColor;
  ThemeMode get themeMode => _themeMode;

  ThemeData get lightTheme => _build(Brightness.light);
  ThemeData get darkTheme => _build(Brightness.dark);

  ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    var scheme = ColorScheme.fromSeed(
      seedColor: _seedColor,
      brightness: brightness,
      // Keep the chosen colour vivid instead of a pastel tone of it.
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    );
    if (dark) {
      // Black background, like the logo.
      scheme = scheme.copyWith(
        surface: Colors.black,
        surfaceContainerLowest: Colors.black,
        surfaceContainerLow: const Color(0xFF0E0E0E),
        surfaceContainer: const Color(0xFF151515),
        surfaceContainerHigh: const Color(0xFF1C1C1C),
        surfaceContainerHighest: const Color(0xFF242424),
      );
    }

    final base = ThemeData(colorScheme: scheme, useMaterial3: true);
    TextStyle? marker(TextStyle? s) => s?.copyWith(fontFamily: markerFont);
    final text = base.textTheme;

    return base.copyWith(
      scaffoldBackgroundColor: scheme.surface,
      textTheme: text.copyWith(
        displayLarge: marker(text.displayLarge),
        displayMedium: marker(text.displayMedium),
        displaySmall: marker(text.displaySmall),
        headlineLarge: marker(text.headlineLarge),
        headlineMedium: marker(text.headlineMedium),
        headlineSmall: marker(text.headlineSmall),
        titleLarge: marker(text.titleLarge),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        titleTextStyle: marker(text.titleLarge)?.copyWith(
          color: scheme.onSurface,
          fontSize: 24,
        ),
      ),
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (_) => const Icon(BrushIcons.arrow_back),
        closeButtonIconBuilder: (_) => const Icon(BrushIcons.close),
      ),
    );
  }

  Future<void> loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();

    final colorValue = prefs.getInt(_colorKey);
    if (colorValue != null) _seedColor = Color(colorValue);

    final themeModeIndex = prefs.getInt(_themeModeKey);
    if (themeModeIndex != null) {
      _themeMode = ThemeMode.values[themeModeIndex];
    }

    notifyListeners();
  }

  Future<void> setSeedColor(Color color) async {
    _seedColor = color;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_colorKey, color.toARGB32());
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_themeModeKey, mode.index);
  }
}
