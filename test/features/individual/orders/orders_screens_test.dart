import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart'; // ignore: depend_on_referenced_packages
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/order.dart';
import 'package:vendora_mobile/core/services/order_service.dart';
import 'package:vendora_mobile/core/services/shipment_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/individual/orders/order_detail_screen.dart';
import 'package:vendora_mobile/features/individual/orders/orders_screen.dart';
import 'package:vendora_mobile/features/shared/widgets/app_image.dart';
import 'package:vendora_mobile/features/shared/widgets/empty_state.dart';
import 'package:vendora_mobile/features/shared/widgets/error_retry_view.dart';
import 'package:vendora_mobile/features/shared/widgets/price_text.dart';
import 'package:vendora_mobile/features/shared/widgets/skeleton.dart';
import 'package:vendora_mobile/features/shared/widgets/status_badge.dart';

class MockOrderService extends Mock implements OrderService {}

class MockShipmentService extends Mock implements ShipmentService {}

Order _order(int id, {List<OrderItem> items = const []}) => Order(
  id: id,
  status: OrderStatus.PAID,
  grandTotal: 10,
  createdAt: '2025-01-02',
  items: items,
);

OrderItem _item(int id) => OrderItem(
  id: id,
  productId: id,
  productName: 'Item $id',
  price: 5,
  quantity: 2,
);

PageableResponse<Order> _page(List<int> ids, {int totalPages = 1}) =>
    PageableResponse(
      content: ids.map(_order).toList(),
      totalPages: totalPages,
      totalElements: ids.length,
      pageNumber: 0,
    );

