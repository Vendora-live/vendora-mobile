import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/core/models/app_notification.dart';

void main() {
  test('reads a price drop as the backend sends it', () {
    final n = AppNotification.fromJson({
      'id': 7,
      'type': 'FAVORITE_PRICE_DROPPED',
      'orderId': null,
      'refundId': null,
      'productId': 12,
      'data': {
        'productName': 'Mug',
        'imageUrl': '/uploads/a.png',
        'oldPrice': 100,
        'newPrice': 80.5,
      },
      'createdAt': '2026-12-26T10:00:00Z',
      'readAt': null,
    });
    expect(n.type, NotificationType.favoritePriceDropped);
    expect(n.productId, 12);
    expect(n.productName, 'Mug');
    expect(n.imageUrl, '/uploads/a.png');
    expect(n.oldPrice, 100);
    expect(n.newPrice, 80.5);
    expect(n.createdAt, DateTime.utc(2026, 12, 26, 10));
    expect(n.isRead, isFalse);
    expect(n.read().isRead, isTrue);
    expect(n.read().productName, 'Mug');
  });

  test('every backend type is known; a newer one does not crash', () {
    AppNotification of(String type) => AppNotification.fromJson({
      'id': 1,
      'type': type,
      'orderId': 871,
      'data': {'amount': 2695.0},
      'createdAt': '2026-12-26T10:00:00Z',
      'readAt': '2026-12-26T10:05:00Z',
    });
    for (final type in [
      'NEW_ORDER',
      'ORDER_SHIPPED',
      'ORDER_DELIVERED',
      'REFUND_APPROVED',
      'REFUND_REJECTED',
      'EXTRA_PAYMENT_REFUNDED',
      'FAVORITE_PRICE_DROPPED',
    ]) {
      expect(of(type).type.apiName, type);
    }
    expect(of('SOMETHING_NEW').type, NotificationType.unknown);
    expect(of('NEW_ORDER').amount, 2695);
    expect(of('NEW_ORDER').orderId, 871);
    expect(of('NEW_ORDER').isRead, isTrue);
  });
}
