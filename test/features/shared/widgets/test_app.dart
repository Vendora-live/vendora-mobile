import 'package:alchemist/alchemist.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import '../../../support/goldens.dart';

/// Wraps [child] in a themed MaterialApp for widget tests.
Widget wrapApp(
  Widget child, {
  bool dark = false,
  Locale? locale,
  bool disableAnimations = false,
}) => MaterialApp(
  theme: AppTheme.light,
  darkTheme: AppTheme.dark,
  themeMode: dark ? ThemeMode.dark : ThemeMode.light,
  locale: locale,
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  supportedLocales: const [Locale('en'), Locale('tr')],
  builder: (context, c) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: disableAnimations),
    child: c!,
  ),
  home: Scaffold(body: child),
);

/// Light + dark golden for a widget, 360dp wide.
void themedGolden(String name, Widget Function() child, {double width = 360}) {
  goldenTest(
    skip: skipGoldens,
    name,
    fileName: name,
    pumpBeforeTest: precacheImages,
    builder: () => GoldenTestGroup(
      scenarioConstraints: BoxConstraints(maxWidth: width),
      children: [
        for (final t in [('light', AppTheme.light), ('dark', AppTheme.dark)])
          GoldenTestScenario(
            name: t.$1,
            child: Theme(
              data: t.$2,
              child: Builder(
                builder: (context) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(disableAnimations: true),
                  child: Material(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: child(),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
