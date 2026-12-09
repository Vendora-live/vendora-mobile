import 'dart:convert';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vendora_mobile/core/models/product.dart';
import 'package:vendora_mobile/core/services/auth_service.dart';
import 'package:vendora_mobile/core/services/store_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/individual/home/home_screen.dart';
import 'package:vendora_mobile/features/individual/home/recently_viewed.dart';
import 'package:vendora_mobile/features/individual/products/products_controller.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';

import '../../../support/fake_token_storage.dart';
import '../../../support/social_overrides.dart';
import '../products/screen_golden.dart';
import '../stores/store_fixtures.dart';

class _MockAuthService extends Mock implements AuthService {}

Product _viewed(int id) => Product(
  id: id,
  name: 'Viewed lamp $id',
  unitPrice: 100.0 + id,
  stockQuantity: 2,
  storeName: 'Acme Store',
  categoryName: 'Furniture',
);

/// Recently viewed fixed to [list] (no device storage).
class _FakeRecent extends RecentlyViewedNotifier {
  _FakeRecent(this.list);
  final List<Product> list;

  @override
  Future<List<Product>> build() async => list;
}

void main() {
  final stores = MockStoreService();
  stubStoreService(stores);

  List<Override> overrides() => [
    homeProductListProvider.overrideWith(FakeListNotifier.new),
    fakeCategoriesOverride,
    storeServiceProvider.overrideWithValue(stores),
    ...emptySocialOverrides(),
    authProvider.overrideWith(
      (ref) => AuthNotifier(_MockAuthService(), FakeTokenStorage()),
    ),
  ];

  Future<void> pump(WidgetTester t) async {
    t.view.physicalSize = const Size(400, 3000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final router = GoRouter(
      routes: [GoRoute(path: '/', builder: (_, _) => const HomeScreen())],
    );
    await t.pumpWidget(
      ProviderScope(
        overrides: overrides(),
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('shows the recently viewed rail, newest first', (t) async {
    SharedPreferences.setMockInitialValues({
      recentlyViewedKey: jsonEncode([
        _viewed(31).toJson(),
        _viewed(32).toJson(),
      ]),
    });
    await pump(t);

    final section = find.byKey(const Key('home.recent'));
    expect(section, findsOneWidget);
    expect(
      find.descendant(of: section, matching: find.text('home.recent'.tr())),
      findsOneWidget,
    );
    final first = t.getTopLeft(
      find.descendant(of: section, matching: find.text('Viewed lamp 31')),
    );
    final second = t.getTopLeft(
      find.descendant(of: section, matching: find.text('Viewed lamp 32')),
    );
    expect(first.dx, lessThan(second.dx));
    expect(t.takeException(), isNull);
  });

  testWidgets('sits below the stores and above "for you"', (t) async {
    SharedPreferences.setMockInitialValues({
      recentlyViewedKey: jsonEncode([_viewed(31).toJson()]),
    });
    await pump(t);
    final recentY = t.getTopLeft(find.byKey(const Key('home.recent'))).dy;
    expect(
      recentY,
      greaterThan(t.getTopLeft(find.byKey(const Key('home.stores'))).dy),
    );
    expect(recentY, lessThan(t.getTopLeft(find.text('home.forYou'.tr())).dy));
  });

  testWidgets('hidden when nothing was viewed yet', (t) async {
    SharedPreferences.setMockInitialValues({});
    await pump(t);
    expect(find.byKey(const Key('home.recent')), findsNothing);
  });

  testWidgets('a product in both rails does not clash heroes', (t) async {
    // FakeListNotifier serves products 1..6; product 1 is also "viewed".
    SharedPreferences.setMockInitialValues({
      recentlyViewedKey: jsonEncode([fakeProducts().first.toJson()]),
    });
    await pump(t);
    expect(find.byKey(const Key('home.recent')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  screenGolden(
    'home_recently_viewed',
    () => const HomeScreen(),
    overrides: [
      homeProductListProvider.overrideWith(FakeListNotifier.new),
      fakeCategoriesOverride,
      storeServiceProvider.overrideWithValue(stores),
      recentlyViewedProvider.overrideWith(
        () => _FakeRecent([_viewed(41), _viewed(42), _viewed(43)]),
      ),
    ],
    height: 1300,
  );
}
