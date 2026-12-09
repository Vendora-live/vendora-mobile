import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/review.dart';
import 'package:vendora_mobile/core/models/store.dart';
import 'package:vendora_mobile/core/services/seller_service.dart';
import 'package:vendora_mobile/core/services/store_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/seller/reviews/seller_reviews_screen.dart';
import 'package:vendora_mobile/core/theme/seller_theme.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';
import 'package:vendora_mobile/features/shared/widgets/empty_state.dart';
import 'package:vendora_mobile/features/shared/widgets/error_retry_view.dart';

import '../../../support/signed_in.dart';

class MockSellerService extends Mock implements SellerService {}

class MockStoreService extends Mock implements StoreService {}

Review _r(int id, {String? productName}) => Review(
  id: id,
  productName: productName,
  productId: 9,
  reviewerName: 'R*** $id',
  starRating: 4,
  commentText: 'Product comment $id',
  createdAt: DateTime(2026, 12, 1),
);

StoreReview _sr(int id) => StoreReview(
  id: id,
  storeId: 7,
  reviewerName: 'S*** $id',
  deliveryRating: 5,
  communicationRating: 4,
  packagingRating: 5,
  averageRating: 4.7,
  commentText: 'Store comment $id',
  createdAt: DateTime(2026, 12, 2),
);

PageableResponse<T> _page<T>(List<T> items) => PageableResponse(
  content: items,
  totalPages: 1,
  totalElements: items.length,
  pageNumber: 0,
);

DioException _networkError() => DioException(
  requestOptions: RequestOptions(path: '/x'),
  type: DioExceptionType.connectionError,
);

void main() {
  late MockSellerService seller;
  late MockStoreService stores;

  setUp(() {
    seller = MockSellerService();
    stores = MockStoreService();
    when(
      () => seller.getProductReviews(
        7,
        page: any(named: 'page'),
        size: any(named: 'size'),
      ),
    ).thenAnswer((_) async => _page([_r(1), _r(2)]));
    when(
      () => stores.getReviews(
        7,
        page: any(named: 'page'),
        size: any(named: 'size'),
      ),
    ).thenAnswer((_) async => _page([_sr(1)]));
    when(
      () => stores.getScore(7),
    ).thenAnswer((_) async => const StoreScore(overall: 4.6, totalReviews: 31));
  });

  Future<void> pump(WidgetTester t, {int initialTab = 0}) async {
    t.view.physicalSize = const Size(800, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final container = ProviderContainer(
      overrides: [
        sellerServiceProvider.overrideWithValue(seller),
        storeServiceProvider.overrideWithValue(stores),
        ...signedInOverrides(role: 'CORPORATE', storeId: 7),
      ],
    );
    addTearDown(container.dispose);
    await container.read(authProvider.notifier).initFuture;
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: sellerTheme(AppTheme.light),
          home: SellerReviewsScreen(initialTab: initialTab),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('product tab lists product reviews with a header', (t) async {
    await pump(t);
    expect(find.text('Product comment 1'), findsOneWidget);
    expect(find.text('Product comment 2'), findsOneWidget);
    expect(find.text('R*** 1'), findsOneWidget);
    expect(find.text('Store comment 1'), findsNothing);
    expect(find.textContaining('seller.reviews.avgProduct'), findsOneWidget);
  });

  testWidgets('product reviews show the product name when present', (t) async {
    when(
      () => seller.getProductReviews(
        7,
        page: any(named: 'page'),
        size: any(named: 'size'),
      ),
    ).thenAnswer((_) async => _page([_r(1, productName: 'Desk Lamp'), _r(2)]));
    await pump(t);
    expect(find.text('Desk Lamp'), findsOneWidget);
    expect(find.text('Product comment 2'), findsOneWidget);
  });

  testWidgets('store tab lists store reviews with the score header', (t) async {
    await pump(t);
    await t.tap(find.text('seller.reviews.store'));
    await t.pumpAndSettle();
    expect(find.text('Store comment 1'), findsOneWidget);
    expect(find.text('Product comment 1'), findsNothing);
    expect(find.textContaining('seller.reviews.avgStore'), findsOneWidget);
    expect(find.textContaining('4.6'), findsWidgets);
  });

  testWidgets('initialTab 1 opens the store reviews', (t) async {
    await pump(t, initialTab: 1);
    expect(find.text('Store comment 1'), findsOneWidget);
  });

  testWidgets('reviews screen has no reply or delete actions', (t) async {
    await pump(t);
    for (final tab in [0, 1]) {
      if (tab == 1) {
        await t.tap(find.text('seller.reviews.store'));
        await t.pumpAndSettle();
      }
      expect(find.byType(TextField), findsNothing);
      expect(find.byType(IconButton), findsNothing);
      expect(find.byType(FilledButton), findsNothing);
      expect(find.byType(OutlinedButton), findsNothing);
      expect(find.byType(TextButton), findsNothing);
      expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
      expect(find.byIcon(Icons.delete_outline), findsNothing);
      expect(find.byIcon(Icons.reply_rounded), findsNothing);
      expect(find.byIcon(Icons.reply), findsNothing);
      expect(find.textContaining('reply', findRichText: true), findsNothing);
      expect(find.textContaining('delete', findRichText: true), findsNothing);
    }
    expect(find.text('seller.reviews.readOnly'), findsOneWidget);
  });

  testWidgets('network error shows retry which reloads', (t) async {
    var calls = 0;
    when(
      () => seller.getProductReviews(
        7,
        page: any(named: 'page'),
        size: any(named: 'size'),
      ),
    ).thenAnswer((_) async {
      calls++;
      if (calls == 1) throw _networkError();
      return _page([_r(1)]);
    });
    await pump(t);
    expect(find.byType(ErrorRetryView), findsOneWidget);
    await t.tap(find.text('common.retry'));
    await t.pumpAndSettle();
    expect(find.text('Product comment 1'), findsOneWidget);
  });

  testWidgets('no reviews shows a friendly empty state', (t) async {
    when(
      () => seller.getProductReviews(
        7,
        page: any(named: 'page'),
        size: any(named: 'size'),
      ),
    ).thenAnswer((_) async => _page<Review>([]));
    await pump(t);
    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.text('seller.reviews.empty'), findsOneWidget);
  });

  testWidgets('a failing score does not hide the store reviews', (t) async {
    when(() => stores.getScore(7)).thenThrow(_networkError());
    await pump(t, initialTab: 1);
    expect(find.text('Store comment 1'), findsOneWidget);
    expect(find.byType(ErrorRetryView), findsNothing);
  });
}
