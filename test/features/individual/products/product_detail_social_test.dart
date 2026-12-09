import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/product.dart';
import 'package:vendora_mobile/core/models/product_question.dart';
import 'package:vendora_mobile/core/models/review.dart';
import 'package:vendora_mobile/core/models/wishlist_item.dart';
import 'package:vendora_mobile/core/services/product_service.dart';
import 'package:vendora_mobile/core/services/question_service.dart';
import 'package:vendora_mobile/core/services/review_service.dart';
import 'package:vendora_mobile/core/services/wishlist_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/individual/home/recently_viewed.dart';
import 'package:vendora_mobile/features/individual/products/product_detail_screen.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';

import '../../../support/signed_in.dart';

class MockProductService extends Mock implements ProductService {}

class MockReviewService extends Mock implements ReviewService {}

class MockQuestionService extends Mock implements QuestionService {}

class MockWishlistService extends Mock implements WishlistService {}

PageableResponse<T> _page<T>(List<T> items) => PageableResponse(
  content: items,
  totalPages: 1,
  totalElements: items.length,
  pageNumber: 0,
);

Review _r(int id) =>
    Review(id: id, productId: 7, starRating: 5, commentText: 'Comment $id');

void main() {
  late MockProductService products;
  late MockReviewService reviews;
  late MockQuestionService questions;
  late MockWishlistService wishlist;
  late List<String> pushed;

  setUp(() {
    pushed = [];
    products = MockProductService();
    reviews = MockReviewService();
    questions = MockQuestionService();
    wishlist = MockWishlistService();
    when(() => products.getProduct(7)).thenAnswer(
      (_) async => Product(
        id: 7,
        name: 'Kulaklık',
        unitPrice: 5,
        stockQuantity: 3,
        storeId: 2,
        storeName: 'TeknoMarket',
        averageRating: 4.5,
        reviewCount: 36,
      ),
    );
    when(
      () => reviews.getProductReviews(7, page: 0),
    ).thenAnswer((_) async => _page([_r(1), _r(2), _r(3), _r(4)]));
    when(() => questions.getProductQuestions(7, page: 0)).thenAnswer(
      (_) async => _page([
        const ProductQuestion(
          id: 1,
          productId: 7,
          questionText: 'Works with iPhone?',
          answerText: 'Yes',
          answered: true,
        ),
        const ProductQuestion(
          id: 2,
          productId: 7,
          questionText: 'Case included?',
          answered: false,
        ),
      ]),
    );
    when(() => wishlist.getMyProductIds()).thenAnswer((_) async => <int>{});
    when(
      () => reviews.getMyReviewedProductIds(),
    ).thenAnswer((_) async => <int>{});
  });

  Future<void> pump(WidgetTester t, {bool signedIn = true}) async {
    t.view.physicalSize = const Size(800, 3000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const ProductDetailScreen(productId: 7),
        ),
        GoRoute(
          path: '/individual/:rest(.*)',
          builder: (_, s) {
            pushed.add(s.uri.path);
            return const Scaffold(body: Text('pushed'));
          },
        ),
      ],
    );
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          productServiceProvider.overrideWithValue(products),
          reviewServiceProvider.overrideWithValue(reviews),
          questionServiceProvider.overrideWithValue(questions),
          wishlistServiceProvider.overrideWithValue(wishlist),
          if (signedIn) ...signedInOverrides(),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    if (signedIn) {
      await ProviderScope.containerOf(
        t.element(find.byType(ProductDetailScreen)),
      ).read(authProvider.notifier).initFuture;
    }
    await t.pumpAndSettle();
  }

  testWidgets('shows the heart top-right; tapping favourites the product', (
    t,
  ) async {
    when(() => wishlist.add(7)).thenAnswer(
      (_) async =>
          const WishlistItem(productId: 7, productName: 'p', unitPrice: 1),
    );
    await pump(t);
    final heart = find.byKey(const Key('detail.favorite'));
    expect(heart, findsOneWidget);
    expect(t.getTopLeft(heart).dx, greaterThan(400));

    await t.tap(heart);
    await t.pumpAndSettle();
    verify(() => wishlist.add(7)).called(1);
    expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
  });

  testWidgets('guest heart tap opens the login prompt', (t) async {
    await pump(t, signedIn: false);
    await t.tap(find.byKey(const Key('detail.favorite')));
    await t.pumpAndSettle();
    expect(find.text('auth.loginRequired'), findsOneWidget);
  });

  testWidgets('rating summary opens all reviews', (t) async {
    await pump(t);
    expect(find.byKey(const Key('detail.rating')), findsOneWidget);
    await t.tap(find.byKey(const Key('detail.rating')));
    await t.pumpAndSettle();
    expect(pushed, ['/individual/products/7/reviews']);
  });

  testWidgets('first 3 reviews only, see-all opens the reviews page', (
    t,
  ) async {
    await pump(t);
    expect(find.text('Comment 1'), findsOneWidget);
    expect(find.text('Comment 3'), findsOneWidget);
    expect(find.text('Comment 4'), findsNothing);
    await t.ensureVisible(find.byKey(const Key('detail.seeAllReviews')));
    await t.tap(find.byKey(const Key('detail.seeAllReviews')));
    await t.pumpAndSettle();
    expect(pushed.single, '/individual/products/7/reviews');
  });

  testWidgets('write a review: guest login prompt, user gets the sheet', (
    t,
  ) async {
    await pump(t, signedIn: false);
    await t.ensureVisible(find.byKey(const Key('detail.writeReview')));
    await t.tap(find.byKey(const Key('detail.writeReview')));
    await t.pumpAndSettle();
    expect(find.text('auth.loginRequired'), findsOneWidget);
  });

  testWidgets('already reviewed: a done label instead of "write a review"', (
    t,
  ) async {
    when(() => reviews.getMyReviewedProductIds()).thenAnswer((_) async => {7});
    await pump(t);
    expect(find.byKey(const Key('detail.writeReview')), findsNothing);
    expect(find.byKey(const Key('detail.reviewed')), findsOneWidget);
  });

  testWidgets('write a review opens the sheet for a signed-in user', (t) async {
    await pump(t);
    await t.ensureVisible(find.byKey(const Key('detail.writeReview')));
    await t.tap(find.byKey(const Key('detail.writeReview')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('sheet.productReview')), findsOneWidget);
  });

  testWidgets('questions: answered + pending, see-all and ask', (t) async {
    await pump(t);
    expect(find.text('Works with iPhone?'), findsOneWidget);
    expect(find.text('Yes'), findsOneWidget);
    expect(find.text('questions.pending'), findsOneWidget);

    await t.ensureVisible(find.byKey(const Key('detail.askQuestion')));
    await t.tap(find.byKey(const Key('detail.askQuestion')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('sheet.askQuestion')), findsOneWidget);
  });

  testWidgets('see all questions opens the questions page', (t) async {
    await pump(t);
    await t.ensureVisible(find.byKey(const Key('detail.seeAllQuestions')));
    await t.tap(find.byKey(const Key('detail.seeAllQuestions')));
    await t.pumpAndSettle();
    expect(pushed.single, '/individual/products/7/questions');
  });

  testWidgets('store chip opens the store page', (t) async {
    await pump(t);
    await t.tap(find.byKey(const Key('detail.store')));
    await t.pumpAndSettle();
    expect(pushed.single, '/individual/stores/2');
  });

  testWidgets('opening a product records it as recently viewed', (t) async {
    SharedPreferences.setMockInitialValues({});
    await pump(t, signedIn: false);
    final c = ProviderScope.containerOf(
      t.element(find.byType(ProductDetailScreen)),
    );
    final recent = await c.read(recentlyViewedProvider.future);
    expect(recent.map((p) => p.id), [7]);
    expect(recent.single.name, 'Kulaklık');
    final saved = (await SharedPreferences.getInstance()).getString(
      recentlyViewedKey,
    );
    expect(saved, contains('Kulaklık'));
  });
}
