import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:vendora_mobile/core/services/review_service.dart';

const _review = {
  'id': 9,
  'productId': 11,
  'userId': 4,
  'starRating': 4,
  'commentText': 'Great',
  'sentiment': 'POSITIVE',
};

void main() {
  late Dio dio;
  late DioAdapter adapter;
  late ReviewService service;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: 'http://test.local'));
    adapter = DioAdapter(dio: dio);
    dio.httpClientAdapter = adapter;
    service = ReviewService(dio);
  });

  test(
    'getMyReviewedProductIds -> GET /api/reviews/my-reviews, all pages',
    () async {
      Map<String, dynamic> page(int n, List<int> productIds) => {
        'payload': {
          'content': [
            for (final id in productIds) {..._review, 'productId': id},
          ],
          'pageNumber': n,
          'pageSize': 50,
          'totalElement': 51,
        },
      };
      adapter
        ..onGet(
          '/api/reviews/my-reviews',
          (s) => s.reply(200, page(0, [11, 12])),
          queryParameters: {'pageNumber': 0, 'pageSize': 50},
        )
        ..onGet(
          '/api/reviews/my-reviews',
          (s) => s.reply(200, page(1, [13])),
          queryParameters: {'pageNumber': 1, 'pageSize': 50},
        );
      expect(await service.getMyReviewedProductIds(), {11, 12, 13});
    },
  );

  test('getProductReviews -> GET /api/reviews/product/{id} paged', () async {
    adapter.onGet(
      '/api/reviews/product/11',
      (s) => s.reply(200, {
        'payload': {
          'content': [_review],
          'pageNumber': 0,
          'pageSize': 10,
          'totalElement': 1,
        },
      }),
      queryParameters: {'pageNumber': 0, 'pageSize': 10},
    );
    final page = await service.getProductReviews(11);
    expect(page.content.single.starRating, 4);
    expect(page.totalPages, 1);
  });

  test(
    'create -> POST /api/reviews {productId, starRating, commentText}',
    () async {
      adapter.onPost(
        '/api/reviews',
        (s) => s.reply(200, {'payload': _review}),
        data: {'productId': 11, 'starRating': 4, 'commentText': 'Great'},
      );
      final r = await service.create(
        productId: 11,
        starRating: 4,
        commentText: 'Great',
      );
      expect(r.id, 9);
    },
  );

  test('create omits an empty comment', () async {
    adapter.onPost(
      '/api/reviews',
      (s) => s.reply(200, {'payload': _review}),
      data: {'productId': 11, 'starRating': 5},
    );
    await service.create(productId: 11, starRating: 5, commentText: '  ');
  });
}
