import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hill_climbe/game/terrains/dirt_hills.dart';
import 'package:hill_climbe/preview/buggy_terrain_preview.dart';

void main() {
  testWidgets('preview arrows move between sections and stop at the ends', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: BuggyTerrainPreview()));

    final previous = find.widgetWithIcon(IconButton, Icons.arrow_left);
    final next = find.widgetWithIcon(IconButton, Icons.arrow_right);
    final sectionCount = DirtHills.sectionCount;

    expect(find.text('1 / $sectionCount'), findsOneWidget);
    expect(tester.widget<IconButton>(previous).onPressed, isNull);
    for (var section = 2; section <= sectionCount; section++) {
      await tester.tap(next);
      await tester.pumpAndSettle();
      expect(find.text('$section / $sectionCount'), findsOneWidget);
    }
    expect(tester.widget<IconButton>(next).onPressed, isNull);

    await tester.tap(previous);
    await tester.pumpAndSettle();
    expect(find.text('${sectionCount - 1} / $sectionCount'), findsOneWidget);
  });
}
