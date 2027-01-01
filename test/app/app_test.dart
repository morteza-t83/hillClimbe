import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hill_climbe/app/hill_climbe_app.dart';
import 'package:hill_climbe/game/driving_screen.dart';
import 'package:hill_climbe/main.dart' as app;
import 'package:hill_climbe/player_data/player_settings.dart';
import 'package:hill_climbe/preview/buggy_terrain_preview.dart';

void main() {
  testWidgets('startup honors the ENABLE_PREVIEW Dart define', (tester) async {
    const showPreview = bool.fromEnvironment('ENABLE_PREVIEW');
    app.main();
    await tester.pump();

    expect(
      find.byType(BuggyTerrainPreview),
      showPreview ? findsOneWidget : findsNothing,
    );
    expect(
      find.byType(HillClimbeApp),
      showPreview ? findsNothing : findsOneWidget,
    );
  });

  testWidgets('renders Persian RTL driving screen and pause controls', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const HillClimbeApp(language: GameLanguage.persian),
    );
    await tester.pump();

    final drivingContext = tester.element(find.byType(DrivingScreen));
    expect(Directionality.of(drivingContext), TextDirection.rtl);
    expect(find.text('گاز'), findsOneWidget);
    expect(find.text('ترمز'), findsOneWidget);

    await tester.tap(find.byKey(const Key('pause_button')));
    await tester.pump();

    expect(find.byKey(const Key('resume_button')), findsOneWidget);
    expect(find.text('بریم ادامه!'), findsOneWidget);

    await tester.tap(find.byKey(const Key('resume_button')));
    await tester.pump();

    expect(find.byKey(const Key('resume_button')), findsNothing);
    expect(find.byKey(const Key('gas_pedal')), findsOneWidget);
  });

  testWidgets('renders English LTR driving screen and pause controls', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const HillClimbeApp(language: GameLanguage.english),
    );
    await tester.pump();

    final drivingContext = tester.element(find.byType(DrivingScreen));
    expect(Directionality.of(drivingContext), TextDirection.ltr);
    expect(find.text('Gas'), findsOneWidget);
    expect(find.text('Brake'), findsOneWidget);

    await tester.tap(find.byKey(const Key('pause_button')));
    await tester.pump();

    expect(find.byKey(const Key('resume_button')), findsOneWidget);
    expect(find.text('Resume'), findsOneWidget);

    await tester.tap(find.byKey(const Key('resume_button')));
    await tester.pump();

    expect(find.byKey(const Key('resume_button')), findsNothing);
    expect(find.byKey(const Key('gas_pedal')), findsOneWidget);
  });
}
