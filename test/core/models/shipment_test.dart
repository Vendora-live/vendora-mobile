import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/core/models/shipment.dart';

void main() {
  test('Shipment.fromJson maps the full DtoShipment', () {
    final s = Shipment.fromJson({
      'id': 3,
      'orderId': 102,
      'trackingNumber': 'FRK-8A21C9F0',
      'warehouse': 'Istanbul',
      'mode': 'STANDARD',
      'status': 'IN_TRANSIT',
      'estimatedDeliveryDate': '2026-12-08T10:00:00',
      'deliveryAddress': 'secret street',
    });
    expect(s.trackingNumber, 'FRK-8A21C9F0');
    expect(s.warehouse, 'Istanbul');
    expect(s.mode, 'STANDARD');
    expect(s.status, ShipmentStatus.IN_TRANSIT);
    expect(s.estimatedDeliveryDate, DateTime(2026, 12, 8, 10));
  });

  test('Shipment.fromJson maps the slim DtoShipmentTracking', () {
    final s = Shipment.fromJson({
      'id': 3,
      'createdAt': '2026-12-01T09:00:00',
      'updatedAt': '2026-12-02T09:00:00',
      'trackingNumber': 'FRK-1',
      'warehouse': 'Ankara',
      'mode': 'EXPRESS',
      'status': 'DELIVERED',
      'estimatedDeliveryDate': null,
    });
    expect(s.status, ShipmentStatus.DELIVERED);
    expect(s.estimatedDeliveryDate, isNull);
  });

  test('every backend status parses; unknown falls back to PENDING', () {
    for (final s in [
      'PENDING',
      'LABEL_CREATED',
      'IN_TRANSIT',
      'OUT_FOR_DELIVERY',
      'DELIVERED',
      'RETURNED',
      'CANCELLED',
    ]) {
      expect(ShipmentStatus.fromString(s).name, s);
    }
    expect(ShipmentStatus.fromString(null), ShipmentStatus.PENDING);
  });

  test('terminal statuses', () {
    expect(ShipmentStatus.RETURNED.isTerminalFailure, isTrue);
    expect(ShipmentStatus.CANCELLED.isTerminalFailure, isTrue);
    expect(ShipmentStatus.DELIVERED.isTerminalFailure, isFalse);
  });
}
