import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/api_response.dart';
import '../../../core/models/review.dart';
import '../../../core/models/store.dart';
import '../../../core/services/seller_service.dart';
import '../../../core/services/store_service.dart';
import '../../shared/providers/paged_list_notifier.dart';

/// Reviews of the store's products (family key = store id), paged.
final sellerProductReviewsProvider = AsyncNotifierProvider.autoDispose
    .family<SellerProductReviewsNotifier, PagedState<Review>, int>(
      SellerProductReviewsNotifier.new,
    );

class SellerProductReviewsNotifier extends PagedListNotifier<Review, int> {
  /// Total number of reviews on the server (all pages).
  int total = 0;

  @override
  Future<PageableResponse<Review>> fetchPage(int page) async {
    final result = await ref
        .read(sellerServiceProvider)
        .getProductReviews(arg, page: page);
    total = result.totalElements;
    return result;
  }
}

/// Reviews of the store itself (family key = store id), paged.
final sellerStoreReviewsProvider = AsyncNotifierProvider.autoDispose
    .family<SellerStoreReviewsNotifier, PagedState<StoreReview>, int>(
      SellerStoreReviewsNotifier.new,
    );

class SellerStoreReviewsNotifier extends PagedListNotifier<StoreReview, int> {
  @override
  Future<PageableResponse<StoreReview>> fetchPage(int page) =>
      ref.read(storeServiceProvider).getReviews(arg, page: page);
}

/// Overall store rating + review count for the store tab header.
final sellerStoreScoreProvider = FutureProvider.autoDispose
    .family<StoreScore, int>(
      (ref, storeId) => ref.read(storeServiceProvider).getScore(storeId),
    );
