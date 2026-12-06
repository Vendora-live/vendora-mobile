import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/refund.dart';
import '../../../core/services/refund_service.dart';
import '../../shared/providers/auth_provider.dart';

class RefundsState {
  final List<RefundRequest> items;
  final int nextPage;
  final bool hasMore;
  final bool isLoadingMore;
  final Object? loadMoreError;

  const RefundsState({
    required this.items,
    required this.nextPage,
    required this.hasMore,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  RefundsState copyWith({
    List<RefundRequest>? items,
    int? nextPage,
    bool? hasMore,
    bool? isLoadingMore,
    Object? loadMoreError,
    bool clearError = false,
  }) => RefundsState(
    items: items ?? this.items,
    nextPage: nextPage ?? this.nextPage,
    hasMore: hasMore ?? this.hasMore,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    loadMoreError: clearError ? null : (loadMoreError ?? this.loadMoreError),
  );
}

/// Paged "My refunds".
class RefundsController extends AsyncNotifier<RefundsState> {
  @override
  Future<RefundsState> build() async {
    // User-scoped: login/logout/session expiry rebuilds this notifier.
    ref.watch(authProvider.select((u) => u?.userId));
    final result = await ref.read(refundServiceProvider).getMyRefunds(page: 0);
    return RefundsState(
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

  /// On failure the loaded items are kept and the error is stored in
  /// [RefundsState.loadMoreError] (call again to retry).
  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || !current.hasMore || current.isLoadingMore) return;
    state = AsyncData(current.copyWith(isLoadingMore: true, clearError: true));
    try {
      final result = await ref
          .read(refundServiceProvider)
          .getMyRefunds(page: current.nextPage);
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

final myRefundsProvider =
    AsyncNotifierProvider<RefundsController, RefundsState>(
      RefundsController.new,
    );

const _pageSize = 50;

/// The user's refund requests keyed by `orderItemId` (all pages), so order
/// detail can show an item's request status instead of the refund button.
final refundByItemProvider = FutureProvider<Map<int, RefundRequest>>((
  ref,
) async {
  ref.watch(authProvider.select((u) => u?.userId));
  final service = ref.read(refundServiceProvider);
  final byItem = <int, RefundRequest>{};
  var page = 0;
  while (true) {
    final result = await service.getMyRefunds(page: page, size: _pageSize);
    for (final r in result.content) {
      byItem.putIfAbsent(r.orderItemId, () => r);
    }
    page++;
    if (page >= result.totalPages) break;
  }
  return byItem;
});
