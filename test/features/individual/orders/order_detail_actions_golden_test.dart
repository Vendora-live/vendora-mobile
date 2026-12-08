import 'package:alchemist/alchemist.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart'; // ignore: depend_on_referenced_packages
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/order.dart';
import 'package:vendora_mobile/core/models/refund.dart';
import 'package:vendora_mobile/core/models/shipment.dart';
import 'package:vendora_mobile/core/services/order_service.dart';
import 'package:vendora_mobile/core/services/refund_service.dart';
import 'package:vendora_mobile/core/services/shipment_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/individual/orders/order_detail_screen.dart';

import '../../../support/signed_in.dart';
import '../../../support/goldens.dart';

class MockOrderService extends Mock implements OrderService {}

class MockRefundService extends Mock implements RefundService {}

class MockShipmentService extends Mock implements ShipmentService {}

OrderItem _item(int id, String name, double price) => OrderItem(
  id: id,
  productId: id,
  productName: name,
  price: price,
  quantity: 1,
);

void main() {
  goldenTest(
    skip: skipGoldens,
    'order_detail_delivered_actions',
    fileName: 'order_detail_delivered_actions',
    pumpBeforeTest: (t) async {
      await precacheImages(t);
      await t.pumpAndSettle();
    },
    builder: () {
      final orders = MockOrderService();
      final refunds = MockRefundService();
      final shipments = MockShipmentService();
      // Delivered 1 hour before "now" so the window note is stable (7 days).
      final delivered = DateTime.now()
          .subtract(const Duration(hours: 1))
          .toIso8601String();
      when(() => orders.getOrder(823)).thenAnswer(
        (_) async => Order(
          id: 823,
          status: OrderStatus.PARTIALLY_DELIVERED,
          grandTotal: 1448.9,
          createdAt: '2026-12-01',
          subOrders: [
            Order(
              id: 1,
              status: OrderStatus.DELIVERED,
              grandTotal: 1448.9,
              createdAt: '2026-12-01',
              storeId: 4,
              storeName: 'TeknoMarket',
              deliveredAt: delivered,
              items: [
                _item(11, 'Wireless Headphones ANC Pro', 1249.9),
                _item(12, 'Smart Watch Strap', 199),
              ],
            ),
            Order(
              id: 2,
              status: OrderStatus.SHIPPED,
              grandTotal: 558,
              createdAt: '2026-12-01',
              storeId: 5,
              storeName: 'Moda Atolyesi',
              items: [_item(21, 'Cotton Basic T-Shirt', 558)],
            ),
          ],
        ),
      );
      when(
        () => refunds.getMyRefunds(
          page: any(named: 'page'),
          size: any(named: 'size'),
        ),
      ).thenAnswer(
        (_) async => PageableResponse(
          content: const [
            RefundRequest(
              id: 1,
              orderItemId: 12,
              productName: 'Smart Watch Strap',
              storeName: 'TeknoMarket',
              reason: 'r',
              status: RefundStatus.PENDING,
              refundAmount: 199,
            ),
          ],
          totalPages: 1,
          totalElements: 1,
          pageNumber: 0,
        ),
      );
      when(() => shipments.getByOrder(1)).thenAnswer(
        (_) async => const Shipment(
          id: 1,
          trackingNumber: 'FRK-8A21C9F0',
          warehouse: 'Istanbul',
          mode: 'STANDARD',
          status: ShipmentStatus.DELIVERED,
        ),
      );
      when(() => shipments.getByOrder(2)).thenAnswer(
        (_) async => Shipment(
          id: 2,
          trackingNumber: 'FRK-1F0B77D2',
          warehouse: 'Ankara',
          mode: 'STANDARD',
          status: ShipmentStatus.IN_TRANSIT,
          estimatedDeliveryDate: DateTime(2026, 12, 8),
        ),
      );
      return GoldenTestGroup(
        scenarioConstraints: const BoxConstraints(
          maxWidth: 360,
          maxHeight: 900,
        ),
        children: [
          for (final t in [('light', AppTheme.light), ('dark', AppTheme.dark)])
            GoldenTestScenario(
              name: t.$1,
              child: SizedBox(
                width: 360,
                height: 900,
                child: ProviderScope(
                  overrides: [
                    ...signedInOverrides(),
                    orderServiceProvider.overrideWithValue(orders),
                    refundServiceProvider.overrideWithValue(refunds),
                    shipmentServiceProvider.overrideWithValue(shipments),
                  ],
                  child: MaterialApp(
                    debugShowCheckedModeBanner: false,
                    theme: t.$2,
                    localizationsDelegates:
                        GlobalMaterialLocalizations.delegates,
                    supportedLocales: const [Locale('en'), Locale('tr')],
                    home: const OrderDetailScreen(orderId: 823),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}
