import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/order.dart';
import 'package:vendora_mobile/core/services/order_service.dart';
import 'package:vendora_mobile/features/individual/orders/order_detail_screen.dart';
import 'package:vendora_mobile/features/individual/orders/orders_screen.dart';
import 'package:vendora_mobile/features/shared/widgets/error_retry_view.dart';

class MockOrderService extends Mock implements OrderService {}

Order _order(int id) => Order(
  id: id,
  status: OrderStatus.PAID,
  grandTotal: 10,
  createdAt: '2025-01-02',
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

  Future<void> pump(WidgetTester t, Widget screen) => t.pumpWidget(
    ProviderScope(
      overrides: [orderServiceProvider.overrideWithValue(service)],
      child: MaterialApp(home: screen),
    ),
  );

  setUp(() => service = MockOrderService());

  group('OrdersScreen', () {
    testWidgets('shows loader, then order cards', (t) async {
      final c = Completer<PageableResponse<Order>>();
      when(() => service.getOrders(page: 0)).thenAnswer((_) => c.future);
      await pump(t, const OrdersScreen());
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      c.complete(_page([1, 2]));
      await t.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.textContaining('#1'), findsOneWidget);
      expect(find.textContaining('#2'), findsOneWidget);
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
      expect(find.textContaining('#3'), findsOneWidget);
    });

    testWidgets('empty list shows empty state', (t) async {
      when(() => service.getOrders(page: 0)).thenAnswer((_) async => _page([]));
      await pump(t, const OrdersScreen());
      await t.pumpAndSettle();
      expect(find.text('orders.noOrders'), findsOneWidget);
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
      expect(find.textContaining('#1'), findsOneWidget);
      expect(find.byKey(const Key('orders-load-more-retry')), findsOneWidget);

      when(
        () => service.getOrders(page: 1),
      ).thenAnswer((_) async => _page([2], totalPages: 2));
      await t.tap(find.byKey(const Key('orders-load-more-retry')));
      await t.pumpAndSettle();
      expect(find.textContaining('#2'), findsOneWidget);
    });
  });

  group('OrderDetailScreen', () {
    testWidgets('shows loader then order', (t) async {
      final c = Completer<Order>();
      when(() => service.getOrder(5)).thenAnswer((_) => c.future);
      await pump(t, const OrderDetailScreen(orderId: 5));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      c.complete(_order(5));
      await t.pumpAndSettle();
      expect(find.text('#5'), findsOneWidget);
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
      expect(find.text('#5'), findsOneWidget);
    });
  });
}
