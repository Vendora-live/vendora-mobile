import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/product.dart';
import 'package:vendora_mobile/core/models/review.dart';
import 'package:vendora_mobile/core/services/product_service.dart';
import 'package:vendora_mobile/core/services/review_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/individual/products/product_reviews_screen.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';
import 'package:vendora_mobile/features/shared/widgets/empty_state.dart';
import 'package:vendora_mobile/features/shared/widgets/error_retry_view.dart';
import 'package:vendora_mobile/features/shared/widgets/skeleton.dart';
import 'package:vendora_mobile/features/shared/widgets/verified_badge.dart';

import '../../../support/signed_in.dart';

class MockReviewService extends Mock implements ReviewService {}

class MockProductService extends Mock implements ProductService {}

PageableResponse<Review> _page(List<Review> r, {int pages = 1}) =>
    PageableResponse(
      content: r,
      totalPages: pages,
      totalElements: r.length,
      pageNumber: 0,
    );

Review _r(int id) => Review(
  id: id,
  productId: 7,
  reviewerName: 'R*** $id',
  starRating: 5,
  commentText: 'Comment $id',
  createdAt: DateTime(2026, 12, 1),
);

void main() {
  late MockReviewService service;
  late MockProductService products;

  setUp(() {
    service = MockReviewService();
    products = MockProductService();
    when(() => service.getMyReviewedProductIds()).thenAnswer((_) async => {});
    when(() => products.getProduct(7)).thenAnswer(
      (_) async =>
          Product(id: 7, name: 'Kulaklık', unitPrice: 5, stockQuantity: 1),
    );
  });

  Future<void> pump(WidgetTester t, {bool signedIn = false}) async {
    t.view.physicalSize = const Size(800, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          reviewServiceProvider.overrideWithValue(service),
          productServiceProvider.overrideWithValue(products),
          if (signedIn) ...signedInOverrides(),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const ProductReviewsScreen(productId: 7),
        ),
      ),
    );
    if (signedIn) {
      // The auth provider is lazy: let the stored session load first.
      await ProviderScope.containerOf(
        t.element(find.byType(ProductReviewsScreen)),
      ).read(authProvider.notifier).initFuture;
    }
  }

  testWidgets('loading shows skeletons', (t) async {
    final done = Completer<PageableResponse<Review>>();
    when(
      () => service.getProductReviews(7, page: 0),
    ).thenAnswer((_) => done.future);
    await pump(t);
    await t.pump();
    expect(find.byType(Skeleton), findsWidgets);
    done.complete(_page([]));
    await t.pumpAndSettle();
  });

  testWidgets('error shows retry which reloads', (t) async {
    var calls = 0;
    when(() => service.getProductReviews(7, page: 0)).thenAnswer((_) async {
      calls++;
      if (calls == 1) {
        throw DioException(
          requestOptions: RequestOptions(path: '/r'),
          type: DioExceptionType.connectionError,
        );
      }
      return _page([_r(1)]);
    });
    await pump(t);
    await t.pumpAndSettle();
    expect(find.byType(ErrorRetryView), findsOneWidget);

    await t.tap(find.text('common.retry'));
    await t.pumpAndSettle();
    expect(find.text('Comment 1'), findsOneWidget);
  });

  testWidgets('empty shows the empty state, write button still there', (
    t,
  ) async {
    when(
      () => service.getProductReviews(7, page: 0),
    ).thenAnswer((_) async => _page([]));
    await pump(t);
    await t.pumpAndSettle();
    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.byKey(const Key('reviews.write')), findsOneWidget);
  });

  testWidgets('data lists reviews with masked name and verified badge', (
    t,
  ) async {
    when(
      () => service.getProductReviews(7, page: 0),
    ).thenAnswer((_) async => _page([_r(1), _r(2)]));
    await pump(t);
    await t.pumpAndSettle();
    expect(find.text('Comment 1'), findsOneWidget);
    expect(find.text('Comment 2'), findsOneWidget);
    expect(find.text('R*** 1'), findsOneWidget);
    expect(find.text('R*** 2'), findsOneWidget);
    expect(find.byType(VerifiedBadge), findsNWidgets(2));
    expect(find.text('reviews.verifiedBuyer'), findsNWidgets(2));
  });

  testWidgets('scrolling to the end loads the next page', (t) async {
    when(
      () => service.getProductReviews(7, page: 0),
    ).thenAnswer((_) async => _page([_r(1)], pages: 2));
    when(
      () => service.getProductReviews(7, page: 1),
    ).thenAnswer((_) async => _page([_r(2)], pages: 2));
    await pump(t);
    await t.pumpAndSettle();
    expect(find.text('Comment 2'), findsOneWidget);
    verify(() => service.getProductReviews(7, page: 1)).called(1);
  });

  testWidgets('guest taps write: login prompt', (t) async {
    when(
      () => service.getProductReviews(7, page: 0),
    ).thenAnswer((_) async => _page([_r(1)]));
    await pump(t);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('reviews.write')));
    await t.pumpAndSettle();
    expect(find.text('auth.loginRequired'), findsOneWidget);
  });

  testWidgets('signed-in user taps write: review sheet opens', (t) async {
    when(
      () => service.getProductReviews(7, page: 0),
    ).thenAnswer((_) async => _page([_r(1)]));
    await pump(t, signedIn: true);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('reviews.write')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('sheet.productReview')), findsOneWidget);
  });

  testWidgets('already reviewed: done label instead of write button', (
    t,
  ) async {
    when(
      () => service.getProductReviews(7, page: 0),
    ).thenAnswer((_) async => _page([_r(1)]));
    when(() => service.getMyReviewedProductIds()).thenAnswer((_) async => {7});
    await pump(t, signedIn: true);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('reviews.write')), findsNothing);
    expect(find.byKey(const Key('reviews.reviewed')), findsOneWidget);
  });
}
