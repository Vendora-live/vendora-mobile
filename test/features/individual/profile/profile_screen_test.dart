import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vendora_mobile/core/models/customer_profile.dart';
import 'package:vendora_mobile/core/services/profile_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/core/theme/theme_mode_provider.dart';
import 'package:vendora_mobile/features/individual/profile/profile_screen.dart';
import 'package:vendora_mobile/features/shared/widgets/app_button.dart';
import 'package:vendora_mobile/features/shared/widgets/app_text_field.dart';

import '../../../support/signed_in.dart';
import 'package:vendora_mobile/features/shared/widgets/pressable.dart';

class _MockProfileService extends Mock implements ProfileService {}

const _ada = CustomerProfile(
  id: 4,
  firstName: 'Ada',
  lastName: 'Lovelace',
  age: 36,
  city: 'Istanbul',
  state: 'TR-34',
  country: 'Turkey',
);

class _EmptyLoader extends AssetLoader {
  const _EmptyLoader();
  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async => {};
}

const _phase3Targets = [
  '/individual/wishlist',
  '/individual/refunds',
  '/individual/track',
  '/individual/stores',
];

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
      routes: [
        GoRoute(path: '/', builder: (_, _) => const ProfileScreen()),
        for (final p in _phase3Targets)
          GoRoute(path: p, builder: (_, _) => Text('page:$p')),
      ],
    ),
  );
}

Widget _app(ProfileService profiles) => EasyLocalization(
  supportedLocales: const [Locale('en'), Locale('tr')],
  path: 'unused',
  assetLoader: const _EmptyLoader(),
  fallbackLocale: const Locale('en'),
  child: ProviderScope(
    overrides: [
      ...signedInOverrides(),
      profileServiceProvider.overrideWithValue(profiles),
    ],
    child: const _Host(),
  ),
);

