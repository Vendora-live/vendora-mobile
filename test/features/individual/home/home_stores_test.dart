import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/category.dart';
import 'package:vendora_mobile/core/models/product.dart';
import 'package:vendora_mobile/core/models/store.dart';
import 'package:vendora_mobile/core/services/auth_service.dart';
import 'package:vendora_mobile/core/services/product_service.dart';
import 'package:vendora_mobile/core/services/store_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/individual/home/home_screen.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';

import '../../../support/fake_token_storage.dart';
import '../stores/store_fixtures.dart';

class _MockProductService extends Mock implements ProductService {}

class _MockAuthService extends Mock implements AuthService {}

void main() {
  late _MockProductService products;
  late MockStoreService stores;
  late GoRouter router;

  setUp(() {
    products = _MockProductService();
    stores = MockStoreService();
    when(
      () => products.getCategories(),
    ).thenAnswer((_) async => [Category(id: 5, name: 'Electronics')]);
    when(
      () => products.getProducts(
        page: any(named: 'page'),
        search: any(named: 'search'),
        categoryId: any(named: 'categoryId'),
      ),
    ).thenAnswer(
      (_) async => PageableResponse<Product>(
        content: [product(1), product(2), product(3)],
        totalPages: 1,
        totalElements: 3,
        pageNumber: 0,
      ),
    );
    router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const HomeScreen()),
        GoRoute(
          path: '/individual/stores',
          builder: (_, _) => const Text('STORES LIST'),
        ),
        GoRoute(
          path: '/individual/stores/:id',
          builder: (_, s) => Text('STORE ${s.pathParameters['id']}'),
        ),
        GoRoute(
          path: '/individual/products',
          builder: (_, _) => const Text('PRODUCTS'),
        ),
      ],
    );
  });

  Future<void> pump(WidgetTester t) async {
    t.view.physicalSize = const Size(400, 2600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          productServiceProvider.overrideWithValue(products),
          storeServiceProvider.overrideWithValue(stores),
          authProvider.overrideWith(
            (ref) => AuthNotifier(_MockAuthService(), FakeTokenStorage()),
          ),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('shows a Stores rail with the first stores', (t) async {
    stubStoreService(stores);
    await pump(t);
    expect(find.byKey(const Key('home.stores')), findsOneWidget);
    expect(find.text('home.stores'), findsOneWidget); // section title
    expect(find.text('TeknoMarket'), findsOneWidget);
    expect(find.text('Moda Atölyesi'), findsOneWidget);
    // The rail loads names only: no per-store score requests from home.
    verifyNever(() => stores.getScore(any()));
  });

  testWidgets('See all opens the stores list', (t) async {
    stubStoreService(stores);
    await pump(t);
    await t.tap(
      find.descendant(
        of: find.byKey(const Key('home.stores')),
        matching: find.byType(TextButton),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('STORES LIST'), findsOneWidget);
  });

  testWidgets('tapping a store opens its detail', (t) async {
    stubStoreService(stores);
    await pump(t);
    await t.tap(find.text('TeknoMarket'));
    await t.pumpAndSettle();
    expect(find.text('STORE 2'), findsOneWidget);
  });

  testWidgets('the section is hidden when stores fail to load', (t) async {
    stubStoreService(stores);
    when(() => stores.getStores(page: any(named: 'page'))).thenThrow(netErr());
    await pump(t);
    expect(find.byKey(const Key('home.stores')), findsNothing);
    expect(find.text('Product 1'), findsWidgets); // rest of home still fine
  });

  testWidgets('the section is hidden when there are no stores', (t) async {
    stubStoreService(stores, stores: const []);
    await pump(t);
    expect(find.byKey(const Key('home.stores')), findsNothing);
  });

  testWidgets('a skeleton rail shows while stores load', (t) async {
    stubStoreService(stores);
    final c = Completer<PageableResponse<Store>>();
    when(
      () => stores.getStores(page: any(named: 'page')),
    ).thenAnswer((_) => c.future);
    t.view.physicalSize = const Size(400, 2600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          productServiceProvider.overrideWithValue(products),
          storeServiceProvider.overrideWithValue(stores),
          authProvider.overrideWith(
            (ref) => AuthNotifier(_MockAuthService(), FakeTokenStorage()),
          ),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await t.pump();
    await t.pump();
    expect(find.byKey(const Key('home.stores.loading')), findsOneWidget);
    c.complete(pageOf([teknoMarket]));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('home.stores.loading')), findsNothing);
    expect(find.text('TeknoMarket'), findsOneWidget);
  });
}
