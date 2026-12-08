import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';
import '../api/app_exception.dart';
import '../api/endpoints.dart';
import '../models/cart.dart';

final cartServiceProvider = Provider<CartService>((ref) {
  return CartService(ref.watch(dioProvider));
});

class CartService {
  final Dio _dio;

  CartService(this._dio);

  Future<Cart> getCart() async {
    final response = await _dio.get(Endpoints.cart);
    return _parseCart(response.data);
  }

  Future<Cart> addToCart(int productId, int quantity) async {
    final response = await _dio.post(
      Endpoints.cartAdd,
      data: {'productId': productId, 'quantity': quantity},
    );
    return _parseCart(response.data);
  }

  Future<Cart> updateItem(int itemId, int quantity) async {
    final response = await _dio.put(
      Endpoints.cartItemQuantity(itemId, quantity),
    );
    return _parseCart(response.data);
  }

  Future<Cart> removeItem(int itemId) async {
    final response = await _dio.delete(Endpoints.cartRemove(itemId));
    return _parseCart(response.data);
  }

  Future<Cart> applyCoupon(String code) async {
    final response = await _dio.post(
      Endpoints.couponApply,
      data: {'code': code},
    );
    return _parseCart(response.data);
  }

  Future<Cart> removeCoupon() async {
    final response = await _dio.delete(Endpoints.couponRemove);
    return _parseCart(response.data);
  }

  Future<void> clearCart() async {
    await _dio.delete(Endpoints.cartClear);
  }

  Cart _parseCart(dynamic data) {
    final payload = data is Map ? data['payload'] : null;
    if (payload is! Map<String, dynamic>) throw const UnknownException();
    return Cart.fromJson(payload);
  }
}
