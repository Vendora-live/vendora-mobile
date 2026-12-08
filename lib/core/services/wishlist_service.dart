import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';
import '../api/app_exception.dart';
import '../api/endpoints.dart';
import '../models/api_response.dart';
import '../models/wishlist_item.dart';

final wishlistServiceProvider = Provider<WishlistService>((ref) {
  return WishlistService(ref.watch(dioProvider));
});

/// Favourites (INDIVIDUAL only).
class WishlistService {
  final Dio _dio;

  WishlistService(this._dio);

  Future<WishlistItem> add(int productId) async {
    final response = await _dio.post(
      Endpoints.wishlist,
      data: {'productId': productId},
    );
    final payload = _payload(response.data);
    if (payload is! Map<String, dynamic>) throw const UnknownException();
    return WishlistItem.fromJson(payload);
  }

  Future<void> removeByProduct(int productId) async {
    await _dio.delete(Endpoints.wishlistByProduct(productId));
  }

  Future<PageableResponse<WishlistItem>> getMyItems({
    int page = 0,
    int size = 20,
  }) async {
    final response = await _dio.get(
      Endpoints.myWishlist,
      queryParameters: {'pageNumber': page, 'pageSize': size},
    );
    final payload = _payload(response.data);
    if (payload is! Map<String, dynamic>) throw const UnknownException();
    return PageableResponse.fromJson(payload, WishlistItem.fromJson);
  }

  Future<Set<int>> getMyProductIds() async {
    final response = await _dio.get(Endpoints.myWishlistIds);
    final payload = _payload(response.data);
    if (payload is! List) throw const UnknownException();
    return payload.map((e) => (e as num).toInt()).toSet();
  }

  static Object? _payload(Object? data) =>
      data is Map<String, dynamic> ? data['payload'] : null;
}
