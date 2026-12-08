import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/review_service.dart';
import '../../../core/services/store_service.dart';
import 'auth_provider.dart';

/// Products the user already reviewed. The backend allows one review per
/// product, so screens show "reviewed" instead of the write button.
/// Auto-dispose: refetched on each visit; invalidate after a new review.
final reviewedProductIdsProvider = FutureProvider.autoDispose<Set<int>>((
  ref,
) async {
  final userId = ref.watch(authProvider.select((u) => u?.userId));
  if (userId == null) return const <int>{};
  return ref.read(reviewServiceProvider).getMyReviewedProductIds();
});

/// Stores the user already rated (one store review per store).
final reviewedStoreIdsProvider = FutureProvider.autoDispose<Set<int>>((
  ref,
) async {
  final userId = ref.watch(authProvider.select((u) => u?.userId));
  if (userId == null) return const <int>{};
  return ref.read(storeServiceProvider).getMyReviewedStoreIds();
});
