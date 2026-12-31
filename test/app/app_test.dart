import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hill_climbe/app/hill_climbe_app.dart';
import 'package:hill_climbe/main.dart' as app;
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

  testWidgets('launches playable game screen with pause and resume controls', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const HillClimbeApp());
    await tester.pump();

    expect(find.byKey(const Key('gas_pedal')), findsOneWidget);
    expect(find.byKey(const Key('brake_pedal')), findsOneWidget);
    expect(find.byKey(const Key('pause_button')), findsOneWidget);
    expect(find.byKey(const Key('restart_button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('pause_button')));
    await tester.pump();

    expect(find.byKey(const Key('resume_button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('resume_button')));
    await tester.pump();

    expect(find.byKey(const Key('resume_button')), findsNothing);
    expect(find.byKey(const Key('gas_pedal')), findsOneWidget);
  });
}
