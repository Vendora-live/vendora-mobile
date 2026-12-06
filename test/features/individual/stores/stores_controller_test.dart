import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/product.dart';
import 'package:vendora_mobile/core/models/store.dart';
import 'package:vendora_mobile/core/services/store_service.dart';
import 'package:vendora_mobile/features/individual/stores/stores_controller.dart';

class MockStoreService extends Mock implements StoreService {}

PageableResponse<T> page<T>(List<T> c, {int pages = 1}) => PageableResponse(
  content: c,
  totalPages: pages,
  totalElements: c.length,
  pageNumber: 0,
);

StoreReview review(int id) => StoreReview(
  id: id,
  deliveryRating: 5,
  communicationRating: 5,
  packagingRating: 5,
  averageRating: 5,
);

void main() {
  late MockStoreService service;
  late ProviderContainer c;

  setUp(() {
    service = MockStoreService();
    c = ProviderContainer(
      overrides: [storeServiceProvider.overrideWithValue(service)],
    );
    addTearDown(c.dispose);
  });

  group('storeListProvider', () {
    test('loads page 0 and reports hasMore', () async {
      when(
        () => service.getStores(page: 0),
      ).thenAnswer((_) async => page([Store(id: 1, name: 'A')], pages: 2));
      final s = await c.read(storeListProvider.future);
      expect(s.items.single.name, 'A');
      expect(s.nextPage, 1);
      expect(s.hasMore, isTrue);
    });

    test('loadMore appends the next page and stops at the last', () async {
      when(
        () => service.getStores(page: 0),
      ).thenAnswer((_) async => page([Store(id: 1, name: 'A')], pages: 2));
      when(
        () => service.getStores(page: 1),
      ).thenAnswer((_) async => page([Store(id: 2, name: 'B')], pages: 2));
      await c.read(storeListProvider.future);
      await c.read(storeListProvider.notifier).loadMore();
      final s = c.read(storeListProvider).requireValue;
      expect(s.items.map((e) => e.id), [1, 2]);
      expect(s.hasMore, isFalse);
      await c.read(storeListProvider.notifier).loadMore(); // no-op
      verifyNever(() => service.getStores(page: 2));
    });

    test('a failed loadMore keeps the items and stores the error', () async {
      when(
        () => service.getStores(page: 0),
      ).thenAnswer((_) async => page([Store(id: 1, name: 'A')], pages: 2));
      when(() => service.getStores(page: 1)).thenThrow(Exception('x'));
      await c.read(storeListProvider.future);
      await c.read(storeListProvider.notifier).loadMore();
      final s = c.read(storeListProvider).requireValue;
      expect(s.items, hasLength(1));
      expect(s.loadMoreError, isNotNull);
      expect(s.isLoadingMore, isFalse);
    });

    test('first page failure is an error state', () async {
      when(() => service.getStores(page: 0)).thenThrow(Exception('x'));
      await expectLater(c.read(storeListProvider.future), throwsException);
    });
  });

  test('storeProvider / storeScoreProvider read one store', () async {
    when(
      () => service.getStore(2),
    ).thenAnswer((_) async => Store(id: 2, name: 'T'));
    when(
      () => service.getScore(2),
    ).thenAnswer((_) async => const StoreScore(overall: 4.5, totalReviews: 2));
    expect((await c.read(storeProvider(2).future)).name, 'T');
    expect((await c.read(storeScoreProvider(2).future)).overall, 4.5);
  });

  test('storeProductsProvider pages /products/store/{id}', () async {
    final p = Product(id: 7, name: 'Lamp', unitPrice: 5, stockQuantity: 1);
    when(
      () => service.getStoreProducts(2, page: 0),
    ).thenAnswer((_) async => page([p]));
    final s = await c.read(storeProductsProvider(2).future);
    expect(s.items.single.id, 7);
    expect(s.hasMore, isFalse);
  });

  test('storeReviewsProvider pages reviews and a refresh reloads', () async {
    var n = 0;
    when(
      () => service.getReviews(2, page: 0),
    ).thenAnswer((_) async => page([review(++n)]));
    c.listen(storeReviewsProvider(2), (_, _) {}); // a screen watches it
    expect((await c.read(storeReviewsProvider(2).future)).items.single.id, 1);
    await c.refresh(storeReviewsProvider(2).future);
    expect(c.read(storeReviewsProvider(2)).requireValue.items.single.id, 2);
  });
}
