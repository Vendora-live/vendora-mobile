import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/core/models/order.dart';

void main() {
  group('Order.fromJson', () {
    test('parses status string, items and sub-orders', () {
      final order = Order.fromJson({
        'id': 1,
        'status': 'PARTIALLY_SHIPPED',
        'grandTotal': 120,
        'createdAt': '2026-01-02T10:00:00',
        'items': [
          {
            'id': 10,
            'productId': 5,
            'productName': 'Lamp',
            'price': 30.5,
            'quantity': 2,
          },
        ],
        'subOrders': [
          {'id': 2, 'status': 'SHIPPED', 'grandTotal': 60.0, 'createdAt': 'x'},
          {'id': 3, 'status': 'PAID', 'grandTotal': 60.0, 'createdAt': 'x'},
        ],
      });

      expect(order.status, OrderStatus.PARTIALLY_SHIPPED);
      expect(order.grandTotal, 120.0);
      expect(order.items.single.subtotal, 61.0);
      expect(order.subOrders.map((o) => o.status),
          [OrderStatus.SHIPPED, OrderStatus.PAID]);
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
}
