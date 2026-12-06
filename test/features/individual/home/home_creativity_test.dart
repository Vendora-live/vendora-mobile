import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/category.dart';
import 'package:vendora_mobile/core/models/product.dart';
import 'package:vendora_mobile/core/services/auth_service.dart';
import 'package:vendora_mobile/core/services/product_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/core/theme/vendora_tokens.dart';
import 'package:vendora_mobile/features/individual/home/home_screen.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';
import 'package:vendora_mobile/features/shared/widgets/category_tile.dart';
import 'package:vendora_mobile/features/shared/widgets/promo_carousel.dart';
import 'package:vendora_mobile/features/shared/widgets/staggered_entrance.dart';

import 'package:vendora_mobile/core/services/store_service.dart';

import '../../../support/fake_token_storage.dart';
import '../stores/store_fixtures.dart';

class MockProductService extends Mock implements ProductService {}

class MockAuthService extends Mock implements AuthService {}

Product _p(int id) => Product(
  id: id,
  name: 'Name$id',
  unitPrice: 5,
  stockQuantity: 3,
  storeName: 'S',
);

/// Stores rail data; these tests don't look at it.
MockStoreService _stores() {
  final s = MockStoreService();
  stubStoreService(s);
  return s;
}

void main() {
  late MockProductService service;

  setUp(() {
    service = MockProductService();
    when(() => service.getCategories()).thenAnswer(
      (_) async => [
        Category(id: 5, name: 'Electronics'),
        Category(id: 6, name: 'Zzz'),
      ],
    );
  });

  Future<void> pump(
    WidgetTester t, {
    int count = 5,
    bool reduced = false,
  }) async {
    t.view.physicalSize = const Size(400, 2600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    when(
      () => service.getProducts(
        page: any(named: 'page'),
        search: any(named: 'search'),
        categoryId: any(named: 'categoryId'),
      ),
    ).thenAnswer(
      (_) async => PageableResponse(
        content: [for (var i = 1; i <= count; i++) _p(i)],
        totalPages: 1,
        totalElements: count,
        pageNumber: 0,
      ),
    );
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          productServiceProvider.overrideWithValue(service),
          storeServiceProvider.overrideWithValue(_stores()),
          authProvider.overrideWith(
            (ref) => AuthNotifier(MockAuthService(), FakeTokenStorage()),
          ),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light,
          builder: (context, c) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
            child: c!,
          ),
          routerConfig: GoRouter(
            routes: [GoRoute(path: '/', builder: (_, _) => const HomeScreen())],
          ),
        ),
      ),
    );
  }

  final featured = find.byKey(const Key('productCard.featured'));
  final gridCards = find.byKey(const Key('productCard.surface'));

  testWidgets('first "for you" item is a wide card spanning 2 columns', (
    t,
  ) async {
    await pump(t);
    await t.pumpAndSettle();
    expect(featured, findsOneWidget);
    expect(
      find.descendant(of: featured, matching: find.text('Name1')),
      findsOneWidget,
    );
    // The rest stay in the 2-column grid: 4 cards, each half the width.
    expect(gridCards, findsNWidgets(4));
    final cell = t.getSize(gridCards.first).width;
    final wide = t.getSize(featured).width;
    expect(wide, closeTo(2 * cell + VendoraTokens.gridGap, 0.5));
    expect(
      find.descendant(of: gridCards, matching: find.text('Name1')),
      findsNothing,
    );
  });

  testWidgets('a single product still renders (featured only)', (t) async {
    await pump(t, count: 1);
    await t.pumpAndSettle();
    expect(featured, findsOneWidget);
    expect(gridCards, findsNothing);
  });

  testWidgets('featured card is tappable and has a quick-add', (t) async {
    await pump(t);
    await t.pumpAndSettle();
    expect(
      find.descendant(
        of: featured,
        matching: find.byKey(const Key('productCard.add')),
      ),
      findsOneWidget,
    );
  });

  testWidgets('promo is a 3-banner carousel with page dots', (t) async {
    await pump(t);
    await t.pumpAndSettle();
    expect(find.byType(PromoCarousel), findsOneWidget);
    expect(find.byKey(const Key('promoBanner')), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      expect(find.byKey(Key('promo.dot.$i')), findsOneWidget);
    }
    expect(find.text('home.promoTitle'), findsOneWidget);
    await t.pump(const Duration(seconds: 5, milliseconds: 100));
    await t.pumpAndSettle();
    expect(find.text('home.promo2Title'), findsOneWidget);
  });

  testWidgets('tiles, rail and grid enter once (stagger), then stay shown', (
    t,
  ) async {
    await pump(t);
    await t.pump(); // data in
    await t.pump(const Duration(milliseconds: 16));
    expect(find.byType(StaggeredEntrance), findsWidgets);
    final first = find.ancestor(
      of: find.byType(CategoryTile).first,
      matching: find.byType(StaggeredEntrance),
    );
    expect(first, findsOneWidget);
    await t.pumpAndSettle();
    for (final e in t.widgetList(
      find.descendant(
        of: find.byType(StaggeredEntrance),
        matching: find.byType(Opacity),
      ),
    )) {
      expect((e as Opacity).opacity, 1);
    }
    // Scroll away and back: nothing replays.
    await t.drag(find.byType(CustomScrollView), const Offset(0, -900));
    await t.pumpAndSettle();
    await t.drag(find.byType(CustomScrollView), const Offset(0, 900));
    await t.pump();
    for (final e in t.widgetList(
      find.descendant(
        of: find.byType(StaggeredEntrance),
        matching: find.byType(Opacity),
      ),
    )) {
      expect((e as Opacity).opacity, 1);
    }
  });

  testWidgets('reduced motion: content is shown at once, carousel is still', (
    t,
  ) async {
    await pump(t, reduced: true);
    await t.pump();
    await t.pump();
    for (final e in t.widgetList(
      find.descendant(
        of: find.byType(StaggeredEntrance),
        matching: find.byType(Opacity),
      ),
    )) {
      expect((e as Opacity).opacity, 1);
    }
    await t.pump(const Duration(seconds: 20));
    expect(find.text('home.promoTitle'), findsOneWidget);
  });
}
