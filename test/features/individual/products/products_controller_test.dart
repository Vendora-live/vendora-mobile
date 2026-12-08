import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/api/app_exception.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/product.dart';
import 'package:vendora_mobile/core/services/product_service.dart';
import 'package:vendora_mobile/features/individual/products/products_controller.dart';

class MockProductService extends Mock implements ProductService {}

Product p(int id) =>
    Product(id: id, name: 'P$id', unitPrice: 1, stockQuantity: 1);

PageableResponse<Product> page(
  List<int> ids, {
  int totalPages = 2,
  int n = 0,
}) => PageableResponse(
  content: ids.map(p).toList(),
  totalPages: totalPages,
  totalElements: ids.length,
  pageNumber: n,
);

DioException netErr() => DioException(
  requestOptions: RequestOptions(path: '/x'),
  type: DioExceptionType.connectionError,
);

void main() {
  late MockProductService service;
  late ProviderContainer container;

  setUp(() {
    service = MockProductService();
    container = ProviderContainer(
      overrides: [productServiceProvider.overrideWithValue(service)],
    );
    addTearDown(container.dispose);
  });

  dynamic getProducts({
    required dynamic page,
    dynamic search = const _Any(),
    dynamic categoryId = const _Any(),
  }) => when(
    () => service.getProducts(
      page: page as int,
      search: search is _Any ? any(named: 'search') : search,
      categoryId: categoryId is _Any ? any(named: 'categoryId') : categoryId,
    ),
  );

  test('build loads first page', () async {
    getProducts(page: 0).thenAnswer((_) async => page([1, 2]));
    final s = await container.read(productListProvider.future);
    expect(s.products.map((e) => e.id), [1, 2]);
    expect(s.hasMore, isTrue);
  });

  test('setFilters applies search and category with a single reload', () async {
    getProducts(page: 0).thenAnswer((_) async => page([1]));
    await container.read(productListProvider.future);
    clearInteractions(service);

    await container
        .read(productListProvider.notifier)
        .setFilters(search: ' tv ', categoryId: 5);

    verify(
      () => service.getProducts(page: 0, search: 'tv', categoryId: 5),
    ).called(1);
    final n = container.read(productListProvider.notifier);
    expect(n.search, 'tv');
    expect(n.selectedCategoryId, 5);
  });

  test(
    'homeProductListProvider is independent of productListProvider',
    () async {
      getProducts(page: 0).thenAnswer((_) async => page([1]));
      await container.read(productListProvider.future);
      await container.read(homeProductListProvider.future);
      await container
          .read(productListProvider.notifier)
          .setFilters(search: 'x', categoryId: 3);
      expect(container.read(homeProductListProvider.notifier).search, '');
      expect(
        container.read(homeProductListProvider.notifier).selectedCategoryId,
        isNull,
      );
    },
  );

  test('load error becomes AsyncError and refresh retries', () async {
    var fail = true;
    getProducts(page: 0).thenAnswer((_) async {
      if (fail) throw netErr();
      return page([1]);
    });
    await expectLater(
      container.read(productListProvider.future),
      throwsA(anything),
    );
    expect(container.read(productListProvider).hasError, isTrue);
    expect(
      AppException.from(container.read(productListProvider).error!),
      isA<NetworkException>(),
    );

    fail = false;
    await container.read(productListProvider.notifier).refresh();
    expect(container.read(productListProvider).value!.products.length, 1);
  });

  test('loadMore appends next page and stops at last page', () async {
    getProducts(page: 0).thenAnswer((_) async => page([1, 2]));
    getProducts(page: 1).thenAnswer((_) async => page([3], n: 1));
    await container.read(productListProvider.future);
    final n = container.read(productListProvider.notifier);
    await n.loadMore();
    final s = container.read(productListProvider).value!;
    expect(s.products.map((e) => e.id), [1, 2, 3]);
    expect(s.hasMore, isFalse);
    await n.loadMore();
    verify(
      () => service.getProducts(
        page: 1,
        search: any(named: 'search'),
        categoryId: any(named: 'categoryId'),
      ),
    ).called(1);
  });

  test('loadMore failure keeps items and records loadMoreError', () async {
    getProducts(page: 0).thenAnswer((_) async => page([1, 2]));
    getProducts(page: 1).thenAnswer((_) async => throw netErr());
    await container.read(productListProvider.future);
    await container.read(productListProvider.notifier).loadMore();
    final async = container.read(productListProvider);
    expect(async.hasError, isFalse);
    expect(async.value!.products.length, 2);
    expect(async.value!.loadMoreError, isNotNull);
    expect(async.value!.isLoadingMore, isFalse);
  });

  test('concurrent loadMore calls fetch the page once', () async {
    getProducts(page: 0).thenAnswer((_) async => page([1]));
    final c = Completer<PageableResponse<Product>>();
    getProducts(page: 1).thenAnswer((_) => c.future);
    await container.read(productListProvider.future);
    final n = container.read(productListProvider.notifier);
    final f1 = n.loadMore();
    final f2 = n.loadMore();
    c.complete(page([2], n: 1));
    await Future.wait([f1, f2]);
    expect(container.read(productListProvider).value!.products.length, 2);
  });

  test('setSearch reloads from page 0 with the search term', () async {
    getProducts(page: 0, search: null).thenAnswer((_) async => page([1]));
    getProducts(page: 0, search: 'abc').thenAnswer((_) async => page([9]));
    await container.read(productListProvider.future);
    await container.read(productListProvider.notifier).setSearch('  abc ');
    expect(container.read(productListProvider).value!.products.first.id, 9);
  });

  test('selectCategory reloads with the category', () async {
    getProducts(page: 0, categoryId: null).thenAnswer((_) async => page([1]));
    getProducts(page: 0, categoryId: 5).thenAnswer((_) async => page([7]));
    await container.read(productListProvider.future);
    await container.read(productListProvider.notifier).selectCategory(5);
    final s = container.read(productListProvider).value!;
    expect(s.products.first.id, 7);
    expect(s.categoryId, 5);
  });

  test('stale response from an older filter is discarded', () async {
    final slow = Completer<PageableResponse<Product>>();
    getProducts(page: 0, categoryId: null).thenAnswer((_) async => page([1]));
    getProducts(page: 0, categoryId: 1).thenAnswer((_) => slow.future);
    getProducts(page: 0, categoryId: 2).thenAnswer((_) async => page([22]));
    await container.read(productListProvider.future);
    final n = container.read(productListProvider.notifier);
    final f1 = n.selectCategory(1);
    await n.selectCategory(2);
    slow.complete(page([11]));
    await f1;
    expect(container.read(productListProvider).value!.products.first.id, 22);
  });

  test('categoriesProvider returns empty list when loading fails', () async {
    when(() => service.getCategories()).thenAnswer((_) async => throw netErr());
    expect(await container.read(categoriesProvider.future), isEmpty);
  });

  test(
    'refresh failure with data keeps list and records refreshError',
    () async {
      var fail = false;
      getProducts(page: 0).thenAnswer((_) async {
        if (fail) throw netErr();
        return page([1, 2]);
      });
      await container.read(productListProvider.future);
      fail = true;
      await container.read(productListProvider.notifier).refresh();
      final a = container.read(productListProvider);
      expect(a.hasError, isFalse);
      expect(a.value!.products.length, 2);
      expect(a.value!.refreshError, isNotNull);
      expect(a.value!.isRefreshing, isFalse);
    },
  );

  test(
    'selectCategory failure with data keeps list and reverts filter',
    () async {
      getProducts(page: 0, categoryId: null).thenAnswer((_) async => page([1]));
      getProducts(
        page: 0,
        categoryId: 5,
      ).thenAnswer((_) async => throw netErr());
      await container.read(productListProvider.future);
      final n = container.read(productListProvider.notifier);
      await n.selectCategory(5);
      final a = container.read(productListProvider);
      expect(a.value!.products.length, 1);
      expect(a.value!.categoryId, isNull);
      expect(n.selectedCategoryId, isNull);
      expect(a.value!.refreshError, isNotNull);
    },
  );

  test('setSearch failure with data keeps list and reverts query', () async {
    getProducts(page: 0, search: null).thenAnswer((_) async => page([1]));
    getProducts(page: 0, search: 'abc').thenAnswer((_) async => throw netErr());
    await container.read(productListProvider.future);
    final n = container.read(productListProvider.notifier);
    await n.setSearch('abc');
    expect(n.search, '');
    expect(container.read(productListProvider).value!.products.length, 1);
  });

  test(
    'productDetailProvider loads by id; error then invalidate retries',
    () async {
      var fail = true;
      when(() => service.getProduct(3)).thenAnswer((_) async {
        if (fail) throw netErr();
        return p(3);
      });
      await expectLater(
        container.read(productDetailProvider(3).future),
        throwsA(anything),
      );
      expect(container.read(productDetailProvider(3)).hasError, isTrue);
      fail = false;
      container.invalidate(productDetailProvider(3));
      expect((await container.read(productDetailProvider(3).future)).id, 3);
    },
  );
}

class _Any {
  const _Any();
}
