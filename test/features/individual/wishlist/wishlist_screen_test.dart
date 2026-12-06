import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/wishlist_item.dart';
import 'package:vendora_mobile/core/services/cart_service.dart';
import 'package:vendora_mobile/core/services/wishlist_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/individual/wishlist/wishlist_screen.dart';
import 'package:vendora_mobile/features/shared/widgets/empty_state.dart';
import 'package:vendora_mobile/features/shared/widgets/error_retry_view.dart';
import 'package:vendora_mobile/features/shared/widgets/product_card.dart';
import 'package:vendora_mobile/features/shared/widgets/skeleton.dart';

import '../../../support/signed_in.dart';

class MockWishlistService extends Mock implements WishlistService {}

class MockCartService extends Mock implements CartService {}

WishlistItem _i(int id, {int stock = 3}) => WishlistItem(
  productId: id,
  productName: 'Item$id',
  unitPrice: 10,
  storeName: 'Shop',
  stockQuantity: stock,
);

PageableResponse<WishlistItem> _page(List<WishlistItem> items) =>
    PageableResponse(
      content: items,
      totalPages: 1,
      totalElements: items.length,
      pageNumber: 0,
    );

void main() {
  late MockWishlistService service;

  setUp(() {
    service = MockWishlistService();
    when(() => service.getMyProductIds()).thenAnswer((_) async => {1, 2});
  });

  Future<void> pump(WidgetTester t, {bool signedIn = true}) async {
    t.view.physicalSize = const Size(800, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          wishlistServiceProvider.overrideWithValue(service),
          cartServiceProvider.overrideWithValue(MockCartService()),
          if (signedIn) ...signedInOverrides(),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const WishlistScreen(),
        ),
      ),
    );
  }

  testWidgets('guest sees a login prompt state, no request', (t) async {
    await pump(t, signedIn: false);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('wishlist.guest')), findsOneWidget);
    verifyNever(() => service.getMyItems(page: any(named: 'page')));
  });

  testWidgets('loading shows skeletons', (t) async {
    final done = Completer<PageableResponse<WishlistItem>>();
    when(() => service.getMyItems(page: 0)).thenAnswer((_) => done.future);
    await pump(t);
    await t.pump();
    expect(find.byType(Skeleton), findsWidgets);
    done.complete(_page([]));
    await t.pumpAndSettle();
  });

  testWidgets('error shows retry', (t) async {
    var calls = 0;
    when(() => service.getMyItems(page: 0)).thenAnswer((_) async {
      if (++calls == 1) {
        throw DioException(
          requestOptions: RequestOptions(path: '/w'),
          type: DioExceptionType.connectionError,
        );
      }
      return _page([_i(1)]);
    });
    await pump(t);
    await t.pumpAndSettle();
    expect(find.byType(ErrorRetryView), findsOneWidget);
    await t.tap(find.text('common.retry'));
    await t.pumpAndSettle();
    expect(find.text('Item1'), findsOneWidget);
  });

  testWidgets('empty shows the empty state', (t) async {
    when(() => service.getMyItems(page: 0)).thenAnswer((_) async => _page([]));
    await pump(t);
    await t.pumpAndSettle();
    expect(find.byType(EmptyState), findsOneWidget);
  });

  testWidgets('data shows a card per favourite with a filled heart', (
    t,
  ) async {
    when(
      () => service.getMyItems(page: 0),
    ).thenAnswer((_) async => _page([_i(1), _i(2)]));
    await pump(t);
    await t.pumpAndSettle();
    expect(find.byType(ProductCard), findsNWidgets(2));
    expect(find.byIcon(Icons.favorite_rounded), findsNWidgets(2));
  });

  testWidgets('removing via the heart drops the card at once', (t) async {
    when(
      () => service.getMyItems(page: 0),
    ).thenAnswer((_) async => _page([_i(1), _i(2)]));
    when(() => service.removeByProduct(1)).thenAnswer((_) async {
      when(
        () => service.getMyItems(page: 0),
      ).thenAnswer((_) async => _page([_i(2)]));
    });
    await pump(t);
    await t.pumpAndSettle();

    await t.tap(find.byKey(const Key('productCard.favorite')).first);
    await t.pumpAndSettle();

    expect(find.text('Item1'), findsNothing);
    expect(find.text('Item2'), findsOneWidget);
    verify(() => service.removeByProduct(1)).called(1);
  });
}
