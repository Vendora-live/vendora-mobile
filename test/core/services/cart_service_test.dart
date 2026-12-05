import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:vendora_mobile/core/api/app_exception.dart';
import 'package:vendora_mobile/core/services/cart_service.dart';

const _payload = {
  'id': 42,
  'userId': 7,
  'items': [
    {
      'id': 5,
      'quantity': 3,
      'productId': 11,
      'productName': 'Wireless Mouse',
      'productPrice': 450.25,
      'productImageUrl': '/uploads/products/mouse.jpg',
      'totalLinePrice': 1350.75,
    },
  ],
  'totalPrice': 1350.75,
  'totalItems': 3,
  'finalTotal': 1350.75,
};

void main() {
  late Dio dio;
  late DioAdapter adapter;
  late CartService service;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: 'http://test.local'));
    adapter = DioAdapter(dio: dio);
    dio.httpClientAdapter = adapter;
    service = CartService(dio);
  });

  Map<String, dynamic> ok() => {'payload': _payload};

  test('getCart -> GET /api/carts/my-cart', () async {
    adapter.onGet('/api/carts/my-cart', (s) => s.reply(200, ok()));
    final cart = await service.getCart();
    expect(cart.cartId, '42');
    expect(cart.items.single.itemId, 5);
  });

  test('addToCart -> POST /api/carts/add-item {productId, quantity}', () async {
    adapter.onPost(
      '/api/carts/add-item',
      (s) => s.reply(200, ok()),
      data: {'productId': 11, 'quantity': 3},
    );
    final cart = await service.addToCart(11, 3);
    expect(cart.itemCount, 3);
  });

  test('updateItem -> PUT /api/carts/items/5/quantity/3', () async {
    adapter.onPut('/api/carts/items/5/quantity/3', (s) => s.reply(200, ok()));
    final cart = await service.updateItem(5, 3);
    expect(cart.items.single.quantity, 3);
  });

  test('removeItem -> DELETE /api/carts/items/5', () async {
    adapter.onDelete('/api/carts/items/5', (s) => s.reply(200, ok()));
    final cart = await service.removeItem(5);
    expect(cart.total, 1350.75);
  });

  test('clearCart -> DELETE /api/carts/clear, tolerates no payload', () async {
    adapter.onDelete('/api/carts/clear', (s) => s.reply(200, {}));
    await service.clearCart();
  });

  test('null payload throws typed AppException, not a raw string', () async {
    adapter.onGet(
      '/api/carts/my-cart',
      (s) => s.reply(200, {'payload': null, 'errorMessage': 'boom'}),
    );
    await expectLater(service.getCart(), throwsA(isA<AppException>()));
  });

  Map<String, dynamic> withCoupon() => {
    'payload': {
      ..._payload,
      'appliedCouponCode': 'SAVE10',
      'discountAmount': 135.08,
      'finalTotal': 1215.67,
    },
  };

  test(
    'applyCoupon -> POST /api/coupons/apply {code}, returns the cart',
    () async {
      adapter.onPost(
        '/api/coupons/apply',
        (s) => s.reply(200, withCoupon()),
        data: {'code': 'SAVE10'},
      );
      final cart = await service.applyCoupon('SAVE10');
      expect(cart.appliedCouponCode, 'SAVE10');
      expect(cart.discountAmount, 135.08);
      expect(cart.effectiveTotal, 1215.67);
    },
  );

  test(
    'removeCoupon -> DELETE /api/coupons/remove, returns the cart',
    () async {
      adapter.onDelete('/api/coupons/remove', (s) => s.reply(200, ok()));
      final cart = await service.removeCoupon();
      expect(cart.appliedCouponCode, isNull);
      expect(cart.effectiveTotal, 1350.75);
    },
  );
}
