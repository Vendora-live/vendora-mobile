import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/product.dart';
import 'package:vendora_mobile/core/models/wishlist_item.dart';
import 'package:vendora_mobile/core/services/wishlist_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/individual/products/product_grid.dart';

import '../../../support/signed_in.dart';

class MockWishlistService extends Mock implements WishlistService {}

Product _p(int id) =>
    Product(id: id, name: 'Name$id', unitPrice: 5, stockQuantity: 3);

void main() {
  late MockWishlistService service;

  setUp(() {
    service = MockWishlistService();
    when(() => service.getMyProductIds()).thenAnswer((_) async => {1});
  });

  Future<void> pump(WidgetTester t, {bool signedIn = true}) async {
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          wishlistServiceProvider.overrideWithValue(service),
          if (signedIn) ...signedInOverrides(),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Row(
              children: [
                SizedBox(width: 170, child: ProductTile(product: _p(1))),
                SizedBox(width: 170, child: ProductTile(product: _p(2))),
              ],
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Finder heart(int i) => find.byKey(const Key('productCard.favorite')).at(i);

  testWidgets('hearts reflect the favourites of the signed-in user', (t) async {
    await pump(t);
    expect(
      find.descendant(
        of: heart(0),
        matching: find.byIcon(Icons.favorite_rounded),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: heart(1),
        matching: find.byIcon(Icons.favorite_border_rounded),
      ),
      findsOneWidget,
    );
  });

  testWidgets('tapping an outline heart favourites the product', (t) async {
    when(() => service.add(2)).thenAnswer(
      (_) async =>
          const WishlistItem(productId: 2, productName: 'p', unitPrice: 1),
    );
    await pump(t);
    await t.tap(heart(1));
    await t.pumpAndSettle();
    verify(() => service.add(2)).called(1);
    expect(
      find.descendant(
        of: heart(1),
        matching: find.byIcon(Icons.favorite_rounded),
      ),
      findsOneWidget,
    );
  });

  testWidgets('tapping a filled heart removes the favourite', (t) async {
    when(() => service.removeByProduct(1)).thenAnswer((_) async {});
    await pump(t);
    await t.tap(heart(0));
    await t.pumpAndSettle();
    verify(() => service.removeByProduct(1)).called(1);
  });

  testWidgets('failure rolls the heart back and shows a snackbar', (t) async {
    when(() => service.add(2)).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/w'),
        type: DioExceptionType.connectionError,
      ),
    );
    await pump(t);
    await t.tap(heart(1));
    await t.pumpAndSettle();
    expect(
      find.descendant(
        of: heart(1),
        matching: find.byIcon(Icons.favorite_border_rounded),
      ),
      findsOneWidget,
    );
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('guest tap opens the login prompt and sends nothing', (t) async {
    t.view.physicalSize = const Size(800, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await pump(t, signedIn: false);
    await t.tap(heart(1));
    await t.pumpAndSettle();
    expect(find.text('auth.loginRequired'), findsOneWidget);
    verifyNever(() => service.add(any()));
  });
}
