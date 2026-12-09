import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/order.dart';
import 'package:vendora_mobile/core/services/seller_service.dart';
import 'package:vendora_mobile/core/services/shipment_service.dart';
import 'package:vendora_mobile/features/seller/orders/seller_order_detail_screen.dart';
import 'package:vendora_mobile/features/seller/orders/seller_orders_screen.dart';
import 'package:vendora_mobile/features/seller/shell/seller_shell.dart';

import '../../../support/screen_golden.dart';
import '../../../support/signed_in.dart';

class _MockSeller extends Mock implements SellerService {}

class _MockShipments extends Mock implements ShipmentService {}

Order _order(int id, OrderStatus status) => Order(
  id: id,
  status: status,
  grandTotal: 240,
  createdAt: '2026-01-02T09:00:00',
  storeId: 7,
  storeName: 'Acme',
  fullAddress: 'Barbaros Bulvari 21 D:3, Besiktas / Istanbul',
  items: [
    OrderItem(
      id: id * 10,
      productId: 1,
      productName: 'Ceramic table lamp',
      price: 120,
      quantity: 2,
    ),
  ],
);

GoRouter _router(String initial, Order? extra) => GoRouter(
  initialLocation: initial,
  initialExtra: extra,
  routes: [
    ShellRoute(
      builder: (context, state, child) => SellerShell(child: child),
      routes: [
        GoRoute(
          path: '/seller/orders',
          builder: (context, state) => const SellerOrdersScreen(),
        ),
        GoRoute(
          path: '/seller/orders/:id',
          builder: (context, state) => SellerOrderDetailScreen(
            subOrderId: int.parse(state.pathParameters['id']!),
            initial: state.extra as Order?,
          ),
        ),
      ],
    ),
  ],
);

void main() {
  final seller = _MockSeller();
  final shipments = _MockShipments();
  when(() => seller.getStoreOrders(7, page: 0, size: 20)).thenAnswer(
    (_) async => PageableResponse(
      content: [
        _order(1, OrderStatus.PAID),
        _order(2, OrderStatus.PAID),
        _order(3, OrderStatus.SHIPPED),
      ],
      totalPages: 1,
      totalElements: 3,
      pageNumber: 0,
    ),
  );
  when(() => shipments.getByOrder(any())).thenAnswer((_) async => null);
  final overrides = [
    ...signedInOverrides(role: 'CORPORATE', storeId: 7),
    sellerServiceProvider.overrideWithValue(seller),
    shipmentServiceProvider.overrideWithValue(shipments),
  ];

  screenGolden(
    'seller_orders_to_ship',
    overrides: overrides,
    home: () => Router.withConfig(config: _router('/seller/orders', null)),
  );

  screenGolden(
    'seller_order_detail_paid',
    overrides: overrides,
    home: () => Router.withConfig(
      config: _router('/seller/orders/1', _order(1, OrderStatus.PAID)),
    ),
  );
}
