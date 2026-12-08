import 'package:alchemist/alchemist.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'goldens.dart';

/// Light + dark golden of a whole screen at 360dp, with provider overrides
/// and no network. [home] is built once per theme.
void screenGolden(
  String name, {
  required List<Override> overrides,
  required Widget Function() home,
  double height = 700,
  Future<void> Function(WidgetTester tester)? afterPump,
}) {
  goldenTest(
    skip: skipGoldens,
    name,
    fileName: name,
    pumpBeforeTest: (tester) async {
      await precacheImages(tester);
      await tester.pumpAndSettle();
      if (afterPump != null) await afterPump(tester);
    },
    builder: () => GoldenTestGroup(
      scenarioConstraints: BoxConstraints(maxWidth: 360, maxHeight: height),
      children: [
        for (final t in [('light', AppTheme.light), ('dark', AppTheme.dark)])
          GoldenTestScenario(
            name: t.$1,
            child: SizedBox(
              width: 360,
              height: height,
              child: ProviderScope(
                overrides: overrides,
                child: MaterialApp(
                  debugShowCheckedModeBanner: false,
                  theme: t.$2,
                  builder: (context, c) => MediaQuery(
                    data: MediaQuery.of(
                      context,
                    ).copyWith(disableAnimations: true),
                    child: c!,
                  ),
                  home: home(),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
