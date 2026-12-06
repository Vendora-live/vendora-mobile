import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';
import '../api/app_exception.dart';
import '../api/endpoints.dart';
import '../models/shipment.dart';

final shipmentServiceProvider = Provider<ShipmentService>((ref) {
  return ShipmentService(ref.watch(dioProvider));
});

class ShipmentService {
  final Dio _dio;

  ShipmentService(this._dio);

  /// Shipment of a sub-order; null when it has not shipped yet.
  Future<Shipment?> getByOrder(int subOrderId) =>
      _fetch(Endpoints.shipmentByOrder(subOrderId));

  /// Public tracking by number; null when the number is unknown.
  Future<Shipment?> track(String trackingNumber) =>
      _fetch(Endpoints.tracking(trackingNumber));

  Future<Shipment?> _fetch(String path) async {
    try {
      final response = await _dio.get(path);
      final payload = (response.data as Map<String, dynamic>)['payload'];
      if (payload is! Map<String, dynamic>) throw const UnknownException();
      return Shipment.fromJson(payload);
    } on DioException catch (e) {
      if (_isNotFound(e)) return null;
      rethrow;
    }
  }

  /// "Not shipped yet" is a 400 with `SHIPMENT_NOT_FOUND*` (or a plain 404).
  static bool _isNotFound(DioException e) {
    final err = AppException.from(e);
    if (err is NotFoundException) return true;
    return err is ValidationException &&
        (err.errorKey?.startsWith('SHIPMENT_NOT_FOUND') ?? false);
  }
}
