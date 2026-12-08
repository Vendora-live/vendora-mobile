import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:vendora_mobile/core/api/app_exception.dart';
import 'package:vendora_mobile/core/models/order.dart';
import 'package:vendora_mobile/core/models/refund.dart';
import 'package:vendora_mobile/core/models/shipment.dart';
import 'package:vendora_mobile/core/services/seller_service.dart';

Map<String, dynamic> _page(List<Map<String, dynamic>> content) => {
  'payload': {
    'content': content,
    'pageNumber': 0,
    'pageSize': 20,
    'totalElement': content.length,
  },
};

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

Map<String, dynamic> _question(int id, {String? answer}) => {
  'id': id,
  'productId': 4,
  'productName': 'Lamp',
  'questionText': 'Is it dimmable?',
  'answerText': answer,
  'answered': answer != null,
};

Map<String, dynamic> _product() => {
  'id': 4,
  'name': 'Lamp',
  'description': 'Nice lamp',
  'sku': 'LMP-1',
  'unitPrice': 10.0,
  'stockQuantity': 3,
  'categoryId': 9,
  'storeId': 7,
};

void main() {
  late Dio dio;
  late DioAdapter adapter;
  late SellerService service;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: 'http://test'));
    adapter = DioAdapter(dio: dio);
    service = SellerService(dio);
  });

  test('getSummary -> GET /api/stores/7/summary', () async {
    adapter.onGet(
      '/api/stores/7/summary',
      (s) => s.reply(200, {
        'payload': {
          'toShip': 2,
          'pendingRefunds': 1,
          'unansweredQuestions': 1,
          'lowStock': 2,
          'todaySales': 250,
        },
      }),
    );
    final s = await service.getSummary(7);
    expect(s.toShip, 2);
    expect(s.lowStock, 2);
    expect(s.todaySales, 250.0);
  });

  test(
    'getSummary throws UnknownException when payload is not a map',
    () async {
      adapter.onGet(
        '/api/stores/7/summary',
        (s) => s.reply(200, {'payload': 'oops'}),
      );
      await expectLater(
        service.getSummary(7),
        throwsA(isA<UnknownException>()),
      );
    },
  );

  test('getStoreOrders -> GET /api/orders/store/7 with paging', () async {
    adapter.onGet(
      '/api/orders/store/7',
      (s) => s.reply(
        200,
        _page([
          {'id': 5, 'status': 'PAID', 'grandTotal': 100.0, 'orderDate': 'x'},
        ]),
      ),
      queryParameters: {'pageNumber': 1, 'pageSize': 10},
    );
    final page = await service.getStoreOrders(7, page: 1, size: 10);
    expect(page.content.single.id, 5);
    expect(page.content.single.status, OrderStatus.PAID);
  });

  test(
    'handToCarrier posts childOrderId, warehouse and STANDARD mode',
    () async {
      adapter.onPost(
        '/api/shipments/initialize',
        (s) => s.reply(200, {
          'payload': {
            'id': 3,
            'trackingNumber': 'TRK1',
            'warehouse': 'Istanbul',
            'mode': 'STANDARD',
            'status': 'LABEL_CREATED',
          },
        }),
        data: {'childOrderId': 5, 'warehouse': 'Istanbul', 'mode': 'STANDARD'},
      );
      final s = await service.handToCarrier(
        subOrderId: 5,
        warehouse: 'Istanbul',
      );
      expect(s.trackingNumber, 'TRK1');
      expect(s.status, ShipmentStatus.LABEL_CREATED);
    },
  );

  test('getStoreRefunds -> GET /api/refunds/store/7', () async {
    adapter.onGet(
      '/api/refunds/store/7',
      (s) => s.reply(200, _page([_refund(1), _refund(2)])),
      queryParameters: {'pageNumber': 0, 'pageSize': 20},
    );
    final page = await service.getStoreRefunds(7);
    expect(page.content.map((r) => r.id), [1, 2]);
  });

  test('approveRefund patches with storeId query', () async {
    adapter.onPatch(
      '/api/refunds/9/approve',
      (s) => s.reply(200, {'payload': _refund(9)}),
      queryParameters: {'storeId': 7},
    );
    final r = await service.approveRefund(refundId: 9, storeId: 7);
    expect(r.id, 9);
    expect(r.status, RefundStatus.PENDING);
  });

  test('rejectRefund sends storeId query and rejectionReason body', () async {
    adapter.onPatch(
      '/api/refunds/9/reject',
      (s) => s.reply(200, {'payload': _refund(9)}),
      queryParameters: {'storeId': 7},
      data: {'rejectionReason': 'Used'},
    );
    final r = await service.rejectRefund(
      refundId: 9,
      storeId: 7,
      reason: 'Used',
    );
    expect(r.id, 9);
  });

  test('getStoreQuestions uses the store path by default', () async {
    adapter.onGet(
      '/api/questions/store/7',
      (s) => s.reply(200, _page([_question(1), _question(2, answer: 'Yes')])),
      queryParameters: {'pageNumber': 0, 'pageSize': 20},
    );
    final page = await service.getStoreQuestions(7);
    expect(page.content.length, 2);
  });

  test('getStoreQuestions uses /pending when unansweredOnly', () async {
    adapter.onGet(
      '/api/questions/store/7/pending',
      (s) => s.reply(200, _page([_question(1)])),
      queryParameters: {'pageNumber': 0, 'pageSize': 20},
    );
    final page = await service.getStoreQuestions(7, unansweredOnly: true);
    expect(page.content.single.answered, false);
  });

  test('answerQuestion -> PUT /api/questions/1/answer {answerText}', () async {
    adapter.onPut(
      '/api/questions/1/answer',
      (s) => s.reply(200, {'payload': _question(1, answer: 'Yes')}),
      data: {'answerText': 'Yes'},
    );
    final q = await service.answerQuestion(questionId: 1, text: 'Yes');
    expect(q.answerText, 'Yes');
    expect(q.answered, true);
  });

  test(
    'getProductReviews -> GET /api/reviews/corporate/7/my-reviews',
    () async {
      adapter.onGet(
        '/api/reviews/corporate/7/my-reviews',
        (s) => s.reply(
          200,
          _page([
            {'id': 1, 'productId': 4, 'starRating': 5, 'commentText': 'Great'},
          ]),
        ),
        queryParameters: {'pageNumber': 0, 'pageSize': 20},
      );
      final page = await service.getProductReviews(7);
      expect(page.content.single.starRating, 5);
    },
  );

  test('getProducts -> GET /api/products/store/7 (size 100 default)', () async {
    adapter.onGet(
      '/api/products/store/7',
      (s) => s.reply(200, _page([_product()])),
      queryParameters: {'pageNumber': 0, 'pageSize': 100},
    );
    final page = await service.getProducts(7);
    expect(page.content.single.id, 4);
  });

  test(
    'updatePriceStock keeps name, sku, description, storeId and sends no categoryId',
    () async {
      adapter.onGet(
        '/api/products/4',
        (s) => s.reply(200, {'payload': _product()}),
      );
      adapter.onPut(
        '/api/products/4',
        (s) => s.reply(200, {
          'payload': {..._product(), 'unitPrice': 12.5, 'stockQuantity': 8},
        }),
        data: {
          'name': 'Lamp',
          'description': 'Nice lamp',
          'sku': 'LMP-1',
          'storeId': 7,
          'unitPrice': 12.5,
          'stockQuantity': 8,
        },
      );
      final p = await service.updatePriceStock(
        productId: 4,
        price: 12.5,
        stock: 8,
      );
      expect(p.unitPrice, 12.5);
      expect(p.stockQuantity, 8);
    },
  );
}
