import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/product.dart';
import 'package:vendora_mobile/core/services/auth_service.dart';
import 'package:vendora_mobile/core/services/product_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/core/utils/image_url.dart';
import 'package:vendora_mobile/features/individual/products/product_detail_screen.dart';
import 'package:vendora_mobile/features/individual/products/product_grid.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';
import 'package:vendora_mobile/features/shared/widgets/product_card.dart';

import '../../../support/fake_token_storage.dart';
import 'test_app.dart';
import '../../../support/social_overrides.dart';

class MockProductService extends Mock implements ProductService {}

class MockAuthService extends Mock implements AuthService {}

Product _p(int id, {List<ProductImage> images = const []}) => Product(
  id: id,
  name: 'Name$id',
  unitPrice: 5,
  stockQuantity: 3,
  images: images,
);

Iterable<Hero> _heroes(WidgetTester t) => t.widgetList<Hero>(find.byType(Hero));

void main() {
  test('tag is product-<id>-image, optionally prefixed by a scope', () {
    expect(productHeroTag(7), 'product-7-image');
    expect(productHeroTag(7, scope: 'home-rail'), 'home-rail-product-7-image');
  });

  for (final v in ProductCardVariant.values) {
    testWidgets('$v card wraps its image in a Hero (placeholder works)', (
      t,
    ) async {
      await t.pumpWidget(
        wrapApp(
          SizedBox(
            width: 360,
            child: ProductCard(
              variant: v,
              name: 'N',
              price: 1,
              image: const NoImageSource(), // neutral placeholder inside Hero
              heroTag: 'tag-1',
            ),
          ),
        ),
      );
      expect(_heroes(t).map((h) => h.tag), ['tag-1']);
      expect(
        find.descendant(
          of: find.byType(Hero),
          matching: find.byIcon(Icons.image_not_supported_outlined),
        ),
        findsOneWidget,
      );
    });
  }

  testWidgets('no heroTag means no Hero', (t) async {
    await t.pumpWidget(
      wrapApp(
        const SizedBox(
          width: 160,
          child: ProductCard(name: 'N', price: 1, image: NoImageSource()),
        ),
      ),
    );
    expect(find.byType(Hero), findsNothing);
  });

  group('card -> detail', () {
    late MockProductService service;
    setUp(() {
      service = MockProductService();
      when(() => service.getProduct(any())).thenAnswer((i) async {
        final id = i.positionalArguments.single as int;
        return _p(
          id,
          images: [
            ProductImage(id: 1, imageUrl: 'categories/x.jfif', isPrimary: true),
            ProductImage(
              id: 2,
              imageUrl: 'categories/y.jfif',
              isPrimary: false,
            ),
          ],
        );
      });
    });

    List<Override> overrides() => [
      productServiceProvider.overrideWithValue(service),
      authProvider.overrideWith(
        (ref) => AuthNotifier(MockAuthService(), FakeTokenStorage()),
      ),
      ...emptySocialOverrides(),
    ];

    testWidgets('tile and detail use the same tag (scoped and default)', (
      t,
    ) async {
      String? pushedTag;
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Column(
              children: [
                SizedBox(
                  width: 160,
                  height: 300,
                  child: ProductTile(
                    key: const Key('scoped'),
                    product: _p(5),
                    heroScope: 'home-grid',
                  ),
                ),
                SizedBox(
                  width: 160,
                  height: 300,
                  child: ProductTile(key: const Key('plain'), product: _p(5)),
                ),
              ],
            ),
          ),
          GoRoute(
            path: '/individual/products/:id',
            builder: (_, s) {
              pushedTag = s.extra as String?;
              return ProductDetailScreen(
                productId: 5,
                heroTag: s.extra as String?,
              );
            },
          ),
        ],
      );
      await t.pumpWidget(
        ProviderScope(
          overrides: overrides(),
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      // Distinct tags on the same route: rail/grid copies never collide.
      expect(_heroes(t).map((h) => h.tag).toSet(), {
        'home-grid-product-5-image',
        'product-5-image',
      });

      await t.tap(find.byKey(const Key('scoped')));
      await t.pumpAndSettle();
      expect(pushedTag, 'home-grid-product-5-image');
      // First gallery image carries the tag the card sent.
      expect(_heroes(t).map((h) => h.tag), contains(pushedTag));
      expect(
        _heroes(t).where((h) => h.tag == 'home-grid-product-5-image'),
        hasLength(1),
      );
    });

    testWidgets('detail without a tag falls back to product-<id>-image', (
      t,
    ) async {
      await t.pumpWidget(
        ProviderScope(
          overrides: overrides(),
          child: MaterialApp(
            theme: AppTheme.light,
            home: const ProductDetailScreen(productId: 5),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(_heroes(t).map((h) => h.tag), ['product-5-image']);
    });

    testWidgets('detail with no images still wraps the fallback in a Hero', (
      t,
    ) async {
      when(() => service.getProduct(any())).thenAnswer((_) async => _p(5));
      await t.pumpWidget(
        ProviderScope(
          overrides: overrides(),
          child: MaterialApp(
            theme: AppTheme.light,
            home: const ProductDetailScreen(productId: 5, heroTag: 'x'),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(_heroes(t).map((h) => h.tag), ['x']);
    });

    testWidgets(
      'detail skeleton already holds the Hero (target during fetch)',
      (t) async {
        final never = Completer<Product>();
        when(() => service.getProduct(any())).thenAnswer((_) => never.future);
        await t.pumpWidget(
          ProviderScope(
            overrides: overrides(),
            child: MaterialApp(
              theme: AppTheme.light,
              home: const ProductDetailScreen(productId: 5, heroTag: 'x'),
            ),
          ),
        );
        await t.pump();
        expect(_heroes(t).map((h) => h.tag), ['x']);
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(hours: 2));
      },
    );
  });
}
