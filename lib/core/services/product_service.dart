import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';
import '../api/endpoints.dart';
import '../models/api_response.dart';
import '../models/category.dart';
import '../models/product.dart';

final productServiceProvider = Provider<ProductService>((ref) {
  return ProductService(ref.watch(dioProvider));
});

class ProductService {
  final Dio _dio;

  ProductService(this._dio);

  Future<PageableResponse<Product>> getProducts({
    int page = 0,
    int size = 20,
    String? search,
    int? categoryId,
    int? storeId,
  }) async {
    final response = await _dio.get(Endpoints.products, queryParameters: {
      'pageNumber': page,
      'pageSize': size,
      if (search != null && search.isNotEmpty) 'search': search,
      if (categoryId != null) 'categoryId': categoryId,
      if (storeId != null) 'storeId': storeId,
    });
    final body = response.data as Map<String, dynamic>;
    final payload = body['payload'] as Map<String, dynamic>?;
    if (payload == null) throw body['errorMessage'] ?? 'Failed to load products';
    return PageableResponse.fromJson(payload, Product.fromJson);
  }

  Future<List<Category>> getCategories() async {
    final response = await _dio.get(
      Endpoints.categories,
      queryParameters: {'pageNumber': 0, 'pageSize': 100},
    );
    final body    = response.data as Map<String, dynamic>;
    final payload = body['payload'] as Map<String, dynamic>?;
    if (payload == null) return [];
    final content = payload['content'] as List? ?? [];
    return content
        .map((e) => Category.fromJson(e as Map<String, dynamic>))
        .where((c) => c.name.isNotEmpty)
        .toList();
  }

  Future<Product> getProduct(int id) async {
    final response = await _dio.get(Endpoints.productDetail(id));
    final body = response.data as Map<String, dynamic>;
    final payload = body['payload'] as Map<String, dynamic>?;
    if (payload == null) throw body['errorMessage'] ?? 'Product not found';
    return Product.fromJson(payload);
  }
}
