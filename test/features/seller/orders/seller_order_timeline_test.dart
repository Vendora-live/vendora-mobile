import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/order.dart';
import 'package:vendora_mobile/core/models/shipment.dart';
import 'package:vendora_mobile/core/services/seller_service.dart';
import 'package:vendora_mobile/core/services/shipment_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/core/theme/seller_theme.dart';
import 'package:vendora_mobile/features/seller/orders/seller_order_detail_screen.dart';

import '../../../support/signed_in.dart';

class _MockSellerService extends Mock implements SellerService {}

class _MockShipmentService extends Mock implements ShipmentService {}

Order _order(OrderStatus status) => Order(
  id: 3,
  status: status,
  grandTotal: 100,
  createdAt: '2026-01-02T09:00:00',
  storeId: 7,
  storeName: 'Acme',
  items: [
    OrderItem(id: 1, productId: 1, productName: 'Lamp', price: 50, quantity: 2),
  ],
);

Shipment _shipment(ShipmentStatus status) => Shipment(
  id: 1,
  trackingNumber: 'VK-1',
  warehouse: 'Acme',
  mode: 'STANDARD',
  status: status,
);

void main() {
  late _MockShipmentService shipments;

  setUp(() => shipments = _MockShipmentService());

  Future<void> pump(
    WidgetTester t,
    ShipmentStatus shipment, {
    OrderStatus order = OrderStatus.SHIPPED,
  }) async {
    when(
      () => shipments.getByOrder(3),
    ).thenAnswer((_) async => _shipment(shipment));
    final container = ProviderContainer(
      overrides: [
        ...signedInOverrides(role: 'CORPORATE', storeId: 7),
        sellerServiceProvider.overrideWithValue(_MockSellerService()),
        shipmentServiceProvider.overrideWithValue(shipments),
      ],
    );
    addTearDown(container.dispose);
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: sellerTheme(AppTheme.light),
          home: SellerOrderDetailScreen(subOrderId: 3, initial: _order(order)),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Finder step(String name, String state) =>
      find.byKey(Key('seller-step-$name-$state'));

  testWidgets('timeline marks in transit as now when shipment is IN_TRANSIT', (
    t,
  ) async {
    await pump(t, ShipmentStatus.IN_TRANSIT);
    expect(step('placed', 'done'), findsOneWidget);
    expect(step('ship', 'done'), findsOneWidget);
    expect(step('transit', 'now'), findsOneWidget);
    expect(step('out', 'todo'), findsOneWidget);
    expect(step('delivered', 'todo'), findsOneWidget);
  });

  testWidgets('timeline shows out for delivery step', (t) async {
    await pump(t, ShipmentStatus.OUT_FOR_DELIVERY);
    expect(find.text('tracking.status.OUT_FOR_DELIVERY'), findsOneWidget);
    expect(step('transit', 'done'), findsOneWidget);
    expect(step('out', 'now'), findsOneWidget);
    expect(step('delivered', 'todo'), findsOneWidget);
  });

  testWidgets('delivered marks every step done', (t) async {
    await pump(t, ShipmentStatus.DELIVERED, order: OrderStatus.DELIVERED);
    for (final n in ['placed', 'ship', 'transit', 'out', 'delivered']) {
      expect(step(n, 'done'), findsOneWidget, reason: n);
    }
  });

  testWidgets('label created marks handed as now', (t) async {
    await pump(t, ShipmentStatus.LABEL_CREATED);
    expect(step('placed', 'done'), findsOneWidget);
    expect(step('ship', 'now'), findsOneWidget);
    expect(step('transit', 'todo'), findsOneWidget);
    expect(step('out', 'todo'), findsOneWidget);
  });

  testWidgets('returned shows the status as the final now step', (t) async {
    await pump(t, ShipmentStatus.RETURNED);
    expect(step('ship', 'done'), findsOneWidget);
    expect(step('RETURNED', 'now'), findsOneWidget);
    expect(find.text('tracking.status.RETURNED'), findsOneWidget);
    expect(step('transit', 'todo'), findsNothing);
  });

  testWidgets('refresh updates the status card when opened with initial', (
    t,
  ) async {
    final seller = _MockSellerService();
    var loads = 0;
    when(() => seller.getStoreOrders(7, page: 0, size: 20)).thenAnswer((
      _,
    ) async {
      final status = loads++ == 0 ? OrderStatus.SHIPPED : OrderStatus.DELIVERED;
      return PageableResponse(
        content: [_order(status)],
        totalPages: 1,
        totalElements: 1,
        pageNumber: 0,
      );
    });
    when(
      () => shipments.getByOrder(3),
    ).thenAnswer((_) async => _shipment(ShipmentStatus.IN_TRANSIT));
    final container = ProviderContainer(
      overrides: [
        ...signedInOverrides(role: 'CORPORATE', storeId: 7),
        sellerServiceProvider.overrideWithValue(seller),
        shipmentServiceProvider.overrideWithValue(shipments),
      ],
    );
    addTearDown(container.dispose);
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: sellerTheme(AppTheme.light),
          home: SellerOrderDetailScreen(
            subOrderId: 3,
            initial: _order(OrderStatus.SHIPPED),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('orders.status.SHIPPED'), findsOneWidget);

    await t.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await t.pumpAndSettle();

    expect(find.text('orders.status.DELIVERED'), findsOneWidget);
    expect(find.text('orders.status.SHIPPED'), findsNothing);
  });
}
