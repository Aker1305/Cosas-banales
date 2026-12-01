import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openhiit/core/providers/timer_creation_provider/timer_creation_provider.dart';
import 'package:openhiit/features/edit_timer/ui/widgets/tabs/general_tab/asymmetric_section.dart';
import 'package:provider/provider.dart';

void main() {
  Future<TimerCreationProvider> pump(WidgetTester tester, int workTime) async {
    final provider = TimerCreationProvider()..clear();
    provider.setTimerTimeSettingPart(workTime: workTime);
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: provider,
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: AsymmetricSection(onEdited: (_) {}),
          ),
        ),
      ),
    ));
    return provider;
  }

  String summary(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('asymmetric-summary'))).data!;

  testWidgets('off by default; enabling shows three parts', (tester) async {
    final provider = await pump(tester, 60);
    expect(provider.timer.asymmetric.enabled, false);
    expect(find.byKey(const Key('asymmetric-part-seconds-0')), findsNothing);

    await tester.tap(find.byKey(const Key('asymmetric-switch')));
    await tester.pumpAndSettle();
    expect(provider.timer.asymmetric.enabled, true);
    expect(find.byKey(const Key('asymmetric-part-seconds-2')), findsOneWidget);
  });

  testWidgets('parts, remainder and pause are stored and summarised',
      (tester) async {
    final provider = await pump(tester, 60);
    await tester.tap(find.byKey(const Key('asymmetric-switch')));
    await tester.pumpAndSettle();

    await tester.enterText(
        find.byKey(const Key('asymmetric-part-name-0')), 'Sprint');
    await tester.enterText(
        find.byKey(const Key('asymmetric-part-seconds-0')), '30');
    await tester.enterText(
        find.byKey(const Key('asymmetric-part-seconds-1')), '20');
    await tester.enterText(
        find.byKey(const Key('asymmetric-pause-seconds')), '5');
    await tester.pump();

    final a = provider.timer.asymmetric;
    expect(a.parts.map((p) => '${p.name}:${p.seconds}').toList(),
        ['Sprint:30', ':20', ':0']);
    expect(a.pauseSeconds, 5);
    expect(summary(tester),
        'Partes: 50 s de 60 s. Se añade una parte final de 10 s. '
        'Las pausas añaden 10 s a cada tanda.');

    await tester.enterText(
        find.byKey(const Key('asymmetric-part-seconds-2')), '15');
    await tester.pump();
    expect(summary(tester),
        'Las partes suman 65 s y la tanda dura 60 s. Quita 5 s para poder guardar.');
    expect(provider.timer.asymmetric.exceeds(60), true);
  });

  testWidgets('add and remove parts', (tester) async {
    final provider = await pump(tester, 60);
    await tester.tap(find.byKey(const Key('asymmetric-switch')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('asymmetric-add-part')));
    await tester.pumpAndSettle();
    expect(provider.timer.asymmetric.parts.length, 4);
    await tester.tap(find.byTooltip('Quitar parte').first);
    await tester.pumpAndSettle();
    expect(provider.timer.asymmetric.parts.length, 3);
  });
}
