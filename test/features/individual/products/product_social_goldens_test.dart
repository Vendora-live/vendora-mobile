import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/product.dart';
import 'package:vendora_mobile/core/models/product_question.dart';
import 'package:vendora_mobile/core/models/review.dart';
import 'package:vendora_mobile/core/models/wishlist_item.dart';
import 'package:vendora_mobile/core/services/auth_service.dart';
import 'package:vendora_mobile/core/services/wishlist_service.dart';
import 'package:vendora_mobile/features/individual/products/ask_question_sheet.dart';
import 'package:vendora_mobile/features/individual/products/product_detail_screen.dart';
import 'package:vendora_mobile/features/individual/products/product_questions_controller.dart';
import 'package:vendora_mobile/features/individual/products/product_questions_screen.dart';
import 'package:vendora_mobile/features/individual/products/product_reviews_screen.dart';
import 'package:vendora_mobile/features/individual/products/products_controller.dart';
import 'package:vendora_mobile/features/individual/wishlist/wishlist_screen.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';
import 'package:vendora_mobile/features/shared/providers/paged_list_notifier.dart';
import 'package:vendora_mobile/features/shared/providers/product_reviews_provider.dart';
import 'package:vendora_mobile/features/shared/providers/wishlist_provider.dart';
import 'package:vendora_mobile/features/shared/sheets/product_review_sheet.dart';

import '../../../support/fake_token_storage.dart';
import '../../../support/golden_screen.dart' as g;

class _MockAuthService extends Mock implements AuthService {}

class _MockWishlistService extends Mock implements WishlistService {}

const _i18n = ['test/support/phase3_c_i18n.json'];

final _reviews = [
  Review(
    id: 1,
    productId: 1,
    starRating: 5,
    commentText:
        'Noise cancelling works even on the metro, battery lasts two days.',
    createdAt: DateTime(2026, 12, 3),
  ),
  Review(
    id: 2,
    productId: 1,
    starRating: 4,
    commentText: 'Great sound, a bit tight over the ears.',
    createdAt: DateTime(2026, 11, 28),
  ),
  Review(id: 3, productId: 1, starRating: 3, createdAt: DateTime(2026, 11, 20)),
];

const _questions = [
  ProductQuestion(
    id: 1,
    productId: 1,
    questionText: 'Does it work with iPhone?',
    answerText: 'Yes, Bluetooth 5.3 works with every phone.',
    answered: true,
  ),
  ProductQuestion(
    id: 2,
    productId: 1,
    questionText: 'Is a case included in the box?',
    answered: false,
  ),
];

class _FakeReviews extends ProductReviewsNotifier {
  @override
  Future<PagedState<Review>> build(int arg) async =>
      PagedState(items: _reviews);
}

class _FakeQuestions extends ProductQuestionsNotifier {
  @override
  Future<PagedState<ProductQuestion>> build(int arg) async =>
      PagedState(items: _questions);
}

class _FakeEmptyReviews extends ProductReviewsNotifier {
  @override
  Future<PagedState<Review>> build(int arg) async => const PagedState();
}

class _FakeDetail extends ProductDetailNotifier {
  @override
  Future<Product> build(int arg) async => Product(
    id: 1,
    name: 'Wireless headphones ANC Pro',
    unitPrice: 1249.9,
    stockQuantity: 5,
    storeId: 2,
    storeName: 'TeknoMarket',
    categoryName: 'Electronics',
    averageRating: 4.5,
    reviewCount: 36,
    description: 'Comfortable over-ear headphones with long battery life.',
  );
}

class _FakeWishlistItems extends WishlistItemsNotifier {
  @override
  Future<PagedState<WishlistItem>> build(int arg) async => PagedState(
    items: [
      for (var i = 1; i <= 4; i++)
        WishlistItem(
          productId: i,
          productName: 'Favourite product $i',
          unitPrice: 199.5 * i,
          categoryName: i.isEven ? 'Electronics' : 'Furniture',
          storeName: 'Acme Store',
          stockQuantity: 3,
        ),
    ],
  );
}

class _FakeIds extends WishlistIdsNotifier {
  @override
  Future<Set<int>> build() async => {1, 2, 3, 4};
}

List<Override> _auth() => [
  authProvider.overrideWith(
    (ref) => AuthNotifier(_MockAuthService(), FakeTokenStorage()),
  ),
  wishlistServiceProvider.overrideWithValue(_MockWishlistService()),
];

// Signed-in user, so the favourites grid (not the guest state) shows.
List<Override> _signedIn() => [
  authProvider.overrideWith(
    (ref) => AuthNotifier(
      _MockAuthService(),
      FakeTokenStorage()
        ..meta = {'userId': 1, 'email': 'a@b.c', 'role': 'INDIVIDUAL'},
    ),
  ),
  wishlistServiceProvider.overrideWithValue(_MockWishlistService()),
];

void main() {
  final social = [
    productReviewsProvider.overrideWith(_FakeReviews.new),
    productQuestionsProvider.overrideWith(_FakeQuestions.new),
  ];

  g.screenGolden(
    'product_detail_social',
    () => const ProductDetailScreen(productId: 1),
    height: 1500,
    extraI18n: _i18n,
    overrides: [
      ..._auth(),
      ...social,
      productDetailProvider.overrideWith(_FakeDetail.new),
    ],
  );

  g.screenGolden(
    'product_reviews_screen',
    () => const ProductReviewsScreen(productId: 1),
    extraI18n: _i18n,
    overrides: [
      ..._auth(),
      productReviewsProvider.overrideWith(_FakeReviews.new),
    ],
  );

  g.screenGolden(
    'product_reviews_screen_empty',
    () => const ProductReviewsScreen(productId: 1),
    extraI18n: _i18n,
    overrides: [
      ..._auth(),
      productReviewsProvider.overrideWith(_FakeEmptyReviews.new),
    ],
  );

  g.screenGolden(
    'product_questions_screen',
    () => const ProductQuestionsScreen(productId: 1),
    extraI18n: _i18n,
    overrides: [
      ..._auth(),
      productQuestionsProvider.overrideWith(_FakeQuestions.new),
    ],
  );

  g.screenGolden(
    'wishlist_screen',
    () => const WishlistScreen(),
    extraI18n: _i18n,
    overrides: [
      ..._signedIn(),
      wishlistIdsProvider.overrideWith(_FakeIds.new),
      wishlistItemsProvider.overrideWith(_FakeWishlistItems.new),
    ],
  );

  g.screenGolden(
    'wishlist_screen_guest',
    () => const WishlistScreen(),
    extraI18n: _i18n,
    overrides: _auth(),
  );

  g.screenGolden(
    'product_review_sheet',
    () => const Scaffold(
      bottomSheet: ProductReviewSheet(
        productId: 1,
        productName: 'Wireless headphones ANC Pro',
      ),
    ),
    extraI18n: _i18n,
    overrides: _auth(),
  );

  g.screenGolden(
    'ask_question_sheet',
    () => const Scaffold(
      bottomSheet: AskQuestionSheet(
        productId: 1,
        productName: 'Wireless headphones ANC Pro',
      ),
    ),
    extraI18n: _i18n,
    overrides: _auth(),
  );
}
