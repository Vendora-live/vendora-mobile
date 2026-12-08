import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/product_question.dart';
import 'package:vendora_mobile/core/models/review.dart';
import 'package:vendora_mobile/core/services/question_service.dart';
import 'package:vendora_mobile/core/services/review_service.dart';
import 'package:vendora_mobile/core/services/wishlist_service.dart';

class _MockReviewService extends Mock implements ReviewService {}

class _MockQuestionService extends Mock implements QuestionService {}

class _MockWishlistService extends Mock implements WishlistService {}

/// Reviews, Q&A and favourites services that answer "nothing yet", so screens
/// that embed those sections (product detail, product cards) never reach the
/// network in tests.
List<Override> emptySocialOverrides() {
  final reviews = _MockReviewService();
  final questions = _MockQuestionService();
  final wishlist = _MockWishlistService();
  when(
    () => reviews.getProductReviews(any(), page: any(named: 'page')),
  ).thenAnswer(
    (_) async => PageableResponse<Review>(
      content: const [],
      totalPages: 0,
      totalElements: 0,
      pageNumber: 0,
    ),
  );
  when(
    () => questions.getProductQuestions(any(), page: any(named: 'page')),
  ).thenAnswer(
    (_) async => PageableResponse<ProductQuestion>(
      content: const [],
      totalPages: 0,
      totalElements: 0,
      pageNumber: 0,
    ),
  );
  when(() => wishlist.getMyProductIds()).thenAnswer((_) async => <int>{});
  when(
    () => reviews.getMyReviewedProductIds(),
  ).thenAnswer((_) async => <int>{});
  return [
    reviewServiceProvider.overrideWithValue(reviews),
    questionServiceProvider.overrideWithValue(questions),
    wishlistServiceProvider.overrideWithValue(wishlist),
  ];
}
