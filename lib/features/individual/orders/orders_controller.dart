import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/order.dart';
import '../../../core/services/order_service.dart';
import '../../shared/providers/auth_provider.dart';

class OrdersState {
  final List<Order> items;
  final int nextPage;
  final bool hasMore;
  final bool isLoadingMore;
  final Object? loadMoreError;

  const OrdersState({
    required this.items,
    required this.nextPage,
    required this.hasMore,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  OrdersState copyWith({
    List<Order>? items,
    int? nextPage,
    bool? hasMore,
    bool? isLoadingMore,
    Object? loadMoreError,
    bool clearError = false,
  }) => OrdersState(
    items: items ?? this.items,
    nextPage: nextPage ?? this.nextPage,
    hasMore: hasMore ?? this.hasMore,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    loadMoreError: clearError ? null : (loadMoreError ?? this.loadMoreError),
  );
}

class OrdersController extends AsyncNotifier<OrdersState> {
  @override
  Future<OrdersState> build() async {
    // User-scoped: login/logout/session expiry rebuilds this notifier.
    ref.watch(authProvider.select((u) => u?.userId));
    final result = await ref.read(orderServiceProvider).getOrders(page: 0);
    return OrdersState(
      items: result.content,
      nextPage: 1,
      hasMore: 1 < result.totalPages,
    );
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    try {
      await future;
    } catch (_) {
      // Error is exposed through the AsyncValue.
    }
  }

  /// Fetches the next page. On failure the loaded items are kept and the
  /// error is stored in [OrdersState.loadMoreError] (call again to retry).
  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || !current.hasMore || current.isLoadingMore) return;
    state = AsyncData(current.copyWith(isLoadingMore: true, clearError: true));
    try {
      final result = await ref
          .read(orderServiceProvider)
          .getOrders(page: current.nextPage);
      final next = current.nextPage + 1;
      state = AsyncData(
        current.copyWith(
          items: [...current.items, ...result.content],
          nextPage: next,
          hasMore: next < result.totalPages,
          isLoadingMore: false,
          clearError: true,
        ),
      );
    } catch (e) {
      state = AsyncData(
        current.copyWith(isLoadingMore: false, loadMoreError: e),
      );
    }
  }
}

final ordersProvider = AsyncNotifierProvider<OrdersController, OrdersState>(
  OrdersController.new,
);