void main() {
  late _MockProfileService profiles;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    profiles = _MockProfileService();
    when(() => profiles.getMyProfile()).thenAnswer((_) async => _ada);
  });
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  // The menu grew in Phase 3: scroll lower items into view before using them.
  Future<void> reveal(WidgetTester t, Finder f) async {
    await t.scrollUntilVisible(
      f,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
  }

  ThemeMode mode(WidgetTester t) =>
      t.widget<MaterialApp>(find.byType(MaterialApp)).themeMode!;

  testWidgets('shows the account email and a destructive logout button', (
    t,
  ) async {
    t.view.physicalSize = const Size(800, 2400);
    addTearDown(t.view.resetPhysicalSize);
    await t.pumpWidget(_app(profiles));
    await t.pumpAndSettle();
    expect(find.text('a@b.c'), findsOneWidget);
    await reveal(t, find.widgetWithText(AppButton, 'profile.logout'));
    final logout = t.widget<AppButton>(
      find.widgetWithText(AppButton, 'profile.logout'),
    );
    expect(logout.variant, AppButtonVariant.destructive);
  });

  testWidgets('header shows the profile name', (t) async {
    await t.pumpWidget(_app(profiles));
    await t.pumpAndSettle();
    expect(find.text('Ada Lovelace'), findsOneWidget);
    expect(find.text('a@b.c'), findsOneWidget);
  });

  testWidgets('without a profile the header falls back to the email name', (
    t,
  ) async {
    when(() => profiles.getMyProfile()).thenThrow(Exception('no profile'));
    await t.pumpWidget(_app(profiles));
    await t.pumpAndSettle();
    expect(find.text('a'), findsOneWidget);
  });

  testWidgets('editing the name sends names + current values, shows result', (
    t,
  ) async {
    when(
      () => profiles.updateMyProfile(
        firstName: any(named: 'firstName'),
        lastName: any(named: 'lastName'),
        age: any(named: 'age'),
        city: any(named: 'city'),
        state: any(named: 'state'),
        country: any(named: 'country'),
      ),
    ).thenAnswer((_) async => _ada);
    await t.pumpWidget(_app(profiles));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('profile.editName')));
    await t.pumpAndSettle();
    expect(
      t
          .widget<AppTextField>(find.byKey(const Key('editName.first')))
          .controller!
          .text,
      'Ada',
    );
    await t.enterText(find.byKey(const Key('editName.first')), 'Grace');
    await t.enterText(find.byKey(const Key('editName.last')), 'Hopper');
    when(() => profiles.getMyProfile()).thenAnswer(
      (_) async =>
          const CustomerProfile(id: 4, firstName: 'Grace', lastName: 'Hopper'),
    );
    await t.tap(find.byKey(const Key('editName.save')));
    await t.pumpAndSettle();
    verify(
      () => profiles.updateMyProfile(
        firstName: 'Grace',
        lastName: 'Hopper',
        age: 36,
        city: 'Istanbul',
        state: 'TR-34',
        country: 'Turkey',
      ),
    ).called(1);
    expect(find.text('Grace Hopper'), findsOneWidget);
  });

  testWidgets('city, state and country can be changed, with Turkish letters', (
    t,
  ) async {
    when(
      () => profiles.updateMyProfile(
        firstName: any(named: 'firstName'),
        lastName: any(named: 'lastName'),
        age: any(named: 'age'),
        city: any(named: 'city'),
        state: any(named: 'state'),
        country: any(named: 'country'),
      ),
    ).thenAnswer((_) async => _ada);
    t.view.physicalSize = const Size(800, 2400);
    addTearDown(t.view.resetPhysicalSize);
    await t.pumpWidget(_app(profiles));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('profile.editName')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('editName.first')), 'Işıl');
    await t.enterText(find.byKey(const Key('editName.last')), 'Öğüç');
    await t.enterText(find.byKey(const Key('editName.city')), ' Muğla ');
    // Emptied: '' tells the backend to clear it.
    await t.enterText(find.byKey(const Key('editName.state')), '');
    await t.enterText(find.byKey(const Key('editName.country')), 'Türkiye');
    await t.tap(find.byKey(const Key('editName.save')));
    await t.pumpAndSettle();
    verify(
      () => profiles.updateMyProfile(
        firstName: 'Işıl',
        lastName: 'Öğüç',
        age: 36,
        city: 'Muğla',
        state: '',
        country: 'Türkiye',
      ),
    ).called(1);
  });

  testWidgets('an empty first name is rejected without a request', (t) async {
    await t.pumpWidget(_app(profiles));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('profile.editName')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('editName.first')), '');
    await t.tap(find.byKey(const Key('editName.save')));
    await t.pumpAndSettle();
    expect(find.text('auth.required'), findsOneWidget);
    verifyNever(
      () => profiles.updateMyProfile(
        firstName: any(named: 'firstName'),
        lastName: any(named: 'lastName'),
      ),
    );
  });

  testWidgets('tapping Dark switches the whole app theme and persists', (
    t,
  ) async {
    await t.pumpWidget(_app(profiles));
    await t.pumpAndSettle();
    expect(mode(t), ThemeMode.system);

    await reveal(t, find.byKey(const Key('settings.theme.dark')));
    await t.tap(find.byKey(const Key('settings.theme.dark')));
    await t.pumpAndSettle();

    expect(mode(t), ThemeMode.dark);
    expect(
      (await SharedPreferences.getInstance()).getString(themeModeKey),
      'dark',
    );

    await reveal(t, find.byKey(const Key('settings.theme.light')));
    await t.tap(find.byKey(const Key('settings.theme.light')));
    await t.pumpAndSettle();
    expect(mode(t), ThemeMode.light);
  });

  testWidgets('tapping TR switches the app locale live', (t) async {
    await t.pumpWidget(_app(profiles));
    await t.pumpAndSettle();
    final ctx = t.element(find.byType(ProfileScreen));
    expect(ctx.locale, const Locale('en'));

    await reveal(t, find.byKey(const Key('settings.language.tr')));
    await t.tap(find.byKey(const Key('settings.language.tr')));
    await t.pumpAndSettle();

    expect(t.element(find.byType(ProfileScreen)).locale, const Locale('tr'));
  });

  testWidgets('each menu row has press feedback', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    addTearDown(t.view.resetPhysicalSize);
    await t.pumpWidget(_app(profiles));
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

  testWidgets('Phase 3 rows open wishlist, refunds, tracking and stores', (
    t,
  ) async {
    t.view.physicalSize = const Size(800, 2800);
    addTearDown(t.view.resetPhysicalSize);
    final rows = {
      'profile.myWishlist': '/individual/wishlist',
      'profile.myRefunds': '/individual/refunds',
      'profile.trackPackage': '/individual/track',
      'profile.stores': '/individual/stores',
    };
    for (final e in rows.entries) {
      // Fresh app per row (the previous tap left us on the target page).
      await t.pumpWidget(KeyedSubtree(key: UniqueKey(), child: _app(profiles)));
      await t.pumpAndSettle();
      await reveal(t, find.text(e.key));
      await t.tap(find.text(e.key));
      await t.pumpAndSettle();
      expect(find.text('page:${e.value}'), findsOneWidget, reason: e.key);
    }
  });
}
