import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/core/models/order.dart';
import 'package:vendora_mobile/core/utils/image_url.dart';

// Shaped exactly like backend DtoOrder / DtoOrderItem (BaseDto: id, createdAt, updatedAt).
Map<String, dynamic> _backendOrder() => {
  'id': 1,
  'createdAt': '2026-01-02T10:00:00',
  'updatedAt': '2026-01-02T10:05:00',
  'status': 'PARTIALLY_SHIPPED',
  'grandTotal': 120.00,
  'subtotal': 130.00,
  'discountAmount': 10.00,
  'appliedCouponCode': 'SAVE10',
  'orderDate': '2026-01-02T09:59:30.123456',
  'storeId': null,
  'storeName': null,
  'parentOrderId': null,
  'deliveredAt': null,
  'fullAddress': 'Main St 1, Istanbul',
  'items': [
    {
      'id': 10,
      'createdAt': '2026-01-02T10:00:00',
      'updatedAt': '2026-01-02T10:00:00',
      'productId': 5,
      'productName': 'Lamp',
      'productImageUrl': '/uploads/lamp.png',
      'quantity': 2,
      'price': 30.5,
    },
  ],
  'subOrders': [
    {
      'id': 2,
      'createdAt': '2026-01-02T10:00:00',
      'status': 'SHIPPED',
      'grandTotal': 60.0,
      'orderDate': '2026-01-02T09:59:30',
      'storeId': 7,
      'storeName': 'Acme',
      'parentOrderId': 1,
      'items': [],
      'subOrders': null,
    },
    {
      'id': 3,
      'createdAt': '2026-01-02T10:00:00',
      'status': 'PAID',
      'grandTotal': 60.0,
      'orderDate': '2026-01-02T09:59:30',
      'storeId': 8,
      'storeName': 'Beta',
      'parentOrderId': 1,
      'items': null,
      'subOrders': null,
    },
  ],
};

void main() {
  group('Order.fromJson', () {
    test('parses status string, items and sub-orders', () {
      final order = Order.fromJson(_backendOrder());

      expect(order.status, OrderStatus.PARTIALLY_SHIPPED);
      expect(order.grandTotal, 120.0);
      expect(order.items.single.subtotal, 61.0);
      expect(order.subOrders.map((o) => o.status), [
        OrderStatus.SHIPPED,
        OrderStatus.PAID,
      ]);
    });

    test('uses backend orderDate for the order date', () {
      final json = _backendOrder()..['createdAt'] = '1999-01-01T00:00:00';
      expect(Order.fromJson(json).createdAt, '2026-01-02T09:59:30.123456');
    });

    test('falls back to createdAt when orderDate is missing', () {
      final json = _backendOrder()..remove('orderDate');
      expect(Order.fromJson(json).createdAt, '2026-01-02T10:00:00');
    });

    test('reads item image from productImageUrl (prefixes relative path)', () {
      final item = Order.fromJson(_backendOrder()).items.single;
      expect(item.imageUrl, endsWith('/uploads/lamp.png'));
      expect(item.imageUrl, isNot(startsWith('/')));
    });

    test('resolves bare filename and bundled category image for items', () {
      OrderItem item(String? url) =>
          OrderItem.fromJson({'id': 1, 'productImageUrl': url});
      expect(item('lamp.png').imageUrl, endsWith('/uploads/lamp.png'));
      expect(
        item('categories/cat-apparel.jfif').image,
        const AssetImageSource('assets/images/categories/cat-apparel.jfif'),
      );
      expect(item('categories/cat-apparel.jfif').imageUrl, isNull);
      expect(item(null).imageUrl, isNull);
      expect(item(null).image, isA<NoImageSource>());
    });

    test('tolerates null items/subOrders from the backend', () {
      final sub = Order.fromJson(_backendOrder()).subOrders.last;
      expect(sub.items, isEmpty);
      expect(sub.subOrders, isEmpty);
    });

    test('unknown or missing status falls back to PENDING', () {
      expect(OrderStatus.fromString('NOPE'), OrderStatus.PENDING);
      expect(OrderStatus.fromString(null), OrderStatus.PENDING);
    });

    test('every enum name round-trips from the backend string', () {
      for (final s in OrderStatus.values) {
        expect(OrderStatus.fromString(s.name), s);
      }
    });
  });

  group('CreateOrderRequest.toJson', () {
    test('sends addressId (required by backend DtoOrderRequest)', () {
      expect(CreateOrderRequest(addressId: 9).toJson(), {'addressId': 9});
    });
  });

  group('Order.allItems', () {
    Map<String, dynamic> item(int id) => {
      'id': id,
      'productId': id,
      'productName': 'p$id',
      'price': 10,
      'quantity': 1,
    };

    test("uses the order's own items when present", () {
      final o = Order.fromJson({
        'id': 1,
        'items': [item(1)],
        'subOrders': [
          {
            'id': 2,
            'items': [item(1)],
          },
        ],
      });
      expect(o.allItems.map((i) => i.id), [1]);
    });

    test('multi-store master order collects items from sub-orders', () {
      final o = Order.fromJson({
        'id': 1,
        'items': [],
        'subOrders': [
          {
            'id': 2,
            'items': [item(1), item(2)],
          },
          {
            'id': 3,
            'items': [item(3)],
          },
        ],
      });
      expect(o.allItems.map((i) => i.id), [1, 2, 3]);
    });
  });
}
