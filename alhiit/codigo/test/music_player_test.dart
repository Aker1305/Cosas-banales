import 'package:alhiit/core/services/music_player_service.dart';
import 'package:alhiit/features/settings/ui/settings.dart';
import 'package:alhiit/core/providers/theme_provider/theme_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('alhiit/music');
  late List<MethodCall> calls;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    SharedPreferences.setMockInitialValues({});
    calls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'listPlayers') {
        return [
          {'package': 'com.spotify.music', 'label': 'Spotify'},
          {'package': 'org.videolan.vlc', 'label': 'VLC'},
        ];
      }
      return null;
    });
  });

  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('default: no music is started', () async {
    await MusicPlayerService.startIfConfigured();
    expect(calls, isEmpty);
  });

  test('chosen app: play is sent to that package', () async {
    await MusicPlayerService.saveChoice(const MusicStartChoice(
        MusicStartMode.app,
        MusicApp(package: 'com.spotify.music', label: 'Spotify')));
    expect((await MusicPlayerService.loadChoice()).label, 'Spotify');

    await MusicPlayerService.startIfConfigured();
    expect(calls.single.method, 'play');
    expect(calls.single.arguments, {'package': 'com.spotify.music'});
  });

  test('last player: system play without package', () async {
    await MusicPlayerService.saveChoice(
        const MusicStartChoice(MusicStartMode.lastPlayer));
    await MusicPlayerService.startIfConfigured();
    expect(calls.single.arguments, {'package': null});
  });

  test('channel errors never break the workout', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            channel, (call) async => throw PlatformException(code: 'x'));
    await MusicPlayerService.saveChoice(
        const MusicStartChoice(MusicStartMode.lastPlayer));
    await MusicPlayerService.startIfConfigured();
    expect(await MusicPlayerService.listPlayers(), isEmpty);
  });

  testWidgets('settings: pick Spotify from the list', (tester) async {
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: const MaterialApp(home: SettingsPage()),
    ));
    await tester.pumpAndSettle();

    final tile = find.byKey(const Key('musicStartTile'));
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    expect(find.descendant(of: tile, matching: find.text('No')), findsOneWidget);

    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.text('No iniciar música'), findsOneWidget);
    expect(find.text('Último reproductor usado'), findsOneWidget);
    expect(find.text('VLC'), findsOneWidget);

    await tester.tap(find.byKey(const Key('music-option-app:com.spotify.music')));
    await tester.pumpAndSettle();
    expect(find.descendant(of: tile, matching: find.text('Spotify')),
        findsOneWidget);
    expect((await MusicPlayerService.loadChoice()).app?.package,
        'com.spotify.music');
    debugDefaultTargetPlatformOverride = null;
  });
}
