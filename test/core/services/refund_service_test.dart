import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:vendora_mobile/core/api/app_exception.dart';
import 'package:vendora_mobile/core/models/refund.dart';
import 'package:vendora_mobile/core/services/refund_service.dart';

Map<String, dynamic> _refund(int id) => {
  'id': id,
  'orderItemId': 11,
  'productName': 'Lamp',
  'subOrderId': 2,
  'masterOrderId': 1,
  'storeName': 'Shop',
  'reason': 'Broken',
  'status': 'PENDING',
  'rejectionReason': null,
  'refundAmount': 50.0,
};

void main() {
  late Dio dio;
  late DioAdapter adapter;
  late RefundService service;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: 'http://test'));
    adapter = DioAdapter(dio: dio);
    service = RefundService(dio);
  });

  test('requestRefund -> POST /api/refunds {orderItemId, reason}', () async {
    adapter.onPost(
      '/api/refunds',
      (s) => s.reply(200, {'payload': _refund(9)}),
      data: {'orderItemId': 11, 'reason': 'Broken'},
    );
    final r = await service.requestRefund(orderItemId: 11, reason: 'Broken');
    expect(r.id, 9);
    expect(r.status, RefundStatus.PENDING);
  });

  test('requestRefund surfaces a backend 400 with its errorKey', () async {
    adapter.onPost(
      '/api/refunds',
      (s) => s.reply(400, {
        'exception': {
          'message': 'window expired',
          'errorKey': 'REFUND_WINDOW_EXPIRED',
        },
      }),
      data: {'orderItemId': 11, 'reason': 'x'},
    );
    await expectLater(
      service.requestRefund(orderItemId: 11, reason: 'x'),
      throwsA(isA<DioException>()),
    );
  });

  test('getMyRefunds -> GET /api/refunds/my-requests (paged)', () async {
    adapter.onGet(
      '/api/refunds/my-requests',
      (s) => s.reply(200, {
        'payload': {
          'content': [_refund(1), _refund(2)],
          'pageNumber': 1,
          'pageSize': 2,
          'totalElement': 5,
        },
      }),
      queryParameters: {'pageNumber': 1, 'pageSize': 2},
    );
    final page = await service.getMyRefunds(page: 1, size: 2);
    expect(page.content.map((r) => r.id), [1, 2]);
    expect(page.totalPages, 3);
  });

  test('missing payload throws UnknownException', () async {
    adapter.onGet(
      '/api/refunds/my-requests',
      (s) => s.reply(200, <String, dynamic>{}),
      queryParameters: {'pageNumber': 0, 'pageSize': 10},
    );
    await expectLater(
      service.getMyRefunds(),
      throwsA(isA<UnknownException>()),
    );
  });
}
