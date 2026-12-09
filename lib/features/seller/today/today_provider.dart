import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/store.dart';
import '../../../core/models/store_summary.dart';
import '../../../core/services/seller_service.dart';
import '../../../core/services/store_service.dart';
import '../../shared/providers/auth_provider.dart';

/// Today's numbers for the signed-in seller's store. Re-fetched every time
/// the screen returns.
final sellerSummaryProvider = FutureProvider.autoDispose<StoreSummary>((ref) {
  final storeId = ref.watch(authProvider)!.storeId!;
  return ref.watch(sellerServiceProvider).getSummary(storeId);
});

/// The store itself (name for the header). A failure only hides the name.
final sellerStoreProvider = FutureProvider.autoDispose<Store>((ref) {
  final storeId = ref.watch(authProvider)!.storeId!;
  return ref.watch(storeServiceProvider).getStore(storeId);
});

/// Review score of the store. A failure only hides the score line.
final sellerScoreProvider = FutureProvider.autoDispose<StoreScore>((ref) {
  final storeId = ref.watch(authProvider)!.storeId!;
  return ref.watch(storeServiceProvider).getScore(storeId);
});
