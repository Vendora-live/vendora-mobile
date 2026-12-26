import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';
import '../api/app_exception.dart';
import '../api/endpoints.dart';
import '../models/api_response.dart';
import '../models/order.dart';
import '../models/payment.dart';

final orderServiceProvider = Provider<OrderService>((ref) {
  return OrderService(ref.watch(dioProvider));
});

class OrderService {
  final Dio _dio;

  OrderService(this._dio);

  Future<PageableResponse<Order>> getOrders({
    int page = 0,
    int size = 10,
  }) async {
    final response = await _dio.get(
      Endpoints.orders,
      queryParameters: {'pageNumber': page, 'pageSize': size},
    );
    final body = response.data as Map<String, dynamic>;
    final payload = body['payload'] as Map<String, dynamic>?;
    if (payload == null) throw const UnknownException();
    return PageableResponse.fromJson(payload, Order.fromJson);
  }

  Future<Order> getOrder(int id) async {
    final response = await _dio.get(Endpoints.orderDetail(id));
    final body = response.data as Map<String, dynamic>;
    final payload = body['payload'] as Map<String, dynamic>?;
    if (payload == null) throw const UnknownException();
    return Order.fromJson(payload);
  }

  Future<Order> createOrder(CreateOrderRequest request) async {
    final response = await _dio.post(
      Endpoints.createOrder,
      data: request.toJson(),
    );
    final body = response.data as Map<String, dynamic>;
    final payload = body['payload'] as Map<String, dynamic>?;
    if (payload == null) throw const UnknownException();
    return Order.fromJson(payload);
  }

  /// The methods the backend offers; ones this app version doesn't know are
  /// left out.
  Future<List<PaymentMethod>> getPaymentMethods() async {
    final response = await _dio.get(Endpoints.paymentMethods);
    final body = response.data as Map<String, dynamic>;
    final names = body['payload'] as List<dynamic>?;
    if (names == null) throw const UnknownException();
    return [
      for (final method in PaymentMethod.values)
        if (names.contains(method.apiName)) method,
    ];
  }

  /// The page to pay on; null when there is nothing to pay (free order).
  Future<String?> createPayment(int orderId, PaymentMethod method) async {
    final response = await _dio.post(
      Endpoints.createPayment,
      data: {'orderId': orderId, 'provider': method.apiName},
    );
    final body = response.data as Map<String, dynamic>;
    final payload = body['payload'] as Map<String, dynamic>?;
    if (payload == null) throw const UnknownException();
    return payload['redirectUrl'] as String?;
  }

  Future<String> createPaymentIntent(int orderId) async {
    final response = await _dio.post(
      Endpoints.paymentIntent,
      queryParameters: {'orderId': orderId},
    );
    final body = response.data as Map<String, dynamic>;
    final payload = body['payload'] as Map<String, dynamic>?;
    if (payload == null) throw const UnknownException();
    return payload['clientSecret'] as String;
  }
}
