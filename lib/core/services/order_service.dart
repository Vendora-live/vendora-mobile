import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';
import '../api/endpoints.dart';
import '../models/api_response.dart';
import '../models/order.dart';

final orderServiceProvider = Provider<OrderService>((ref) {
  return OrderService(ref.watch(dioProvider));
});

class OrderService {
  final Dio _dio;

  OrderService(this._dio);

  Future<PageableResponse<Order>> getOrders({int page = 0, int size = 10}) async {
    final response = await _dio.get(Endpoints.orders, queryParameters: {
      'pageNumber': page,
      'pageSize': size,
    });
    final body = response.data as Map<String, dynamic>;
    final payload = body['payload'] as Map<String, dynamic>?;
    if (payload == null) throw body['errorMessage'] ?? 'Failed to load orders';
    return PageableResponse.fromJson(payload, Order.fromJson);
  }

  Future<Order> getOrder(int id) async {
    final response = await _dio.get(Endpoints.orderDetail(id));
    final body = response.data as Map<String, dynamic>;
    final payload = body['payload'] as Map<String, dynamic>?;
    if (payload == null) throw body['errorMessage'] ?? 'Order not found';
    return Order.fromJson(payload);
  }

  Future<Order> createOrder(CreateOrderRequest request) async {
    final response = await _dio.post(Endpoints.createOrder, data: request.toJson());
    final body = response.data as Map<String, dynamic>;
    final payload = body['payload'] as Map<String, dynamic>?;
    if (payload == null) throw body['errorMessage'] ?? 'Failed to create order';
    return Order.fromJson(payload);
  }

  Future<String> createPaymentIntent(int orderId) async {
    final response = await _dio.post(
      Endpoints.paymentIntent,
      queryParameters: {'orderId': orderId},
    );
    final body = response.data as Map<String, dynamic>;
    final payload = body['payload'] as Map<String, dynamic>?;
    if (payload == null) throw body['errorMessage'] ?? 'Failed to create payment intent';
    return payload['clientSecret'] as String;
  }
}
