import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/order.dart';
import 'package:vendora_mobile/core/services/order_service.dart';
import 'package:vendora_mobile/features/individual/checkout/stripe_payment.dart';
import 'package:vendora_mobile/features/individual/orders/order_detail_screen.dart';

import '../../../support/signed_in.dart';

class MockOrderService extends Mock implements OrderService {}

Order _order(OrderStatus s) =>
    Order(id: 5, status: s, grandTotal: 10, createdAt: '2025-01-02');

void main() {
  late MockOrderService service;
  late List<String> paid;
  setUp(() {
    service = MockOrderService();
    paid = [];
  });

  Future<void> pump(WidgetTester t) => t.pumpWidget(
    ProviderScope(
      overrides: [
        ...signedInOverrides(),
        orderServiceProvider.overrideWithValue(service),
        stripePaymentProvider.overrideWithValue((s) async => paid.add(s)),
      ],
      child: const MaterialApp(home: OrderDetailScreen(orderId: 5)),
    ),
  );

  testWidgets('PENDING order shows Pay now', (t) async {
    when(
      () => service.getOrder(5),
    ).thenAnswer((_) async => _order(OrderStatus.PENDING));
    await pump(t);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('order-pay-now')), findsOneWidget);
  });

  testWidgets('PAID order has no Pay now', (t) async {
    when(
      () => service.getOrder(5),
    ).thenAnswer((_) async => _order(OrderStatus.PAID));
    await pump(t);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('order-pay-now')), findsNothing);
  });

  testWidgets('Pay now creates intent, pays, then refreshes the order', (
    t,
  ) async {
    var status = OrderStatus.PENDING;
    when(() => service.getOrder(5)).thenAnswer((_) async => _order(status));
    when(() => service.createPaymentIntent(5)).thenAnswer((_) async => 'sec');
    await pump(t);
    await t.pumpAndSettle();

    clearInteractions(service);
    status = OrderStatus.PAID;
    await t.tap(find.byKey(const Key('order-pay-now')));
    await t.pumpAndSettle();

    expect(paid, ['sec']);
    verify(() => service.getOrder(5)).called(1);
    expect(find.byKey(const Key('order-pay-now')), findsNothing);
  });
}
