import 'package:flutter/material.dart';

import 'app/hill_climbe_app.dart';
import 'preview/buggy_terrain_preview.dart';

void main() {
  const enablePreview = bool.fromEnvironment('ENABLE_PREVIEW');
  runApp(
    enablePreview
        ? const MaterialApp(
            debugShowCheckedModeBanner: false,
            home: BuggyTerrainPreview(),
          )
        : const HillClimbeApp(),
  );
}
