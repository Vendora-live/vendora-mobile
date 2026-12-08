import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/category.dart';
import '../../../core/models/product.dart';
import '../../../core/services/product_service.dart';

class ProductListState {
  final List<Product> products;
  final int nextPage;
  final bool hasMore;
  final bool isLoadingMore;
  final Object? loadMoreError;
  final bool isRefreshing;
  final Object? refreshError;
  final String search;
  final int? categoryId;

  const ProductListState({
    this.products = const [],
    this.nextPage = 0,
    this.hasMore = true,
    this.isLoadingMore = false,
    this.loadMoreError,
    this.isRefreshing = false,
    this.refreshError,
    this.search = '',
    this.categoryId,
  });

  ProductListState copyWith({
    List<Product>? products,
    int? nextPage,
    bool? hasMore,
    bool? isLoadingMore,
    Object? loadMoreError,
    bool? isRefreshing,
    Object? refreshError,
    bool clearLoadMoreError = false,
    bool clearRefreshError = false,
  }) => ProductListState(
    products: products ?? this.products,
    nextPage: nextPage ?? this.nextPage,
    hasMore: hasMore ?? this.hasMore,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    loadMoreError: clearLoadMoreError
        ? null
        : (loadMoreError ?? this.loadMoreError),
    isRefreshing: isRefreshing ?? this.isRefreshing,
    refreshError: clearRefreshError
        ? null
        : (refreshError ?? this.refreshError),
    search: search,
    categoryId: categoryId,
  );
}

final productListProvider =
    AsyncNotifierProvider<ProductListNotifier, ProductListState>(
      ProductListNotifier.new,
    );

/// Unfiltered instance for the Explore home, so list filters never leak into it.
final homeProductListProvider =
    AsyncNotifierProvider<ProductListNotifier, ProductListState>(
      ProductListNotifier.new,
    );

class ProductListNotifier extends AsyncNotifier<ProductListState> {
  String _search = '';
  int? _categoryId;
  // Incremented on every (re)load; responses from older loads are dropped.
  int _generation = 0;

  int? get selectedCategoryId => _categoryId;

  @override
  Future<ProductListState> build() => _fetchFirstPage(_search, _categoryId);

  String get search => _search;

  Future<ProductListState> _fetchFirstPage(
    String search,
    int? categoryId,
  ) async {
    final gen = ++_generation;
    final result = await ref
        .read(productServiceProvider)
        .getProducts(
          page: 0,
          search: search.isEmpty ? null : search,
          categoryId: categoryId,
        );
    if (gen != _generation) throw const _Stale();
    return ProductListState(
      products: result.content,
      nextPage: 1,
      hasMore: 1 < result.totalPages,
      search: search,
      categoryId: categoryId,
    );
  }

  /// Reloads page 0 with the current filters (pull-to-refresh and Retry).
  Future<void> refresh() => _reload(_search, _categoryId);

  Future<void> setSearch(String value) {
    final v = value.trim();
    if (v == _search && state.hasValue) return Future.value();
    return _reload(v, _categoryId);
  }

  /// Sets both filters with one reload (deep link / category tile entry).
  Future<void> setFilters({String search = '', int? categoryId}) {
    final v = search.trim();
    if (v == _search && categoryId == _categoryId && state.hasValue) {
      return Future.value();
    }
    return _reload(v, categoryId);
  }

  Future<void> selectCategory(int? id) {
    if (id == _categoryId && state.hasValue) return Future.value();
    return _reload(_search, id);
  }

  /// With data on screen the list stays visible (flag only); a failure then
  /// reverts the filters and is reported via [ProductListState.refreshError].
  /// Without data, loading/error replace the whole state.
  Future<void> _reload(String search, int? categoryId) async {
    final prev = state.valueOrNull;
    state = prev == null
        ? const AsyncLoading()
        : AsyncData(prev.copyWith(isRefreshing: true, clearRefreshError: true));
    _search = search;
    _categoryId = categoryId;
    final gen = _generation + 1;
    final next = await AsyncValue.guard(
      () => _fetchFirstPage(search, categoryId),
    );
    if (gen != _generation) return; // a newer load superseded this one
    if (next.hasError && prev != null) {
      _search = prev.search;
      _categoryId = prev.categoryId;
      state = AsyncData(
        prev.copyWith(
          isRefreshing: false,
          isLoadingMore: false,
          refreshError: next.error,
        ),
      );
    } else {
      state = next;
    }
  }

  Future<void> loadMore() async {
    final cur = state.valueOrNull;
    if (cur == null || cur.isLoadingMore || !cur.hasMore) return;
    final gen = _generation;
    state = AsyncData(
      cur.copyWith(isLoadingMore: true, clearLoadMoreError: true),
    );
    try {
      final result = await ref
          .read(productServiceProvider)
          .getProducts(
            page: cur.nextPage,
            search: cur.search.isEmpty ? null : cur.search,
            categoryId: cur.categoryId,
          );
      if (gen != _generation) return;
      state = AsyncData(
        cur.copyWith(
          products: [...cur.products, ...result.content],
          nextPage: cur.nextPage + 1,
          hasMore: cur.nextPage + 1 < result.totalPages,
          isLoadingMore: false,
        ),
      );
    } catch (e) {
      if (gen != _generation) return;
      state = AsyncData(cur.copyWith(isLoadingMore: false, loadMoreError: e));
    }
  }
}

class _Stale implements Exception {
  const _Stale();
}

/// Categories are decorative filters: a failure just hides the strip.
final categoriesProvider = FutureProvider<List<Category>>((ref) async {
  try {
    return await ref.watch(productServiceProvider).getCategories();
  } catch (_) {
    return const [];
  }
});

final productDetailProvider =
    AsyncNotifierProvider.family<ProductDetailNotifier, Product, int>(
      ProductDetailNotifier.new,
    );

class ProductDetailNotifier extends FamilyAsyncNotifier<Product, int> {
  @override
  Future<Product> build(int arg) =>
      ref.read(productServiceProvider).getProduct(arg);
}
