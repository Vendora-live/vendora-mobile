import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/product_question.dart';
import 'package:vendora_mobile/core/models/review.dart';
import 'package:vendora_mobile/core/models/wishlist_item.dart';
import 'package:vendora_mobile/core/services/question_service.dart';
import 'package:vendora_mobile/core/services/review_service.dart';
import 'package:vendora_mobile/core/services/wishlist_service.dart';
import 'package:vendora_mobile/features/individual/products/product_questions_controller.dart';
import 'package:vendora_mobile/features/shared/providers/paged_list_notifier.dart';
import 'package:vendora_mobile/features/shared/providers/product_reviews_provider.dart';
import 'package:vendora_mobile/features/shared/providers/wishlist_provider.dart';

class MockReviewService extends Mock implements ReviewService {}

class MockQuestionService extends Mock implements QuestionService {}

class MockWishlistService extends Mock implements WishlistService {}

Review _r(int id) =>
    Review(id: id, productId: 1, starRating: 4, commentText: 'c$id');

PageableResponse<T> _page<T>(List<T> items, {required int pages}) =>
    PageableResponse(
      content: items,
      totalPages: pages,
      totalElements: items.length,
      pageNumber: 0,
    );

DioException _netError() => DioException(
  requestOptions: RequestOptions(path: '/x'),
  type: DioExceptionType.connectionError,
);

void main() {
  group('productReviewsProvider', () {
    late MockReviewService service;
    late ProviderContainer c;

    setUp(() {
      service = MockReviewService();
      c = ProviderContainer(
        overrides: [reviewServiceProvider.overrideWithValue(service)],
      );
      addTearDown(c.dispose);
    });

    // Stub first, then start listening (listening builds the notifier).
    Future<PagedState<Review>> load() {
      c.listen(productReviewsProvider(1), (_, _) {});
      return c.read(productReviewsProvider(1).future);
    }

    test('loads the first page; hasMore follows totalPages', () async {
      when(
        () => service.getProductReviews(1, page: 0),
      ).thenAnswer((_) async => _page([_r(1), _r(2)], pages: 2));

      final s = await load();

      expect(s.items.map((e) => e.id), [1, 2]);
      expect(s.hasMore, isTrue);
      expect(s.nextPage, 1);
    });

    test('single page: no more', () async {
      when(
        () => service.getProductReviews(1, page: 0),
      ).thenAnswer((_) async => _page([_r(1)], pages: 1));
      expect((await load()).hasMore, isFalse);
    });

    test('loadMore appends the next page', () async {
      when(
        () => service.getProductReviews(1, page: 0),
      ).thenAnswer((_) async => _page([_r(1)], pages: 2));
      when(
        () => service.getProductReviews(1, page: 1),
      ).thenAnswer((_) async => _page([_r(2)], pages: 2));
      await load();

      await c.read(productReviewsProvider(1).notifier).loadMore();

      final s = c.read(productReviewsProvider(1)).value!;
      expect(s.items.map((e) => e.id), [1, 2]);
      expect(s.hasMore, isFalse);
    });

    test('loadMore failure keeps the items and records the error', () async {
      when(
        () => service.getProductReviews(1, page: 0),
      ).thenAnswer((_) async => _page([_r(1)], pages: 2));
      when(() => service.getProductReviews(1, page: 1)).thenThrow(_netError());
      await load();

      await c.read(productReviewsProvider(1).notifier).loadMore();

      final s = c.read(productReviewsProvider(1)).value!;
      expect(s.items, hasLength(1));
      expect(s.loadMoreError, isA<DioException>());
      expect(s.isLoadingMore, isFalse);
    });

    test('first page failure is an AsyncError', () async {
      when(() => service.getProductReviews(1, page: 0)).thenThrow(_netError());
      await expectLater(load(), throwsA(isA<DioException>()));
    });
  });

  test('productQuestionsProvider loads questions', () async {
    final service = MockQuestionService();
    when(() => service.getProductQuestions(1, page: 0)).thenAnswer(
      (_) async => _page([
        const ProductQuestion(
          id: 1,
          productId: 1,
          questionText: 'q',
          answered: false,
        ),
      ], pages: 1),
    );
    final c = ProviderContainer(
      overrides: [questionServiceProvider.overrideWithValue(service)],
    );
    addTearDown(c.dispose);
    c.listen(productQuestionsProvider(1), (_, _) {});

    final s = await c.read(productQuestionsProvider(1).future);

    expect(s.items.single.questionText, 'q');
  });

  test('wishlistItemsProvider loads the favourites grid', () async {
    final service = MockWishlistService();
    when(() => service.getMyItems(page: 0)).thenAnswer(
      (_) async => _page([
        const WishlistItem(productId: 3, productName: 'P', unitPrice: 1),
      ], pages: 1),
    );
    final c = ProviderContainer(
      overrides: [wishlistServiceProvider.overrideWithValue(service)],
    );
    addTearDown(c.dispose);
    c.listen(wishlistItemsProvider(1), (_, _) {});

    final s = await c.read(wishlistItemsProvider(1).future);

    expect(s.items.single.productId, 3);
  });
}
