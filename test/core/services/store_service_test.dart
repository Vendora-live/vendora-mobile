import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:vendora_mobile/core/api/app_exception.dart';
import 'package:vendora_mobile/core/services/store_service.dart';

Map<String, dynamic> _page(List<Map<String, dynamic>> content) => {
  'payload': {
    'content': content,
    'pageNumber': 1,
    'pageSize': 5,
    'totalElement': 11,
  },
};

void main() {
  late Dio dio;
  late DioAdapter adapter;
  late StoreService service;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: 'http://test'));
    adapter = DioAdapter(dio: dio);
    service = StoreService(dio);
  });

  test(
    'getMyReviewedStoreIds -> GET /api/store-reviews/my, all pages',
    () async {
      Map<String, dynamic> page(int n, List<int> storeIds) => {
        'payload': {
          'content': [
            for (final id in storeIds)
              {
                'id': id * 10,
                'storeId': id,
                'deliveryRating': 5,
                'communicationRating': 4,
                'packagingRating': 5,
                'averageRating': 4.7,
              },
          ],
          'pageNumber': n,
          'pageSize': 50,
          'totalElement': 51,
        },
      };
      adapter
        ..onGet(
          '/api/store-reviews/my',
          (s) => s.reply(200, page(0, [4, 5])),
          queryParameters: {'pageNumber': 0, 'pageSize': 50},
        )
        ..onGet(
          '/api/store-reviews/my',
          (s) => s.reply(200, page(1, [6])),
          queryParameters: {'pageNumber': 1, 'pageSize': 50},
        );
      expect(await service.getMyReviewedStoreIds(), {4, 5, 6});
    },
  );

  test('getStores -> GET /api/stores with pageNumber/pageSize', () async {
    adapter.onGet(
      '/api/stores',
      (s) => s.reply(
        200,
        _page([
          {'id': 2, 'name': 'TeknoMarket', 'status': 'OPEN', 'ownerId': 9},
        ]),
      ),
      queryParameters: {'pageNumber': 1, 'pageSize': 5},
    );
    final page = await service.getStores(page: 1, size: 5);
    expect(page.content.single.name, 'TeknoMarket');
    expect(page.totalPages, 3);
  });

  test('getStore -> GET /api/stores/{id}', () async {
    adapter.onGet(
      '/api/stores/2',
      (s) => s.reply(200, {
        'payload': {'id': 2, 'name': 'TeknoMarket'},
      }),
    );
    expect((await service.getStore(2)).id, 2);
  });

  test('getStoreProducts -> GET /api/products/store/{id} (paged)', () async {
    adapter.onGet(
      '/api/products/store/2',
      (s) => s.reply(
        200,
        _page([
          {'id': 7, 'name': 'Lamp', 'unitPrice': 10.5, 'stockQuantity': 3},
        ]),
      ),
      queryParameters: {'pageNumber': 0, 'pageSize': 20},
    );
    final page = await service.getStoreProducts(2);
    expect(page.content.single.name, 'Lamp');
  });

  test('getReviews -> GET /api/store-reviews/store/{id} (paged)', () async {
    adapter.onGet(
      '/api/store-reviews/store/2',
      (s) => s.reply(
        200,
        _page([
          {
            'id': 5,
            'reviewerName': 'F*** D***',
            'deliveryRating': 5,
            'communicationRating': 4,
            'packagingRating': 3,
            'averageRating': 4.0,
          },
        ]),
      ),
      queryParameters: {'pageNumber': 0, 'pageSize': 10},
    );
    final page = await service.getReviews(2);
    expect(page.content.single.reviewerName, 'F*** D***');
  });

  test('getScore -> GET /api/store-reviews/store/{id}/score', () async {
    adapter.onGet(
      '/api/store-reviews/store/2/score',
      (s) => s.reply(200, {
        'payload': {'storeId': 2, 'overallRating': 4.6, 'totalReviews': 3},
      }),
    );
    expect((await service.getScore(2)).overall, 4.6);
  });

  test('createReview -> POST /api/store-reviews with the body', () async {
    adapter.onPost(
      '/api/store-reviews',
      (s) => s.reply(200, {
        'payload': {
          'id': 1,
          'deliveryRating': 5,
          'communicationRating': 4,
          'packagingRating': 3,
          'averageRating': 4.0,
        },
      }),
      data: {
        'storeId': 2,
        'deliveryRating': 5,
        'communicationRating': 4,
        'packagingRating': 3,
        'commentText': 'Nice',
      },
    );
    final r = await service.createReview(
      storeId: 2,
      deliveryRating: 5,
      communicationRating: 4,
      packagingRating: 3,
      commentText: 'Nice',
    );
    expect(r.id, 1);
  });

  test('createReview omits an empty comment', () async {
    adapter.onPost(
      '/api/store-reviews',
      (s) => s.reply(200, {
        'payload': {
          'id': 1,
          'deliveryRating': 5,
          'communicationRating': 5,
          'packagingRating': 5,
          'averageRating': 5,
        },
      }),
      data: {
        'storeId': 2,
        'deliveryRating': 5,
        'communicationRating': 5,
        'packagingRating': 5,
      },
    );
    await service.createReview(
      storeId: 2,
      deliveryRating: 5,
      communicationRating: 5,
      packagingRating: 5,
      commentText: '  ',
    );
  });

  test('null payload throws an AppException', () async {
    adapter.onGet('/api/stores/9', (s) => s.reply(200, {'payload': null}));
    expect(service.getStore(9), throwsA(isA<AppException>()));
  });

  test('a 400 errorKey survives as ValidationException', () async {
    adapter.onPost(
      '/api/store-reviews',
      (s) => s.reply(400, {
        'status': 400,
        'exception': {
          'message': 'You have already reviewed this store.',
          'errorKey': 'STORE_ALREADY_REVIEWED',
        },
      }),
      data: {
        'storeId': 2,
        'deliveryRating': 5,
        'communicationRating': 5,
        'packagingRating': 5,
      },
    );
    try {
      await service.createReview(
        storeId: 2,
        deliveryRating: 5,
        communicationRating: 5,
        packagingRating: 5,
      );
      fail('should throw');
    } catch (e) {
      final ex = AppException.from(e) as ValidationException;
      expect(ex.errorKey, 'STORE_ALREADY_REVIEWED');
    }
  });
}
