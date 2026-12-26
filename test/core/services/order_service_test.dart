import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:vendora_mobile/core/api/app_exception.dart';
import 'package:vendora_mobile/core/models/order.dart';
import 'package:vendora_mobile/core/models/payment.dart';
import 'package:vendora_mobile/core/services/order_service.dart';

Map<String, dynamic> _order(int id) => {
  'id': id,
  'status': 'PAID',
  'grandTotal': 50.0,
  'orderDate': '2026-01-02T09:59:30',
  'items': [
    {
      'id': 1,
      'productId': 5,
      'productName': 'Lamp',
      'productImageUrl': null,
      'quantity': 1,
      'price': 50.0,
    },
  ],
  'subOrders': [],
};

void main() {
  late Dio dio;
  late DioAdapter adapter;
  late OrderService service;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: 'http://test'));
    adapter = DioAdapter(dio: dio);
    service = OrderService(dio);
  });

  test(
    'getOrders -> GET /api/orders/my-orders with pageNumber/pageSize',
    () async {
      adapter.onGet(
        '/api/orders/my-orders',
        (s) => s.reply(200, {
          'payload': {
            'content': [_order(1)],
            'pageNumber': 2,
            'pageSize': 5,
            'totalElement': 11,
          },
        }),
        queryParameters: {'pageNumber': 2, 'pageSize': 5},
      );
      final page = await service.getOrders(page: 2, size: 5);
      expect(page.content.single.id, 1);
      expect(page.pageNumber, 2);
      expect(page.totalPages, 3); // derived: ceil(totalElement 11 / pageSize 5)
      expect(page.totalElements, 11);
    },
  );

  test('getOrder -> GET /api/orders/{id}', () async {
    adapter.onGet('/api/orders/7', (s) => s.reply(200, {'payload': _order(7)}));
    expect((await service.getOrder(7)).id, 7);
  });

  test('createOrder -> POST /api/orders/create with {addressId}', () async {
    adapter.onPost(
      '/api/orders/create',
      (s) => s.reply(200, {'payload': _order(3)}),
      data: {'addressId': 9},
    );
    final o = await service.createOrder(CreateOrderRequest(addressId: 9));
    expect(o.id, 3);
  });

  test(
    'createPaymentIntent -> POST payment-intent?orderId= returns clientSecret',
    () async {
      adapter.onPost(
        '/api/payments/payment-intent',
        (s) => s.reply(200, {
          'payload': {
            'clientSecret': 'pi_1_secret_x',
            'paymentIntentId': 'pi_1',
          },
        }),
        queryParameters: {'orderId': 3},
      );
      expect(await service.createPaymentIntent(3), 'pi_1_secret_x');
    },
  );

  test(
    'getPaymentMethods -> GET payments/methods, unknown ones left out',
    () async {
      adapter.onGet(
        '/api/payments/methods',
        (s) => s.reply(200, {
          'payload': ['STRIPE', 'IYZICO', 'NEW_ONE'],
        }),
      );
      expect(await service.getPaymentMethods(), [
        PaymentMethod.stripe,
        PaymentMethod.iyzico,
      ]);
    },
  );

  test(
    'createPayment -> POST payments/create with provider returns redirectUrl',
    () async {
      adapter.onPost(
        '/api/payments/create',
        (s) => s.reply(200, {
          'payload': {'status': 'PENDING', 'redirectUrl': 'https://pay/1'},
        }),
        data: {'orderId': 3, 'provider': 'IYZICO'},
      );
      expect(
        await service.createPayment(3, PaymentMethod.iyzico),
        'https://pay/1',
      );
    },
  );

  test('createPayment of a free order has no page', () async {
    adapter.onPost(
      '/api/payments/create',
      (s) => s.reply(200, {
        'payload': {'status': 'SUCCESS', 'redirectUrl': null},
      }),
      data: {'orderId': 3, 'provider': 'IYZICO'},
    );
    expect(await service.createPayment(3, PaymentMethod.iyzico), isNull);
  });

  test('null payload throws an AppException, not a raw string', () async {
    adapter.onGet('/api/orders/8', (s) => s.reply(200, {'payload': null}));
    expect(service.getOrder(8), throwsA(isA<AppException>()));
  });
}
