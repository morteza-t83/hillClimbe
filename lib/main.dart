import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/hill_climbe_app.dart';
import 'preview/buggy_terrain_preview.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    await _isPreviewEnabled()
        ? const MaterialApp(
            debugShowCheckedModeBanner: false,
            home: BuggyTerrainPreview(),
          )
        : const HillClimbeApp(),
  );
}

Future<bool> _isPreviewEnabled() async {
  try {
    final env = await rootBundle.loadString('.env', cache: false);
    final flag = RegExp(
      r'^[ \t]*ENABLE_PREVIEW[ \t]*=([^#\r\n]*)',
      multiLine: true,
    ).firstMatch(env);
    return flag?.group(1)?.trim() == 'true';
  } on FlutterError {
    return false;
  }
}
