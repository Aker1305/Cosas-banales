import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:alhiit/core/providers/interval_provider/interval_provider.dart';
import 'package:alhiit/core/providers/phase_colors_provider.dart';
import 'package:alhiit/core/providers/timer_creation_provider/timer_creation_provider.dart';
import 'package:alhiit/core/providers/theme_provider/theme_provider.dart';
import 'package:alhiit/features/home/ui/home.dart';
import 'package:alhiit/core/providers/timer_provider/timer_provider.dart';
import 'package:alhiit/shared/globals.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (Platform.isAndroid) {
    await Permission.scheduleExactAlarm.isDenied.then((value) {
      if (value) {
        Permission.scheduleExactAlarm.request();
      }
    });
  }

  GoogleFonts.config.allowRuntimeFetching = false;

  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString('google_fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(['google_fonts'], license);
  });
  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle
        .loadString('assets/fonts/PermanentMarker-LICENSE.txt');
    yield LicenseEntryWithLineBreaks(['Permanent Marker (font)'], license);
  });

  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge, overlays: [
    SystemUiOverlay.top,
    SystemUiOverlay.bottom,
  ]);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      // Light icons: the default theme is black (screens with an AppBar
      // adjust this automatically).
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ),
  );

  final themeProvider = ThemeProvider();
  await themeProvider.loadFromPrefs();
  final phaseColors = PhaseColorsProvider();
  await phaseColors.loadFromPrefs();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: themeProvider),
        ChangeNotifierProvider.value(value: phaseColors),
      ],
      child: const WorkoutTimer(),
    ),
  );
}

class WorkoutTimer extends StatelessWidget {
  const WorkoutTimer({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
        providers: [
          ChangeNotifierProvider<IntervalProvider>(
            create: (_) => IntervalProvider(),
          ),
          ChangeNotifierProxyProvider<IntervalProvider, TimerProvider>(
            create: (_) => TimerProvider(),
            update: (_, intervalProvider, timerProvider) =>
                timerProvider!..setIntervalProvider(intervalProvider),
          ),
          ChangeNotifierProvider(create: (_) => TimerCreationProvider()),
        ],
        child: Consumer<ThemeProvider>(
          builder: (context, themeProvider, _) {
            return MaterialApp(
              title: 'AlHiit',
              debugShowCheckedModeBanner: false,
              // App UI is Spanish only; this also translates Material widgets
              // (dialogs, menus, text selection, tooltips).
              locale: const Locale('es', 'ES'),
              supportedLocales: const [Locale('es', 'ES')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              theme: themeProvider.lightTheme,
              darkTheme: themeProvider.darkTheme,
              themeMode: themeProvider.themeMode,
              navigatorKey: navigatorKey,
              scaffoldMessengerKey: scaffoldMessengerKey,
              home: const ListTimersPage(),
            );
          },
        ));
  }
}
