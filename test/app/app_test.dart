import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hill_climbe/app/hill_climbe_app.dart';
import 'package:hill_climbe/main.dart' as app;
import 'package:hill_climbe/preview/buggy_terrain_preview.dart';

void main() {
  for (final (name, env, showPreview) in [
    ('enabled', 'ENABLE_PREVIEW=true', true),
    ('disabled', 'ENABLE_PREVIEW=false', false),
    ('missing flag', '# No preview setting', false),
    ('missing asset', null, false),
  ]) {
    testWidgets('startup honors .env with $name', (tester) async {
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMessageHandler('flutter/assets', (message) {
        final key = utf8.decode(message!.buffer.asUint8List());
        return SynchronousFuture(
          key == '.env' && env != null
              ? ByteData.sublistView(Uint8List.fromList(utf8.encode(env)))
              : null,
        );
      });
      addTearDown(
        () => messenger.setMockMessageHandler('flutter/assets', null),
      );

      await app.main();
      await tester.pumpAndSettle();

      expect(
        find.byType(BuggyTerrainPreview),
        showPreview ? findsOneWidget : findsNothing,
      );
      expect(
        find.byType(HillClimbeApp),
        showPreview ? findsNothing : findsOneWidget,
      );
    });
  }

  testWidgets('Counter increments smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const HillClimbeApp());

    // Verify that our counter starts at 0.
    expect(find.text('0'), findsOneWidget);
    expect(find.text('1'), findsNothing);

    // Tap the '+' icon and trigger a frame.
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();

    // Verify that our counter has incremented.
    expect(find.text('0'), findsNothing);
    expect(find.text('1'), findsOneWidget);
  });
}
