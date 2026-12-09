import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/order.dart';
import '../../../core/services/seller_service.dart';
import '../../shared/providers/auth_provider.dart';

const int sellerOrdersPageSize = 20;

class SellerOrdersState {
  final List<Order> items;
  final int nextPage;
  final bool hasMore;
  final Object? loadMoreError;

  const SellerOrdersState({
    required this.items,
    required this.nextPage,
    required this.hasMore,
    this.loadMoreError,
  });
}

/// Sub-orders of the signed-in seller's store, paged. Auto-disposed so a
/// revisit shows fresh statuses (the buyer-side flow changes them too).
class SellerOrdersController
    extends AutoDisposeAsyncNotifier<SellerOrdersState> {
  bool _loadingMore = false;

  int get _storeId => ref.read(authProvider)!.storeId!;

  @override
  Future<SellerOrdersState> build() async {
    final storeId = ref.watch(authProvider.select((u) => u?.storeId))!;
    final result = await ref
        .read(sellerServiceProvider)
        .getStoreOrders(storeId, page: 0, size: sellerOrdersPageSize);
    return SellerOrdersState(
      items: result.content,
      nextPage: 1,
      hasMore: 1 < result.totalPages,
    );
  }

  /// Fetches the next page. On failure the loaded items stay and the error
  /// is kept in [SellerOrdersState.loadMoreError] (call again to retry).
  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || !current.hasMore || _loadingMore) return;
    _loadingMore = true;
    try {
      final result = await ref
          .read(sellerServiceProvider)
          .getStoreOrders(
            _storeId,
            page: current.nextPage,
            size: sellerOrdersPageSize,
          );
      final next = current.nextPage + 1;
      state = AsyncData(
        SellerOrdersState(
          items: [...current.items, ...result.content],
          nextPage: next,
          hasMore: next < result.totalPages,
        ),
      );
    } catch (e) {
      state = AsyncData(
        SellerOrdersState(
          items: current.items,
          nextPage: current.nextPage,
          hasMore: current.hasMore,
          loadMoreError: e,
        ),
      );
    } finally {
      _loadingMore = false;
    }
  }
}

final sellerOrdersProvider =
    AsyncNotifierProvider.autoDispose<
      SellerOrdersController,
      SellerOrdersState
    >(SellerOrdersController.new);