void main() {
  late MockOrderService service;
  late MockShipmentService shipments;

  Future<void> pump(WidgetTester t, Widget screen, {Locale? locale}) =>
      t.pumpWidget(
        ProviderScope(
          overrides: [
            orderServiceProvider.overrideWithValue(service),
            shipmentServiceProvider.overrideWithValue(shipments),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            locale: locale,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: const [Locale('en'), Locale('tr')],
            home: screen,
          ),
        ),
      );

  setUp(() {
    service = MockOrderService();
    shipments = MockShipmentService();
    when(() => shipments.getByOrder(any())).thenAnswer((_) async => null);
  });

  group('OrdersScreen', () {
    testWidgets('shows loader, then order cards', (t) async {
      final c = Completer<PageableResponse<Order>>();
      when(() => service.getOrders(page: 0)).thenAnswer((_) => c.future);
      await pump(t, const OrdersScreen());
      expect(find.byType(Skeleton), findsWidgets);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      c.complete(_page([1, 2]));
      await t.pumpAndSettle();
      expect(find.byType(Skeleton), findsNothing);
      expect(find.byKey(const Key('order-card-1')), findsOneWidget);
      expect(find.byKey(const Key('order-card-2')), findsOneWidget);
    });

    testWidgets('card shows status badge, price, item count, thumbnails', (
      t,
    ) async {
      when(() => service.getOrders(page: 0)).thenAnswer(
        (_) async => PageableResponse(
          content: [
            _order(1, items: [_item(1), _item(2), _item(3), _item(4)]),
          ],
          totalPages: 1,
          totalElements: 1,
          pageNumber: 0,
        ),
      );
      await pump(t, const OrdersScreen());
      await t.pumpAndSettle();
      expect(find.byType(StatusBadge), findsOneWidget);
      expect(find.byType(PriceText), findsOneWidget);
      expect(find.byType(AppImage), findsNWidgets(3)); // first 3 only
      expect(find.textContaining('orders.itemOther'), findsOneWidget);
    });

    testWidgets('date follows the locale, no hardcoded Turkish months', (
      t,
    ) async {
      when(
        () => service.getOrders(page: 0),
      ).thenAnswer((_) async => _page([1]));
      await pump(t, const OrdersScreen(), locale: const Locale('en'));
      await t.pumpAndSettle();
      expect(find.text('Jan 2, 2025'), findsOneWidget);

      await pump(t, const OrdersScreen(), locale: const Locale('tr'));
      await t.pumpAndSettle();
      expect(find.text('2 Oca 2025'), findsOneWidget);
    });

    testWidgets('error shows ErrorRetryView and retry refetches', (t) async {
      when(() => service.getOrders(page: 0)).thenThrow(Exception('SECRET'));
      await pump(t, const OrdersScreen());
      await t.pumpAndSettle();
      expect(find.byType(ErrorRetryView), findsOneWidget);
      expect(find.textContaining('SECRET'), findsNothing);

      when(
        () => service.getOrders(page: 0),
      ).thenAnswer((_) async => _page([3]));
      await t.tap(find.byType(FilledButton));
      await t.pumpAndSettle();
      expect(find.byType(ErrorRetryView), findsNothing);
      expect(find.byKey(const Key('order-card-3')), findsOneWidget);
    });

    testWidgets('empty list shows empty state', (t) async {
      when(() => service.getOrders(page: 0)).thenAnswer((_) async => _page([]));
      await pump(t, const OrdersScreen());
      await t.pumpAndSettle();
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('orders.noOrders'), findsOneWidget);
      expect(find.text('Henüz Sipariþ Yok'), findsNothing);
    });

    testWidgets('load-more failure keeps list and shows retry footer', (
      t,
    ) async {
      when(
        () => service.getOrders(page: 0),
      ).thenAnswer((_) async => _page([1], totalPages: 2));
      when(() => service.getOrders(page: 1)).thenThrow(Exception('x'));
      await pump(t, const OrdersScreen());
      await t.pumpAndSettle();
      expect(find.byKey(const Key('order-card-1')), findsOneWidget);
      expect(find.byKey(const Key('orders-load-more-retry')), findsOneWidget);

      when(
        () => service.getOrders(page: 1),
      ).thenAnswer((_) async => _page([2], totalPages: 2));
      await t.tap(find.byKey(const Key('orders-load-more-retry')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('order-card-2')), findsOneWidget);
    });
  });

  group('OrderDetailScreen', () {
    testWidgets('shows loader then order', (t) async {
      final c = Completer<Order>();
      when(() => service.getOrder(5)).thenAnswer((_) => c.future);
      await pump(t, const OrderDetailScreen(orderId: 5));
      expect(find.byType(Skeleton), findsWidgets);
      c.complete(_order(5));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('order-header-5')), findsOneWidget);
    });

    testWidgets('shows status badge, items with thumbs, and sub-orders', (
      t,
    ) async {
      when(() => service.getOrder(5)).thenAnswer(
        (_) async => Order(
          id: 5,
          status: OrderStatus.SHIPPED,
          grandTotal: 20,
          createdAt: '2025-01-02',
          items: [_item(1), _item(2)],
          subOrders: [
            _order(6, items: [_item(3)]),
          ],
        ),
      );
      await pump(t, const OrderDetailScreen(orderId: 5));
      await t.pumpAndSettle();
      // header badge + sub-order badge
      expect(find.byType(StatusBadge), findsNWidgets(2));
      expect(find.byType(AppImage), findsNWidgets(3));
      expect(find.text('Item 1'), findsOneWidget);
      expect(find.text('Item 3'), findsOneWidget);
    });

    testWidgets('error shows ErrorRetryView and retry refetches', (t) async {
      when(() => service.getOrder(5)).thenThrow(Exception('SECRET'));
      await pump(t, const OrderDetailScreen(orderId: 5));
      await t.pumpAndSettle();
      expect(find.byType(ErrorRetryView), findsOneWidget);
      expect(find.textContaining('SECRET'), findsNothing);

      when(() => service.getOrder(5)).thenAnswer((_) async => _order(5));
      await t.tap(find.byType(FilledButton));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('order-header-5')), findsOneWidget);
    });
  });
}
