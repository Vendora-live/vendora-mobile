import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/api_response.dart';
import '../../../core/models/product.dart';
import '../../../core/models/store.dart';
import '../../../core/services/store_service.dart';

/// One loaded run of a paged list (stores, a store's products, its reviews).
class PagedState<T> {
  final List<T> items;
  final int nextPage;
  final bool hasMore;
  final bool isLoadingMore;
  final Object? loadMoreError;

  const PagedState({
    required this.items,
    required this.nextPage,
    required this.hasMore,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  PagedState<T> copyWith({
    List<T>? items,
    int? nextPage,
    bool? hasMore,
    bool? isLoadingMore,
    Object? loadMoreError,
    bool clearError = false,
  }) => PagedState(
    items: items ?? this.items,
    nextPage: nextPage ?? this.nextPage,
    hasMore: hasMore ?? this.hasMore,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    loadMoreError: clearError ? null : (loadMoreError ?? this.loadMoreError),
  );
}

typedef _Fetch<T> = Future<PageableResponse<T>> Function(int page);

Future<PagedState<T>> _firstPage<T>(_Fetch<T> fetch) async {
  final r = await fetch(0);
  return PagedState(items: r.content, nextPage: 1, hasMore: 1 < r.totalPages);
}

/// Appends the next page. On failure the items stay and the error is kept
/// in [PagedState.loadMoreError] (calling again retries).
Future<PagedState<T>> _morePage<T>(PagedState<T> cur, _Fetch<T> fetch) async {
  try {
    final r = await fetch(cur.nextPage);
    final next = cur.nextPage + 1;
    return cur.copyWith(
      items: [...cur.items, ...r.content],
      nextPage: next,
      hasMore: next < r.totalPages,
      isLoadingMore: false,
      clearError: true,
    );
  } catch (e) {
    return cur.copyWith(isLoadingMore: false, loadMoreError: e);
  }
}

Future<void> _loadMore<T>(
  PagedState<T>? cur,
  void Function(PagedState<T>) set,
  _Fetch<T> fetch,
) async {
  if (cur == null || !cur.hasMore || cur.isLoadingMore) return;
  set(cur.copyWith(isLoadingMore: true, clearError: true));
  set(await _morePage(cur, fetch));
}

class StoreListNotifier extends AsyncNotifier<PagedState<Store>> {
  Future<PageableResponse<Store>> _fetch(int page) =>
      ref.read(storeServiceProvider).getStores(page: page);

  @override
  Future<PagedState<Store>> build() => _firstPage(_fetch);

  Future<void> loadMore() =>
      _loadMore(state.valueOrNull, (s) => state = AsyncData(s), _fetch);
}

final storeListProvider =
    AsyncNotifierProvider<StoreListNotifier, PagedState<Store>>(
      StoreListNotifier.new,
    );

class StoreProductsNotifier
    extends FamilyAsyncNotifier<PagedState<Product>, int> {
  Future<PageableResponse<Product>> _fetch(int page) =>
      ref.read(storeServiceProvider).getStoreProducts(arg, page: page);

  @override
  Future<PagedState<Product>> build(int arg) => _firstPage(_fetch);

  Future<void> loadMore() =>
      _loadMore(state.valueOrNull, (s) => state = AsyncData(s), _fetch);
}

final storeProductsProvider =
    AsyncNotifierProvider.family<
      StoreProductsNotifier,
      PagedState<Product>,
      int
    >(StoreProductsNotifier.new);

class StoreReviewsNotifier
    extends FamilyAsyncNotifier<PagedState<StoreReview>, int> {
  Future<PageableResponse<StoreReview>> _fetch(int page) =>
      ref.read(storeServiceProvider).getReviews(arg, page: page);

  @override
  Future<PagedState<StoreReview>> build(int arg) => _firstPage(_fetch);

  Future<void> loadMore() =>
      _loadMore(state.valueOrNull, (s) => state = AsyncData(s), _fetch);
}

final storeReviewsProvider =
    AsyncNotifierProvider.family<
      StoreReviewsNotifier,
      PagedState<StoreReview>,
      int
    >(StoreReviewsNotifier.new);

final storeProvider = FutureProvider.family<Store, int>(
  (ref, id) => ref.read(storeServiceProvider).getStore(id),
);

/// Auto-disposed: the list asks for one score per visible tile only.
final storeScoreProvider = FutureProvider.autoDispose.family<StoreScore, int>(
  (ref, id) => ref.read(storeServiceProvider).getScore(id),
);
