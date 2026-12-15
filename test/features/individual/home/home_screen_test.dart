import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/category.dart';
import 'package:vendora_mobile/core/models/customer_profile.dart';
import 'package:vendora_mobile/core/models/product.dart';
import 'package:vendora_mobile/core/services/auth_service.dart';
import 'package:vendora_mobile/core/services/product_service.dart';
import 'package:vendora_mobile/core/services/profile_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/individual/home/home_screen.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';
import 'package:vendora_mobile/features/shared/widgets/category_tile.dart';
import 'package:vendora_mobile/features/shared/widgets/error_retry_view.dart';
import 'package:vendora_mobile/features/shared/widgets/skeleton.dart';

import 'package:vendora_mobile/core/services/store_service.dart';

import '../../../support/fake_token_storage.dart';
import '../stores/store_fixtures.dart';

class MockProductService extends Mock implements ProductService {}

class _MockProfileService extends Mock implements ProfileService {}

class MockAuthService extends Mock implements AuthService {}

Product p(int id) => Product(
  id: id,
  name: 'Name$id',
  unitPrice: 5,
  stockQuantity: 3,
  storeName: 'S',
);

DioException netErr() => DioException(
  requestOptions: RequestOptions(path: '/x'),
  type: DioExceptionType.connectionError,
);

/// Stores rail data; these tests don't look at it.
MockStoreService _stores() {
  final s = MockStoreService();
  stubStoreService(s);
  return s;
}

void main() {
  late MockProductService service;
  late GoRouter router;

  setUp(() {
    service = MockProductService();
    when(() => service.getCategories()).thenAnswer(
      (_) async => [
        Category(id: 5, name: 'Electronics'),
        Category(id: 6, name: 'Zzz'),
      ],
    );
    router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const HomeScreen()),
        GoRoute(
          path: '/individual/products',
          builder: (_, s) => Text('LIST ${s.uri.query}'),
        ),
      ],
    );
  });

  Widget app() => ProviderScope(
    overrides: [
      productServiceProvider.overrideWithValue(service),
      storeServiceProvider.overrideWithValue(_stores()),
      authProvider.overrideWith(
        (ref) => AuthNotifier(MockAuthService(), FakeTokenStorage()),
      ),
    ],
    child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
  );

  void stubList(Future<PageableResponse<Product>> Function() answer) => when(
    () => service.getProducts(
      page: any(named: 'page'),
      search: any(named: 'search'),
      categoryId: any(named: 'categoryId'),
    ),
  ).thenAnswer((_) => answer());

  PageableResponse<Product> one() => PageableResponse(
    content: [p(1), p(2)],
    totalPages: 1,
    totalElements: 2,
    pageNumber: 0,
  );

  // The rail has a fixed height: two-line names plus the "★ 4.5 (6)" row
  // must still fit (it overflowed by 5 px on a device).
  testWidgets('rail cards with long names and ratings do not overflow', (
    t,
  ) async {
    Product rated(int id) => Product(
      id: id,
      name: 'A long product name that wraps onto two lines $id',
      unitPrice: 14999.99,
      stockQuantity: 3,
      storeName: 'S',
      averageRating: 3.8,
      reviewCount: 128,
    );
    stubList(
      () async => PageableResponse(
        content: [rated(1), rated(2), rated(3)],
        totalPages: 1,
        totalElements: 3,
        pageNumber: 0,
      ),
    );
    await t.pumpWidget(app());
    await t.pumpAndSettle();

    expect(t.takeException(), isNull);
    expect(find.text('3.8 (128)'), findsWidgets);
  });

  testWidgets('shows skeletons while loading, then content', (t) async {
    final c = Completer<PageableResponse<Product>>();
    stubList(() => c.future);
    await t.pumpWidget(app());
    await t.pump();
    expect(find.byType(Skeleton), findsWidgets);
    expect(find.byType(ErrorRetryView), findsNothing);

    c.complete(one());
    await t.pumpAndSettle();
    expect(find.byType(CategoryTile), findsNWidgets(2));
    expect(find.byKey(const Key('promoBanner')), findsOneWidget);
    expect(find.text('Name1'), findsWidgets); // rail + grid
  });

  testWidgets('error shows ErrorRetryView; Retry reloads', (t) async {
    var fail = true;
    stubList(() async {
      if (fail) throw netErr();
      return one();
    });
    await t.pumpWidget(app());
    await t.pumpAndSettle();
    expect(find.byType(ErrorRetryView), findsOneWidget);

    fail = false;
    await t.tap(find.byType(FilledButton));
    await t.pumpAndSettle();
    expect(find.byType(ErrorRetryView), findsNothing);
    expect(find.text('Name1'), findsWidgets);
  });

  testWidgets('search bar opens list with focus flag', (t) async {
    stubList(() async => one());
    await t.pumpWidget(app());
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('home.search')));
    await t.pumpAndSettle();
    expect(find.text('LIST focus=true'), findsOneWidget);
  });

  testWidgets('category tile opens list with categoryId', (t) async {
    stubList(() async => one());
    await t.pumpWidget(app());
    await t.pumpAndSettle();
    await t.tap(find.byType(CategoryTile).first);
    await t.pumpAndSettle();
    expect(find.text('LIST categoryId=5'), findsOneWidget);
  });

  testWidgets('guest quick add opens login prompt', (t) async {
    stubList(() async => one());
    await t.pumpWidget(app());
    await t.pumpAndSettle();
    t.view.physicalSize = const Size(1080, 3200);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpAndSettle();
    final add = find.byKey(const Key('productCard.add')).first;
    await t.tap(add);
    await t.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
  });

  testWidgets('guest sees greeting title without avatar', (t) async {
    stubList(() async => one());
    await t.pumpWidget(app());
    await t.pumpAndSettle();
    expect(find.byKey(const Key('home.greeting')), findsOneWidget);
    expect(find.byKey(const Key('home.avatar')), findsNothing);
  });

  for (final (label, profile, expected) in [
    (
      'first name',
      const CustomerProfile(id: 1, firstName: 'Işıl', lastName: 'Öz'),
      'Işıl',
    ),
    (
      'email name when there is no name',
      const CustomerProfile(id: 1),
      'furkan',
    ),
  ]) {
    testWidgets('greeting uses the $label', (t) async {
      stubList(() async => one());
      final profiles = _MockProfileService();
      when(() => profiles.getMyProfile()).thenAnswer((_) async => profile);
      final storage = FakeTokenStorage()
        ..meta = {'userId': 1, 'email': 'furkan@x.com', 'role': 'INDIVIDUAL'};
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            productServiceProvider.overrideWithValue(service),
            storeServiceProvider.overrideWithValue(_stores()),
            profileServiceProvider.overrideWithValue(profiles),
            authProvider.overrideWith(
              (ref) => AuthNotifier(MockAuthService(), storage),
            ),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(
        t.widget<HomeGreeting>(find.byKey(const Key('home.greeting'))).name,
        expected,
      );
      expect(find.text(expected[0].toUpperCase()), findsOneWidget);
    });
  }

  testWidgets('signed-in user sees avatar initial', (t) async {
    stubList(() async => one());
    final storage = FakeTokenStorage()
      ..meta = {'userId': 1, 'email': 'furkan@x.com', 'role': 'INDIVIDUAL'};
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          productServiceProvider.overrideWithValue(service),
          storeServiceProvider.overrideWithValue(_stores()),
          authProvider.overrideWith(
            (ref) => AuthNotifier(MockAuthService(), storage),
          ),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('home.avatar')), findsOneWidget);
    expect(find.text('F'), findsOneWidget);
  });
}
