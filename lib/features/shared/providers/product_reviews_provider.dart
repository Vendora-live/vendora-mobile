import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/api_response.dart';
import '../../../core/models/review.dart';
import '../../../core/services/review_service.dart';
import 'paged_list_notifier.dart';

/// Reviews of one product (family key = product id). The detail screen shows
/// the first few of these items, the reviews screen all pages; invalidating
/// it after a new review refreshes both.
final productReviewsProvider = AsyncNotifierProvider.autoDispose
    .family<ProductReviewsNotifier, PagedState<Review>, int>(
      ProductReviewsNotifier.new,
    );

class ProductReviewsNotifier extends PagedListNotifier<Review, int> {
  @override
  Future<PageableResponse<Review>> fetchPage(int page) =>
      ref.read(reviewServiceProvider).getProductReviews(arg, page: page);
}
