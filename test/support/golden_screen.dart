import 'dart:convert';
import 'dart:io';

import 'package:alchemist/alchemist.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'goldens.dart';

/// Loads the real en.json (plus optional extra key files) so goldens show text.
class _FileLoader extends AssetLoader {
  const _FileLoader(this.extra);
  final List<String> extra;

  static Map<String, dynamic> _merge(
    Map<String, dynamic> a,
    Map<String, dynamic> b,
  ) {
    for (final e in b.entries) {
      if (e.value is Map && a[e.key] is Map) {
        _merge(
          a[e.key] as Map<String, dynamic>,
          e.value as Map<String, dynamic>,
        );
      } else {
        a[e.key] = e.value;
      }
    }
    return a;
  }

  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async {
    final base =
        jsonDecode(
              File(
                'assets/i18n/${locale.languageCode}.json',
              ).readAsStringSync(),
            )
            as Map<String, dynamic>;
    for (final f in extra) {
      final j = jsonDecode(File(f).readAsStringSync()) as Map<String, dynamic>;
      _merge(base, (j[locale.languageCode] ?? {}) as Map<String, dynamic>);
    }
    return base;
  }
}

/// Light + dark golden of a full screen (360x[height]) with EN strings.
void screenGolden(
  String name,
  Widget Function() screen, {
  List<Override> overrides = const [],
  double height = 720,
  List<String> extraI18n = const [],
}) {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  goldenTest(
    skip: skipGoldens,
    name,
    fileName: name,
    pumpBeforeTest: (t) async {
      await t.pumpAndSettle();
    },
    builder: () => GoldenTestGroup(
      children: [
        for (final th in [('light', AppTheme.light), ('dark', AppTheme.dark)])
          GoldenTestScenario(
            name: th.$1,
            child: SizedBox(
              width: 360,
              height: height,
              child: EasyLocalization(
                supportedLocales: const [Locale('en')],
                path: 'unused',
                assetLoader: _FileLoader(extraI18n),
                fallbackLocale: const Locale('en'),
                child: ProviderScope(
                  overrides: overrides,
                  child: Builder(
                    builder: (context) => MediaQuery(
                      data: MediaQuery.of(
                        context,
                      ).copyWith(disableAnimations: true),
                      child: MaterialApp.router(
                        debugShowCheckedModeBanner: false,
                        theme: th.$2,
                        locale: context.locale,
                        localizationsDelegates: context.localizationDelegates,
                        supportedLocales: context.supportedLocales,
                        routerConfig: GoRouter(
                          routes: [
                            GoRoute(path: '/', builder: (_, _) => screen()),
                          ],
                        ),
                      ),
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
