import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/api_response.dart';

/// Items of an infinite-scroll list plus its paging state.
class PagedState<T> {
  const PagedState({
    this.items = const [],
    this.nextPage = 1,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  final List<T> items;
  final int nextPage;
  final bool hasMore;
  final bool isLoadingMore;
  final Object? loadMoreError;

  PagedState<T> copyWith({
    List<T>? items,
    int? nextPage,
    bool? hasMore,
    bool? isLoadingMore,
    Object? loadMoreError,
    bool clearLoadMoreError = false,
  }) => PagedState<T>(
    items: items ?? this.items,
    nextPage: nextPage ?? this.nextPage,
    hasMore: hasMore ?? this.hasMore,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    loadMoreError: clearLoadMoreError
        ? null
        : (loadMoreError ?? this.loadMoreError),
  );
}

/// Base for paged lists keyed by a family argument (a product id, a user id).
/// Subclasses only say how to fetch page [page]; the first page loads in
/// `build` (loading / error / data come from [AsyncValue]) and [loadMore]
/// appends the next one, keeping the list visible and recording a failure in
/// [PagedState.loadMoreError] so the screen can offer a retry.
abstract class PagedListNotifier<T, A>
    extends AutoDisposeFamilyAsyncNotifier<PagedState<T>, A> {
  Future<PageableResponse<T>> fetchPage(int page);

  @override
  Future<PagedState<T>> build(A arg) async {
    final result = await fetchPage(0);
    return PagedState<T>(
      items: result.content,
      nextPage: 1,
      hasMore: 1 < result.totalPages,
    );
  }

  Future<void> loadMore() async {
    final cur = state.valueOrNull;
    if (cur == null || cur.isLoadingMore || !cur.hasMore) return;
    state = AsyncData(
      cur.copyWith(isLoadingMore: true, clearLoadMoreError: true),
    );
    try {
      final result = await fetchPage(cur.nextPage);
      state = AsyncData(
        cur.copyWith(
          items: [...cur.items, ...result.content],
          nextPage: cur.nextPage + 1,
          hasMore: cur.nextPage + 1 < result.totalPages,
          isLoadingMore: false,
        ),
      );
    } catch (e) {
      state = AsyncData(cur.copyWith(isLoadingMore: false, loadMoreError: e));
    }
  }
}
