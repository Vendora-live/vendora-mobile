import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:vendora_mobile/core/api/app_exception.dart';
import 'package:vendora_mobile/core/services/wishlist_service.dart';

const _item = {
  'id': 3,
  'productId': 11,
  'productName': 'Headphones',
  'unitPrice': 10,
  'stockQuantity': 2,
};

void main() {
  late Dio dio;
  late DioAdapter adapter;
  late WishlistService service;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: 'http://test.local'));
    adapter = DioAdapter(dio: dio);
    dio.httpClientAdapter = adapter;
    service = WishlistService(dio);
  });

  test('add -> POST /api/wishlists {productId}', () async {
    adapter.onPost(
      '/api/wishlists',
      (s) => s.reply(200, {'payload': _item}),
      data: {'productId': 11},
    );
    final item = await service.add(11);
    expect(item.productId, 11);
  });

  test('add 400 keeps the backend errorKey', () async {
    adapter.onPost(
      '/api/wishlists',
      (s) => s.reply(400, {
        'status': 400,
        'exception': {
          'message': 'This product is already in your wishlist.',
          'errorKey': 'WISHLIST_ALREADY_EXISTS',
        },
      }),
      data: {'productId': 11},
    );
    await expectLater(
      service.add(11),
      throwsA(
        isA<DioException>().having(
          (e) => (AppException.from(e) as ValidationException).errorKey,
          'errorKey',
          'WISHLIST_ALREADY_EXISTS',
        ),
      ),
    );
  });

  test('remove -> DELETE /api/wishlists/by-product/{id}', () async {
    adapter.onDelete(
      '/api/wishlists/by-product/11',
      (s) => s.reply(200, {'status': 200}),
    );
    await service.removeByProduct(11);
  });

  test('getMyItems -> GET my-items with paging', () async {
    adapter.onGet(
      '/api/wishlists/my-items',
      (s) => s.reply(200, {
        'payload': {
          'content': [_item],
          'pageNumber': 1,
          'pageSize': 20,
          'totalElement': 21,
        },
      }),
      queryParameters: {'pageNumber': 1, 'pageSize': 20},
    );
    final page = await service.getMyItems(page: 1);
    expect(page.content.single.productId, 11);
    expect(page.totalPages, 2);
  });

  test('getMyProductIds -> Set<int>', () async {
    adapter.onGet(
      '/api/wishlists/my-product-ids',
      (s) => s.reply(200, {
        'payload': [11, 12, 12],
      }),
    );
    expect(await service.getMyProductIds(), {11, 12});
  });
}
