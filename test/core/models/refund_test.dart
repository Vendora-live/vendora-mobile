import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/core/models/refund.dart';

void main() {
  test('RefundRequest.fromJson maps DtoRefundResponse', () {
    final r = RefundRequest.fromJson({
      'id': 5,
      'orderItemId': 11,
      'productName': 'Headphones',
      'subOrderId': 102,
      'masterOrderId': 101,
      'storeName': 'TeknoMarket',
      'reason': 'Broken',
      'status': 'REJECTED',
      'rejectionReason': 'Used item',
      'refundAmount': 199.5,
    });
    expect(r.id, 5);
    expect(r.orderItemId, 11);
    expect(r.productName, 'Headphones');
    expect(r.subOrderId, 102);
    expect(r.masterOrderId, 101);
    expect(r.storeName, 'TeknoMarket');
    expect(r.reason, 'Broken');
    expect(r.status, RefundStatus.REJECTED);
    expect(r.rejectionReason, 'Used item');
    expect(r.refundAmount, 199.5);
  });

  test('RefundRequest.fromJson tolerates missing optional fields', () {
    final r = RefundRequest.fromJson({
      'id': 1,
      'orderItemId': 2,
      'status': 'PENDING',
    });
    expect(r.rejectionReason, isNull);
    expect(r.productName, '');
    expect(r.refundAmount, 0);
  });

  test('RefundRequest.fromJson maps customerName and createdAt', () {
    final r = RefundRequest.fromJson({
      'id': 5,
      'orderItemId': 11,
      'status': 'PENDING',
      'customerName': 'F*** D***',
      'createdAt': '2026-12-01T10:30:00',
    });
    expect(r.customerName, 'F*** D***');
    expect(r.createdAt, DateTime(2026, 12, 1, 10, 30));
    final bare = RefundRequest.fromJson({
      'orderItemId': 2,
      'status': 'PENDING',
    });
    expect(bare.customerName, isNull);
    expect(bare.createdAt, isNull);
  });

  test('every backend status parses; unknown falls back to PENDING', () {
    for (final s in ['PENDING', 'APPROVED', 'REJECTED', 'REFUNDED', 'FAILED']) {
      expect(RefundStatus.fromString(s).name, s);
    }
    expect(RefundStatus.fromString('??'), RefundStatus.PENDING);
  });
}
