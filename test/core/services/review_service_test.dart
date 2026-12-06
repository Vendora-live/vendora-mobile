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
