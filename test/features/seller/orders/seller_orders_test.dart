import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/order.dart';
import 'package:vendora_mobile/core/models/shipment.dart';
import 'package:vendora_mobile/core/services/seller_service.dart';
import 'package:vendora_mobile/core/services/shipment_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/seller/orders/seller_order_detail_screen.dart';
import 'package:vendora_mobile/features/seller/orders/seller_orders_screen.dart';
import 'package:vendora_mobile/core/theme/seller_theme.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';
import 'package:vendora_mobile/features/shared/widgets/empty_state.dart';
import 'package:vendora_mobile/features/shared/widgets/error_retry_view.dart';

import '../../../support/signed_in.dart';

class MockSellerService extends Mock implements SellerService {}

class MockShipmentService extends Mock implements ShipmentService {}

Order _order(
  int id,
  OrderStatus status, {
  String? address = 'Main St 1',
  String? customer,
}) => Order(
  id: id,
  customerName: customer,
  status: status,
  grandTotal: 100.0 + id,
  createdAt: '2026-01-02T09:00:00',
  storeId: 7,
  storeName: 'Acme',
  fullAddress: address,
  items: [
    OrderItem(
      id: id * 10,
      productId: 1,
      productName: 'Lamp $id',
      price: 50,
      quantity: 2,
    ),
  ],
);

PageableResponse<Order> _page(List<Order> orders, {int totalPages = 1}) =>
    PageableResponse(
      content: orders,
      totalPages: totalPages,
      totalElements: orders.length,
      pageNumber: 0,
    );

Shipment _shipment(
  String number, [
  ShipmentStatus status = ShipmentStatus.LABEL_CREATED,
]) => Shipment(
  id: 1,
  trackingNumber: number,
  warehouse: 'Acme',
  mode: 'STANDARD',
  status: status,
);

