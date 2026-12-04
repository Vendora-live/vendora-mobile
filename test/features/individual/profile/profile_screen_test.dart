import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/core/theme/theme_mode_provider.dart';
import 'package:vendora_mobile/features/individual/profile/profile_screen.dart';
import 'package:vendora_mobile/features/shared/widgets/app_button.dart';

import '../../../support/signed_in.dart';
import 'package:vendora_mobile/features/shared/widgets/pressable.dart';

class _EmptyLoader extends AssetLoader {
  const _EmptyLoader();
  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async => {};
}

class _Host extends ConsumerWidget {
  const _Host();
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: ref.watch(themeModeProvider),
    locale: context.locale,
    localizationsDelegates: context.localizationDelegates,
    supportedLocales: context.supportedLocales,
    routerConfig: GoRouter(
      routes: [GoRoute(path: '/', builder: (_, _) => const ProfileScreen())],
    ),
  );
}

Widget _app() => EasyLocalization(
  supportedLocales: const [Locale('en'), Locale('tr')],
  path: 'unused',
  assetLoader: const _EmptyLoader(),
  fallbackLocale: const Locale('en'),
  child: ProviderScope(overrides: signedInOverrides(), child: const _Host()),
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  ThemeMode mode(WidgetTester t) =>
      t.widget<MaterialApp>(find.byType(MaterialApp)).themeMode!;

  testWidgets('shows the account email and a destructive logout button', (
    t,
  ) async {
    t.view.physicalSize = const Size(800, 2400);
    addTearDown(t.view.resetPhysicalSize);
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    expect(find.text('a@b.c'), findsOneWidget);
    final logout = t.widget<AppButton>(
      find.widgetWithText(AppButton, 'profile.logout'),
    );
    expect(logout.variant, AppButtonVariant.destructive);
  });

  testWidgets('tapping Dark switches the whole app theme and persists', (
    t,
  ) async {
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    expect(mode(t), ThemeMode.system);

    await t.tap(find.byKey(const Key('settings.theme.dark')));
    await t.pumpAndSettle();

    expect(mode(t), ThemeMode.dark);
    expect(
      (await SharedPreferences.getInstance()).getString(themeModeKey),
      'dark',
    );

    await t.tap(find.byKey(const Key('settings.theme.light')));
    await t.pumpAndSettle();
    expect(mode(t), ThemeMode.light);
  });

  testWidgets('tapping TR switches the app locale live', (t) async {
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    final ctx = t.element(find.byType(ProfileScreen));
    expect(ctx.locale, const Locale('en'));

    await t.tap(find.byKey(const Key('settings.language.tr')));
    await t.pumpAndSettle();

    expect(t.element(find.byType(ProfileScreen)).locale, const Locale('tr'));
  });

  testWidgets('each menu row has press feedback', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    addTearDown(t.view.resetPhysicalSize);
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    expect(
      find.ancestor(
        of: find.byIcon(Icons.receipt_long_rounded),
        matching: find.byType(Pressable),
      ),
      findsOneWidget,
    );
    expect(
      find.ancestor(
        of: find.byIcon(Icons.location_on_outlined),
        matching: find.byType(Pressable),
      ),
      findsOneWidget,
    );
    expect(
      find.ancestor(
        of: find.byIcon(Icons.shopping_bag_outlined),
        matching: find.byType(Pressable),
      ),
      findsOneWidget,
    );
  });
}
