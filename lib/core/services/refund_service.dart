import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';
import '../api/app_exception.dart';
import '../api/endpoints.dart';
import '../models/api_response.dart';
import '../models/refund.dart';

final refundServiceProvider = Provider<RefundService>((ref) {
  return RefundService(ref.watch(dioProvider));
});

class RefundService {
  final Dio _dio;

  RefundService(this._dio);

  Future<RefundRequest> requestRefund({
    required int orderItemId,
    required String reason,
  }) async {
    final response = await _dio.post(
      Endpoints.refunds,
      data: {'orderItemId': orderItemId, 'reason': reason},
    );
    final payload = (response.data as Map<String, dynamic>)['payload'];
    if (payload is! Map<String, dynamic>) throw const UnknownException();
    return RefundRequest.fromJson(payload);
  }

  Future<PageableResponse<RefundRequest>> getMyRefunds({
    int page = 0,
    int size = 10,
  }) async {
    final response = await _dio.get(
      Endpoints.myRefunds,
      queryParameters: {'pageNumber': page, 'pageSize': size},
    );
    final payload = (response.data as Map<String, dynamic>)['payload'];
    if (payload is! Map<String, dynamic>) throw const UnknownException();
    return PageableResponse.fromJson(payload, RefundRequest.fromJson);
  }
}
