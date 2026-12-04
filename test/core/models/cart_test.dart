import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/core/config/app_config.dart';
import 'package:vendora_mobile/core/models/cart.dart';
import 'package:vendora_mobile/core/utils/image_url.dart';

Map<String, dynamic> _cartJson({
  String? coupon,
  num? discountAmount,
  num finalTotal = 1200.5,
}) => {
  'id': 42,
  'createdAt': '2026-12-01T10:00:00',
  'updatedAt': '2026-12-02T11:30:00',
  'userId': 7,
  'items': [
    {
      'id': 5,
      'quantity': 2,
      'productId': 11,
      'productName': 'Wireless Mouse',
      'productPrice': 450.25,
      'productImageUrl': '/uploads/products/mouse.jpg',
      'totalLinePrice': 900.5,
    },
    {
      'id': 6,
      'quantity': 1,
      'productId': 12,
      'productName': 'USB Hub',
      'productPrice': 300,
      'productImageUrl': 'https://cdn.example.com/hub.png',
      'totalLinePrice': 300,
    },
  ],
  'totalPrice': 1200.5,
  'totalItems': 3,
  'appliedCouponCode': coupon,
  'discountAmount': discountAmount,
  'finalTotal': finalTotal,
};

void main() {
  group('Cart.fromJson (backend DtoCart)', () {
    test('maps id, userId, totalPrice and items', () {
      final cart = Cart.fromJson(_cartJson());
      expect(cart.cartId, '42');
      expect(cart.userId, 7);
      expect(cart.total, 1200.5);
      expect(cart.items, hasLength(2));
      expect(cart.itemCount, 3);
    });

    test('maps item fields from DtoCartItem names', () {
      final item = Cart.fromJson(_cartJson()).items.first;
      expect(item.itemId, 5);
      expect(item.productId, 11);
      expect(item.productName, 'Wireless Mouse');
      expect(item.unitPrice, 450.25);
      expect(item.quantity, 2);
      expect(item.subtotal, 900.5);
    });

    test('prefixes relative image url with base url, keeps absolute', () {
      final items = Cart.fromJson(_cartJson()).items;
      expect(
        items[0].imageUrl,
        '${AppConfig.baseUrl}/uploads/products/mouse.jpg',
      );
      expect(items[1].imageUrl, 'https://cdn.example.com/hub.png');
    });

    test('resolves bare filename and bundled category image', () {
      CartItem item(String? url) =>
          CartItem.fromJson({'id': 1, 'productImageUrl': url});
      expect(
        item('hoodie.jpg').imageUrl,
        '${AppConfig.baseUrl}/uploads/hoodie.jpg',
      );
      expect(
        item('hoodie.jpg').image,
        NetworkImageSource('${AppConfig.baseUrl}/uploads/hoodie.jpg'),
      );
      expect(
        item('categories/cat-apparel.jfif').image,
        const AssetImageSource('assets/images/categories/cat-apparel.jfif'),
      );
      expect(item('categories/cat-apparel.jfif').imageUrl, isNull);
      expect(item(null).image, isA<NoImageSource>());
    });

    test('without coupon: no discount, effectiveTotal is totalPrice', () {
      final cart = Cart.fromJson(_cartJson());
      expect(cart.appliedCouponCode, isNull);
      expect(cart.discountAmount, isNull);
      expect(cart.discountedTotal, isNull);
      expect(cart.effectiveTotal, 1200.5);
    });

    test('with coupon: exposes coupon, discount and finalTotal', () {
      final cart = Cart.fromJson(
        _cartJson(
          coupon: 'SAVE10',
          discountAmount: 120.05,
          finalTotal: 1080.45,
        ),
      );
      expect(cart.appliedCouponCode, 'SAVE10');
      expect(cart.discountAmount, 120.05);
      expect(cart.discountedTotal, 1080.45);
      expect(cart.effectiveTotal, 1080.45);
    });

    test('zero discount is treated as no discount', () {
      final cart = Cart.fromJson(_cartJson(discountAmount: 0));
      expect(cart.discountedTotal, isNull);
      expect(cart.effectiveTotal, 1200.5);
    });

    test('empty cart payload parses', () {
      final cart = Cart.fromJson({
        'id': 1,
        'userId': 7,
        'items': [],
        'totalPrice': 0,
        'totalItems': 0,
        'finalTotal': 0,
      });
      expect(cart.items, isEmpty);
      expect(cart.itemCount, 0);
      expect(cart.effectiveTotal, 0);
    });
  });
}
