import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vendora_mobile/core/config/app_config.dart';
import 'package:vendora_mobile/core/models/store.dart';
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
  late List<String> pushed;
  late List<Uri> launched;
  late bool launchResult;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    store = _MockStoreService();
    auth = MockAuthService();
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

  testWidgets('web row opens the corporate panel url', (t) async {
    await pump(t);
    await t.tap(find.text('seller.account.web'));
    await t.pumpAndSettle();
    expect(launched, [Uri.parse('${AppConfig.webUrl}/corporate')]);
    expect(find.text('seller.account.webCopied'), findsNothing);
  });

  testWidgets("web row falls back to copying when the browser can't open", (
    t,
  ) async {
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
    expect(copied, '${AppConfig.webUrl}/corporate');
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
