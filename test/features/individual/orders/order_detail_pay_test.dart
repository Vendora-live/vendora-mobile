import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/api/app_exception.dart';
import 'package:vendora_mobile/core/models/order.dart';
import 'package:vendora_mobile/core/models/payment.dart';
import 'package:vendora_mobile/core/services/order_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/individual/checkout/stripe_payment.dart';
import 'package:vendora_mobile/features/individual/orders/order_detail_screen.dart';
import 'package:vendora_mobile/features/shared/widgets/app_button.dart';
import 'package:vendora_mobile/features/shared/widgets/bottom_action_bar.dart';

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
      child: MaterialApp(
        theme: AppTheme.light,
        home: const OrderDetailScreen(orderId: 5),
      ),
    ),
  );

  // After a cancelled payment checkout opens the detail with `go`, so there
  // may be nothing to pop: back must still lead to the orders list.
  testWidgets('back with nothing to pop goes to the orders list', (t) async {
    when(
      () => service.getOrder(5),
    ).thenAnswer((_) async => _order(OrderStatus.PENDING));
    final router = GoRouter(
      initialLocation: '/individual/orders/5',
      routes: [
        GoRoute(
          path: '/individual/orders',
          builder: (_, _) => const Text('ORDERS'),
        ),
        GoRoute(
          path: '/individual/orders/5',
          builder: (_, _) => const OrderDetailScreen(orderId: 5),
        ),
      ],
    );
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          ...signedInOverrides(),
          orderServiceProvider.overrideWithValue(service),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await t.pumpAndSettle();
    expect(find.text('ORDERS'), findsOneWidget);
  });

  testWidgets('PENDING order shows Pay now', (t) async {
    when(
      () => service.getOrder(5),
    ).thenAnswer((_) async => _order(OrderStatus.PENDING));
    await pump(t);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('order-pay-now')), findsOneWidget);
    expect(find.byType(BottomActionBar), findsOneWidget);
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
    await t.tap(
      find.descendant(
        of: find.byKey(const Key('order-pay-now')),
        matching: find.byType(AppButton),
      ),
    );
    await t.pumpAndSettle();

    expect(paid, ['sec']);
    verify(() => service.getOrder(5)).called(1);
    expect(find.byKey(const Key('order-pay-now')), findsNothing);
  });

  testWidgets('Pay now shows the success state before the refresh', (t) async {
    var status = OrderStatus.PENDING;
    when(() => service.getOrder(5)).thenAnswer((_) async => _order(status));
    when(() => service.createPaymentIntent(5)).thenAnswer((_) async => 'sec');
    await pump(t);
    await t.pumpAndSettle();
    clearInteractions(service);
    status = OrderStatus.PAID;
    await t.tap(
      find.descendant(
        of: find.byKey(const Key('order-pay-now')),
        matching: find.byType(AppButton),
      ),
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('paymentSuccess')), findsOneWidget);
    expect(find.text('checkout.successTitle'), findsOneWidget);
    verifyNever(() => service.getOrder(5)); // not refreshed yet

    await t.pump(const Duration(milliseconds: 1400));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('paymentSuccess')), findsNothing);
    verify(() => service.getOrder(5)).called(1);
    expect(find.byKey(const Key('order-pay-now')), findsNothing);
  });

  testWidgets('Pay now asks for the method when there is a choice', (t) async {
    var status = OrderStatus.PENDING;
    when(() => service.getOrder(5)).thenAnswer((_) async => _order(status));
    when(
      () => service.getPaymentMethods(),
    ).thenAnswer((_) async => [PaymentMethod.stripe, PaymentMethod.iyzico]);
    when(() => service.createPayment(5, PaymentMethod.iyzico)).thenAnswer((
      _,
    ) async {
      status = OrderStatus.PAID;
      return null;
    });
    await pump(t);
    await t.pumpAndSettle();
    await t.tap(
      find.descendant(
        of: find.byKey(const Key('order-pay-now')),
        matching: find.byType(AppButton),
      ),
    );
    // Not pumpAndSettle: the pay button keeps spinning behind the sheet.
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.byKey(const Key('payment-method-iyzico')));
    await t.pumpAndSettle();

    verify(() => service.createPayment(5, PaymentMethod.iyzico)).called(1);
    expect(find.byKey(const Key('order-pay-now')), findsNothing);
  });

  // Lost webhook: Stripe charged the card, the backend marks the order paid
  // while answering PAYMENT_ALREADY_COMPLETED. The screen must show it paid.
  testWidgets('already paid answer refreshes the order', (t) async {
    var status = OrderStatus.PENDING;
    when(() => service.getOrder(5)).thenAnswer((_) async => _order(status));
    when(() => service.createPaymentIntent(5)).thenAnswer((_) async {
      status = OrderStatus.PAID;
      throw const ValidationException(
        'Payment is already completed : 5',
        'PAYMENT_ALREADY_COMPLETED',
      );
    });
    await pump(t);
    await t.pumpAndSettle();

    await t.tap(
      find.descendant(
        of: find.byKey(const Key('order-pay-now')),
        matching: find.byType(AppButton),
      ),
    );
    await t.pumpAndSettle();

    expect(paid, isEmpty);
    expect(find.byKey(const Key('order-pay-now')), findsNothing);
  });
}
