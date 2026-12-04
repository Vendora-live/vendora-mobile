import 'dart:async';
import 'dart:io';

import 'package:alchemist/alchemist.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the bundled fonts (so goldens render real glyphs) and configures
/// alchemist. Only the deterministic CI goldens (bundled fonts, no platform
/// text rendering) are used, on every OS; platform goldens are disabled.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await _loadFont('VarelaRound', ['assets/fonts/VarelaRound-Regular.ttf']);
  await _loadFont('Nunito', ['assets/fonts/Nunito-Variable.ttf']);

  return AlchemistConfig.runWithConfig(
    config: AlchemistConfig(
      platformGoldensConfig: const PlatformGoldensConfig(enabled: false),
      ciGoldensConfig: const CiGoldensConfig(
        enabled: true,
        obscureText: false,
        renderShadows: true,
      ),
    ),
    run: testMain,
  );
}

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final p in paths) {
    loader.addFont(
      Future.value(ByteData.sublistView(File(p).readAsBytesSync())),
    );
  }
  await loader.load();
}
