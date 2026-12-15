import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vendora_mobile/core/config/app_config.dart';
import 'package:vendora_mobile/core/models/customer_profile.dart';
import 'package:vendora_mobile/core/models/store.dart';
import 'package:vendora_mobile/core/services/profile_service.dart';
import 'package:vendora_mobile/core/services/store_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/core/theme/seller_theme.dart';
import 'package:vendora_mobile/core/theme/theme_mode_provider.dart';
import 'package:vendora_mobile/core/utils/url_launcher_provider.dart';
import 'package:vendora_mobile/features/seller/account/seller_account_screen.dart';
import 'package:vendora_mobile/features/shared/widgets/pressable.dart';
import 'package:vendora_mobile/core/services/auth_service.dart';

import '../../../support/signed_in.dart';

class _EmptyLoader extends AssetLoader {
  const _EmptyLoader();
  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async => {};
}

class _MockStoreService extends Mock implements StoreService {}

class _MockProfileService extends Mock implements ProfileService {}

class _Host extends ConsumerWidget {
  const _Host(this.router);
  final GoRouter router;
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    theme: sellerTheme(AppTheme.light),
    darkTheme: sellerTheme(AppTheme.dark),
    themeMode: ref.watch(themeModeProvider),
    locale: context.locale,
    localizationsDelegates: context.localizationDelegates,
    supportedLocales: context.supportedLocales,
    routerConfig: router,
  );
}