void main() {
  late MockSellerService seller;
  late MockShipmentService shipments;

  setUp(() {
    seller = MockSellerService();
    shipments = MockShipmentService();
    when(() => shipments.getByOrder(any())).thenAnswer((_) async => null);
  });

  Future<GoRouter> pump(
    WidgetTester t, {
    String initial = '/seller/orders',
    Order? extra,
    ThemeData? theme,
  }) async {
    final container = ProviderContainer(
      overrides: [
        ...signedInOverrides(role: 'CORPORATE', storeId: 7),
        sellerServiceProvider.overrideWithValue(seller),
        shipmentServiceProvider.overrideWithValue(shipments),
      ],
    );
    addTearDown(container.dispose);
    await container.read(authProvider.notifier).initFuture;
    final router = GoRouter(
      initialLocation: initial,
      initialExtra: extra,
      routes: [
        GoRoute(
          path: '/seller/orders',
          builder: (_, _) => const SellerOrdersScreen(),
        ),
        GoRoute(
          path: '/seller/orders/:id',
          builder: (_, state) => SellerOrderDetailScreen(
            subOrderId: int.parse(state.pathParameters['id']!),
            initial: state.extra as Order?,
          ),
        ),
      ],
    );
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: sellerTheme(theme ?? AppTheme.light),
          routerConfig: router,
        ),
      ),
    );
    await t.pumpAndSettle();
    return router;
  }

  Finder card(int id) => find.byKey(Key('seller-order-card-$id'));
  final handButton = find.byKey(const Key('seller-hand-button'));
  final confirmButton = find.byKey(const Key('seller-hand-confirm'));

  group('SellerOrdersScreen', () {
    setUp(() {
      when(() => seller.getStoreOrders(7, page: 0, size: 20)).thenAnswer(
        (_) async => _page([
          _order(1, OrderStatus.PAID),
          _order(2, OrderStatus.SHIPPED),
          _order(3, OrderStatus.PAID),
          _order(4, OrderStatus.DELIVERED),
        ]),
      );
    });

    testWidgets('to ship tab shows only PAID', (t) async {
      await pump(t);
      expect(card(1), findsOneWidget);
      expect(card(3), findsOneWidget);
      expect(card(2), findsNothing);
      expect(card(4), findsNothing);

      await t.tap(find.text('seller.orders.tabShipped'));
      await t.pumpAndSettle();
      expect(card(2), findsOneWidget);
      expect(card(1), findsNothing);

      await t.tap(find.text('seller.orders.tabAll'));
      await t.pumpAndSettle();
      for (final id in [1, 2, 3, 4]) {
        expect(card(id), findsOneWidget);
      }
    });

    testWidgets('initialTab selects the starting tab', (t) async {
      final container = ProviderContainer(
        overrides: [
          ...signedInOverrides(role: 'CORPORATE', storeId: 7),
          sellerServiceProvider.overrideWithValue(seller),
        ],
      );
      addTearDown(container.dispose);
      await container.read(authProvider.notifier).initFuture;
      await t.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: sellerTheme(AppTheme.light),
            home: const SellerOrdersScreen(initialTab: 2),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(card(4), findsOneWidget);
    });

    testWidgets('card shows the customer name when present', (t) async {
      when(() => seller.getStoreOrders(7, page: 0, size: 20)).thenAnswer(
        (_) async => _page([
          _order(1, OrderStatus.PAID, customer: 'F*** D***'),
          _order(3, OrderStatus.PAID),
        ]),
      );
      await pump(t);
      expect(find.text('F*** D***'), findsOneWidget);
      expect(card(3), findsOneWidget);
    });

    testWidgets('tapping a card opens its detail', (t) async {
      await pump(t);
      await t.tap(card(1));
      await t.pumpAndSettle();
      expect(find.byType(SellerOrderDetailScreen), findsOneWidget);
      expect(handButton, findsOneWidget);
    });

    testWidgets('network error shows retry and retry reloads', (t) async {
      var calls = 0;
      when(() => seller.getStoreOrders(7, page: 0, size: 20)).thenAnswer((
        _,
      ) async {
        calls++;
        if (calls == 1) {
          throw DioException(
            requestOptions: RequestOptions(),
            type: DioExceptionType.connectionError,
          );
        }
        return _page([_order(1, OrderStatus.PAID)]);
      });
      await pump(t);
      expect(find.byType(ErrorRetryView), findsOneWidget);

      await t.tap(find.byType(FilledButton));
      await t.pumpAndSettle();
      expect(find.byType(ErrorRetryView), findsNothing);
      expect(card(1), findsOneWidget);
    });

    testWidgets('empty list shows a friendly empty state', (t) async {
      when(
        () => seller.getStoreOrders(7, page: 0, size: 20),
      ).thenAnswer((_) async => _page([_order(2, OrderStatus.SHIPPED)]));
      await pump(t);
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('seller.orders.emptyShip'), findsOneWidget);
    });

    testWidgets('loads the next page when the footer is reached', (t) async {
      when(() => seller.getStoreOrders(7, page: 0, size: 20)).thenAnswer(
        (_) async => _page([_order(1, OrderStatus.PAID)], totalPages: 2),
      );
      when(
        () => seller.getStoreOrders(7, page: 1, size: 20),
      ).thenAnswer((_) async => _page([_order(5, OrderStatus.PAID)]));
      await pump(t);
      expect(card(1), findsOneWidget);
      expect(card(5), findsOneWidget);
      verify(() => seller.getStoreOrders(7, page: 1, size: 20)).called(1);
    });
  });

  group('SellerOrderDetailScreen', () {
    testWidgets('shows items, address and status', (t) async {
      await pump(
        t,
        initial: '/seller/orders/1',
        extra: _order(1, OrderStatus.PAID),
      );
      expect(find.text('Lamp 1'), findsOneWidget);
      expect(find.text('Main St 1'), findsOneWidget);
      expect(find.text('seller.orders.shipTo'), findsOneWidget);
    });

    testWidgets('detail shows the customer when present', (t) async {
      await pump(
        t,
        initial: '/seller/orders/1',
        extra: _order(1, OrderStatus.PAID, customer: 'F*** D***'),
      );
      expect(find.text('F*** D***'), findsOneWidget);
      expect(find.text('seller.common.customer'), findsOneWidget);
    });

    testWidgets('detail without customer shows no customer row', (t) async {
      await pump(
        t,
        initial: '/seller/orders/1',
        extra: _order(1, OrderStatus.PAID),
      );
      expect(find.text('seller.common.customer'), findsNothing);
      expect(find.text('seller.orders.items'), findsOneWidget);
    });

    testWidgets('without initial it finds the order in the list', (t) async {
      when(
        () => seller.getStoreOrders(7, page: 0, size: 20),
      ).thenAnswer((_) async => _page([_order(9, OrderStatus.PAID)]));
      await pump(t, initial: '/seller/orders/9');
      expect(find.text('Lamp 9'), findsOneWidget);
      expect(handButton, findsOneWidget);
    });

    testWidgets('hand to carrier sends one request and shows tracking', (
      t,
    ) async {
      final c = Completer<Shipment>();
      when(
        () => seller.handToCarrier(
          subOrderId: any(named: 'subOrderId'),
          warehouse: any(named: 'warehouse'),
        ),
      ).thenAnswer((_) => c.future);
      when(
        () => seller.getStoreOrders(7, page: 0, size: 20),
      ).thenAnswer((_) async => _page([]));
      await pump(
        t,
        initial: '/seller/orders/1',
        extra: _order(1, OrderStatus.PAID),
      );

      await t.tap(handButton);
      await t.pumpAndSettle();
      expect(find.text('seller.ship.handTitle'), findsOneWidget);
      expect(find.text('seller.ship.carrierName'), findsOneWidget);

      await t.tap(confirmButton);
      await t.pump();
      await t.tap(confirmButton, warnIfMissed: false);
      await t.pump();
      c.complete(_shipment('VK-1234'));
      await t.pumpAndSettle();

      verify(
        () => seller.handToCarrier(subOrderId: 1, warehouse: 'Acme'),
      ).called(1);
      expect(confirmButton, findsNothing);
      expect(handButton, findsNothing);
      expect(find.text('VK-1234'), findsOneWidget);
      expect(find.text('seller.ship.toastShipped'), findsOneWidget);
    });

    testWidgets('backend error keeps the sheet open and the order PAID', (
      t,
    ) async {
      when(
        () => seller.handToCarrier(
          subOrderId: any(named: 'subOrderId'),
          warehouse: any(named: 'warehouse'),
        ),
      ).thenThrow(
        DioException(
          requestOptions: RequestOptions(),
          type: DioExceptionType.connectionError,
        ),
      );
      await pump(
        t,
        initial: '/seller/orders/1',
        extra: _order(1, OrderStatus.PAID),
      );
      await t.tap(handButton);
      await t.pumpAndSettle();
      await t.tap(confirmButton);
      await t.pumpAndSettle();

      expect(find.byType(SnackBar), findsOneWidget);
      expect(confirmButton, findsOneWidget);
      // Button is usable again for a retry.
      expect(
        t
            .widget<FilledButton>(
              find.descendant(
                of: confirmButton,
                matching: find.byType(FilledButton),
              ),
            )
            .onPressed,
        isNotNull,
      );
      expect(find.text('VK-1234'), findsNothing);
    });

    testWidgets('SHIPPED order shows the carrier tracking card', (t) async {
      when(
        () => shipments.getByOrder(2),
      ).thenAnswer((_) async => _shipment('VK-777', ShipmentStatus.IN_TRANSIT));
      await pump(
        t,
        initial: '/seller/orders/2',
        extra: _order(2, OrderStatus.SHIPPED),
      );
      expect(find.text('VK-777'), findsOneWidget);
      expect(find.text('seller.ship.tlTransit'), findsOneWidget);
      expect(handButton, findsNothing);
    });

    for (final status in [
      OrderStatus.PAID,
      OrderStatus.SHIPPED,
      OrderStatus.DELIVERED,
    ]) {
      testWidgets('no delivered action exists (${status.name})', (t) async {
        await pump(t, initial: '/seller/orders/5', extra: _order(5, status));
        // The only possible action is "hand to carrier", and only when PAID.
        expect(
          find.byType(FilledButton),
          findsNWidgets(status == OrderStatus.PAID ? 1 : 0),
        );
        expect(find.byType(OutlinedButton), findsNothing);
        expect(find.byType(TextButton), findsNothing);
      });
    }
  });
}
