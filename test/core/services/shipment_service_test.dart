import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:vendora_mobile/core/models/shipment.dart';
import 'package:vendora_mobile/core/services/shipment_service.dart';

Map<String, dynamic> _shipment() => {
  'id': 1,
  'trackingNumber': 'FRK-1',
  'warehouse': 'Istanbul',
  'mode': 'STANDARD',
  'status': 'LABEL_CREATED',
  'estimatedDeliveryDate': '2026-12-08T10:00:00',
};

Map<String, dynamic> _notFound(String key) => {
  'exception': {'message': 'nope', 'errorKey': key},
};

void main() {
  late Dio dio;
  late DioAdapter adapter;
  late ShipmentService service;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: 'http://test'));
    adapter = DioAdapter(dio: dio);
    service = ShipmentService(dio);
  });

  test('getByOrder -> GET /api/shipments/order/{subOrderId}', () async {
    adapter.onGet(
      '/api/shipments/order/7',
      (s) => s.reply(200, {'payload': _shipment()}),
    );
    final s = await service.getByOrder(7);
    expect(s!.status, ShipmentStatus.LABEL_CREATED);
    expect(s.trackingNumber, 'FRK-1');
  });

  test('getByOrder returns null when not shipped yet (400 key)', () async {
    adapter.onGet(
      '/api/shipments/order/7',
      (s) => s.reply(400, _notFound('SHIPMENT_NOT_FOUND_FOR_ORDER_ID')),
    );
    expect(await service.getByOrder(7), isNull);
  });

  test('getByOrder returns null on a 404', () async {
    adapter.onGet('/api/shipments/order/7', (s) => s.reply(404, {}));
    expect(await service.getByOrder(7), isNull);
  });

  test('getByOrder rethrows other errors', () async {
    adapter.onGet('/api/shipments/order/7', (s) => s.reply(500, {}));
    await expectLater(service.getByOrder(7), throwsA(isA<DioException>()));
  });

  test('track -> GET /api/shipments/track/{number}', () async {
    adapter.onGet(
      '/api/shipments/track/FRK-1',
      (s) => s.reply(200, {'payload': _shipment()}),
    );
    final s = await service.track('FRK-1');
    expect(s!.warehouse, 'Istanbul');
  });

  test('track returns null for an unknown number', () async {
    adapter.onGet(
      '/api/shipments/track/NOPE',
      (s) => s.reply(400, _notFound('SHIPMENT_NOT_FOUND_FOR_TR_NUM')),
    );
    expect(await service.track('NOPE'), isNull);
  });
}