void main() {
  late _MockStoreService store;
  late MockAuthService auth;
  late _MockProfileService profiles;
  late List<String> pushed;
  late List<Uri> launched;
  late bool launchResult;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    store = _MockStoreService();
    auth = MockAuthService();
    profiles = _MockProfileService();
    when(() => profiles.getMyProfile()).thenAnswer(
      (_) async => const CustomerProfile(
        id: 4,
        firstName: 'Sam',
        lastName: 'Seller',
        city: 'Ankara',
      ),
    );
    pushed = [];
    launched = [];
    launchResult = true;
    when(
      () => store.getStore(7),
    ).thenAnswer((_) async => const Store(id: 7, name: 'Acme Store'));
    when(
      () => store.getScore(7),
    ).thenAnswer((_) async => const StoreScore(overall: 4.6, totalReviews: 31));
    when(() => auth.logout()).thenAnswer((_) async {});
  });
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  Future<void> pump(WidgetTester t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const SellerAccountScreen()),
        for (final p in [
          '/seller/refunds',
          '/seller/questions',
          '/seller/reviews',
        ])
          GoRoute(
            path: p,
            builder: (_, _) {
              pushed.add(p);
              return Text('page:$p');
            },
          ),
      ],
    );
    await t.pumpWidget(
      EasyLocalization(
        supportedLocales: const [Locale('en'), Locale('tr')],
        path: 'unused',
        assetLoader: const _EmptyLoader(),
        fallbackLocale: const Locale('en'),
        child: ProviderScope(
          overrides: [
            ...signedInOverrides(role: 'CORPORATE', storeId: 7),
            authServiceProvider.overrideWithValue(auth),
            storeServiceProvider.overrideWithValue(store),
            profileServiceProvider.overrideWithValue(profiles),
            urlLauncherProvider.overrideWithValue((uri) async {
              launched.add(uri);
              return launchResult;
            }),
          ],
          child: _Host(router),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('shows store name, score and email', (t) async {
    await pump(t);
    expect(find.text('Acme Store'), findsOneWidget);
    expect(find.textContaining('4.6'), findsOneWidget);
    expect(find.text('a@b.c'), findsOneWidget);
  });

  testWidgets('shows the seller name and edits it with the same sheet', (
    t,
  ) async {
    await pump(t);
    expect(find.text('Sam Seller'), findsOneWidget);
    when(
      () => profiles.updateMyProfile(
        firstName: any(named: 'firstName'),
        lastName: any(named: 'lastName'),
        age: any(named: 'age'),
        city: any(named: 'city'),
        state: any(named: 'state'),
        country: any(named: 'country'),
      ),
    ).thenAnswer((_) async => const CustomerProfile(id: 4));
    await t.tap(find.byKey(const Key('seller.account.editName')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('editName.city')), findsNothing);
    await t.enterText(find.byKey(const Key('editName.first')), 'Samuel');
    when(() => profiles.getMyProfile()).thenAnswer(
      (_) async => const CustomerProfile(
        id: 4,
        firstName: 'Samuel',
        lastName: 'Seller',
        city: 'Ankara',
      ),
    );
    await t.tap(find.byKey(const Key('editName.save')));
    await t.pumpAndSettle();
    verify(
      () => profiles.updateMyProfile(
        firstName: 'Samuel',
        lastName: 'Seller',
        city: 'Ankara',
      ),
    ).called(1);
    expect(find.text('Samuel Seller'), findsOneWidget);
  });

  testWidgets('without a name the row shows the email', (t) async {
    when(() => profiles.getMyProfile()).thenThrow(Exception('none'));
    await pump(t);
    expect(find.text('a@b.c'), findsWidgets);
    expect(find.byKey(const Key('seller.account.editName')), findsOneWidget);
  });

  testWidgets('score failure still shows the rest of the screen', (t) async {
    when(() => store.getScore(7)).thenThrow(Exception('boom'));
    await pump(t);
    expect(find.text('Acme Store'), findsOneWidget);
    expect(find.text('seller.account.logout'), findsOneWidget);
  });

  testWidgets('rows navigate to refunds, questions and reviews', (t) async {
    final rows = {
      'seller.refunds.title': '/seller/refunds',
      'seller.questions.title': '/seller/questions',
      'seller.reviews.title': '/seller/reviews',
    };
    for (final e in rows.entries) {
      await pump(t);
      await t.tap(find.text(e.key));
      await t.pumpAndSettle();
      expect(find.text('page:${e.value}'), findsOneWidget, reason: e.key);
      await t.pumpWidget(const SizedBox());
    }
  });

  testWidgets('rows have press feedback', (t) async {
    await pump(t);
    expect(
      find.ancestor(
        of: find.text('seller.refunds.title'),
        matching: find.byType(Pressable),
      ),
      findsOneWidget,
    );
  });

  testWidgets('language switch changes locale', (t) async {
    await pump(t);
    expect(
      t.element(find.byType(SellerAccountScreen)).locale,
      const Locale('en'),
    );
    await t.tap(find.byKey(const Key('settings.language.tr')));
    await t.pumpAndSettle();
    expect(
      t.element(find.byType(SellerAccountScreen)).locale,
      const Locale('tr'),
    );
  });

  testWidgets('theme switch changes mode', (t) async {
    await pump(t);
    await t.tap(find.byKey(const Key('settings.theme.dark')));
    await t.pumpAndSettle();
    expect(
      t.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    await t.tap(find.byKey(const Key('settings.theme.light')));
    await t.pumpAndSettle();
    expect(
      t.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.light,
    );
  });

  testWidgets('web row creates a handoff code and opens the handoff url', (
    t,
  ) async {
    when(() => auth.createWebHandoff()).thenAnswer((_) async => 'abc_DEF-123');
    await pump(t);
    await t.tap(find.text('seller.account.web'));
    await t.pumpAndSettle();
    verify(() => auth.createWebHandoff()).called(1);
    expect(launched, [
      Uri.parse('${AppConfig.webUrl}/auth/handoff?code=abc_DEF-123'),
    ]);
    expect(find.text('seller.account.webCopied'), findsNothing);
  });

  testWidgets('web row shows a loading state while the code is created', (
    t,
  ) async {
    final completer = Completer<String>();
    when(() => auth.createWebHandoff()).thenAnswer((_) => completer.future);
    await pump(t);
    await t.tap(find.text('seller.account.web'));
    await t.pump();
    expect(find.byKey(const Key('seller.account.webLoading')), findsOneWidget);
    expect(launched, isEmpty);
    completer.complete('c1');
    await t.pumpAndSettle();
    expect(find.byKey(const Key('seller.account.webLoading')), findsNothing);
    expect(launched, hasLength(1));
  });

  testWidgets('web row falls back to the plain login url when create fails', (
    t,
  ) async {
    when(() => auth.createWebHandoff()).thenThrow(Exception('boom'));
    await pump(t);
    await t.tap(find.text('seller.account.web'));
    await t.pumpAndSettle();
    expect(launched, [Uri.parse('${AppConfig.webUrl}/login')]);
  });

  testWidgets("web row falls back to copying when the browser can't open", (
    t,
  ) async {
    when(() => auth.createWebHandoff()).thenAnswer((_) async => 'c1');
    launchResult = false;
    String? copied;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await pump(t);
    await t.tap(find.text('seller.account.web'));
    await t.pumpAndSettle();
    expect(launched, hasLength(1));
    // The link carries a one-time code: copy the plain site, never the code.
    expect(copied, AppConfig.webUrl);
    expect(find.text('seller.account.webCopied'), findsOneWidget);
  });

  testWidgets('logout asks first and then logs out', (t) async {
    await pump(t);
    await t.tap(find.byKey(const Key('account.logout')));
    await t.pumpAndSettle();
    expect(find.text('seller.account.logoutTitle'), findsOneWidget);
    expect(find.text('seller.account.logoutBody'), findsOneWidget);

    await t.tap(find.byKey(const Key('account.logout.cancel')));
    await t.pumpAndSettle();
    verifyNever(() => auth.logout());
    expect(find.text('seller.account.logoutTitle'), findsNothing);

    await t.tap(find.byKey(const Key('account.logout')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('account.logout.confirm')));
    await t.pumpAndSettle();
    verify(() => auth.logout()).called(1);
  });
}
