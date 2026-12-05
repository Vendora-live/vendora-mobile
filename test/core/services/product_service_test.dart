import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:vendora_mobile/core/services/product_service.dart';

// Backend RestPageableEntity: content, pageNumber, pageSize, totalElement
// (singular, no totalPages).
Map<String, dynamic> _page({
  int pageNumber = 0,
  int pageSize = 20,
  int total = 45,
}) => {
  'status': 200,
  'payload': {
    'content': [
      {'id': 1, 'name': 'Lamp', 'unitPrice': 9.5, 'stockQuantity': 2},
    ],
    'pageNumber': pageNumber,
    'pageSize': pageSize,
    'totalElement': total,
  },
};

void main() {
  late Dio dio;
  late DioAdapter adapter;
  late ProductService service;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: 'http://test.local'));
    adapter = DioAdapter(dio: dio);
    dio.httpClientAdapter = adapter;
    service = ProductService(dio);
  });

  test(
    'getProducts sends RestPageableRequest params and search/category',
    () async {
      adapter.onGet(
        '/api/products',
        (s) => s.reply(200, _page()),
        queryParameters: {
          'pageNumber': 0,
          'pageSize': 20,
          'search': 'lamp',
          'categoryId': 4,
        },
      );
      final res = await service.getProducts(search: 'lamp', categoryId: 4);
      expect(res.content.single.name, 'Lamp');
    },
  );

  test('getProducts omits empty search and null category', () async {
    adapter.onGet(
      '/api/products',
      (s) => s.reply(200, _page(pageNumber: 1)),
      queryParameters: {'pageNumber': 1, 'pageSize': 20},
    );
    final res = await service.getProducts(page: 1, search: '');
    expect(res.pageNumber, 1);
  });

  test(
    'getProducts derives totalPages/totalElements from backend totalElement',
    () async {
      adapter.onGet(
        '/api/products',
        (s) => s.reply(200, _page(total: 45)),
        queryParameters: {'pageNumber': 0, 'pageSize': 20},
      );
      final res = await service.getProducts();
      expect(res.totalElements, 45);
      expect(res.totalPages, 3);
    },
  );

  test('getProduct hits /api/products/{id}', () async {
    adapter.onGet(
      '/api/products/12',
      (s) => s.reply(200, {
        'payload': {
          'id': 12,
          'name': 'Lamp',
          'unitPrice': 9.5,
          'stockQuantity': 2,
        },
      }),
    );
    final p = await service.getProduct(12);
    expect(p.id, 12);
  });

  test('getCategories hits /api/categories with page params', () async {
    adapter.onGet(
      '/api/categories',
      (s) => s.reply(200, {
        'payload': {
          'content': [
            {'id': 4, 'name': 'Home', 'parentId': null},
            {'id': 5, 'name': '', 'parentId': 4},
          ],
          'pageNumber': 0,
          'pageSize': 100,
          'totalElement': 2,
        },
      }),
      queryParameters: {'pageNumber': 0, 'pageSize': 100},
    );
    final cats = await service.getCategories();
    expect(cats.map((c) => c.name), ['Home']);
  });
}
