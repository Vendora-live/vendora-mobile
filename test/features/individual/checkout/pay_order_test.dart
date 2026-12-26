import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/api/app_exception.dart';
import 'package:vendora_mobile/core/models/order.dart';
import 'package:vendora_mobile/core/models/payment.dart';
import 'package:vendora_mobile/core/services/order_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/individual/checkout/pay_order.dart';
import 'package:vendora_mobile/features/individual/checkout/payment_page.dart';
import 'package:vendora_mobile/features/individual/checkout/stripe_payment.dart';

class MockOrderService extends Mock implements OrderService {}

class FakePaymentPage implements PaymentPage {
  final opened = <Uri>[];
  int closed = 0;

  @override
  Future<bool> open(Uri page) async {
    opened.add(page);
    return true;
  }

  @override
  Future<void> close() async => closed++;
}

void main() {
  late MockOrderService service;
  late FakePaymentPage page;
  late OrderStatus status;
  late List<Object> results;

  setUp(() {
    service = MockOrderService();
    page = FakePaymentPage();
    status = OrderStatus.PENDING;
    results = [];
    when(() => service.getOrder(5)).thenAnswer(
      (_) async =>
          Order(id: 5, status: status, grandTotal: 10, createdAt: '2025-01-02'),
    );
    when(
      () => service.createPayment(5, PaymentMethod.iyzico),
    ).thenAnswer((_) async => 'https://pay.example/1');
  });

  Future<void> pay(WidgetTester t, PaymentMethod method) async {
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          orderServiceProvider.overrideWithValue(service),
          paymentPageProvider.overrideWithValue(page),
          stripePaymentProvider.overrideWithValue((_) async {}),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Consumer(
            builder: (context, ref, _) => TextButton(
              onPressed: () async {
                try {
                  results.add(await payOrder(context, ref, 5, method));
                } catch (e) {
                  results.add(e);
                }
              },
              child: const Text('PAY'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('PAY'));
    await t.pumpAndSettle();
  }

  final sheet = find.byKey(const Key('sheet.paymentWait'));

  testWidgets('iyzico: opens the page and waits until the backend says paid', (
    t,
  ) async {
    await pay(t, PaymentMethod.iyzico);
    expect(page.opened, [Uri.parse('https://pay.example/1')]);
    expect(sheet, findsOneWidget);

    await t.pump(const Duration(seconds: 4));
    expect(results, isEmpty); // still pending

    status = OrderStatus.PAID;
    await t.pump(const Duration(seconds: 4));
    await t.pumpAndSettle();
    expect(results, [true]);
    expect(page.closed, 1);
    expect(sheet, findsNothing);
  });

  testWidgets('iyzico: a failed status check does not end the wait', (t) async {
    await pay(t, PaymentMethod.iyzico);
    when(() => service.getOrder(5)).thenThrow(const NetworkException());
    await t.pump(const Duration(seconds: 4));
    expect(sheet, findsOneWidget);
    expect(results, isEmpty);
    await t.tap(find.byKey(const Key('payment-wait-leave')));
    await t.pumpAndSettle();
  });

  testWidgets('iyzico: the page can be opened again', (t) async {
    await pay(t, PaymentMethod.iyzico);
    await t.tap(find.byKey(const Key('payment-wait-reopen')));
    await t.pumpAndSettle();
    expect(page.opened, hasLength(2));
    await t.tap(find.byKey(const Key('payment-wait-leave')));
    await t.pumpAndSettle();
  });

  testWidgets('iyzico: leaving without paying is not a success', (t) async {
    await pay(t, PaymentMethod.iyzico);
    await t.tap(find.byKey(const Key('payment-wait-leave')));
    await t.pumpAndSettle();
    expect(results, [false]);
    clearInteractions(service);
    await t.pump(const Duration(seconds: 10));
    verifyNever(() => service.getOrder(5)); // the check stopped
  });

  testWidgets('iyzico: a free order needs no page', (t) async {
    status = OrderStatus.PAID;
    when(
      () => service.createPayment(5, PaymentMethod.iyzico),
    ).thenAnswer((_) async => null);
    await pay(t, PaymentMethod.iyzico);
    expect(page.opened, isEmpty);
    expect(results, [true]);
  });

  const alreadyPaid = ValidationException('x', 'PAYMENT_ALREADY_COMPLETED');

  testWidgets('stripe: a free order is already paid, not an error', (t) async {
    status = OrderStatus.PAID;
    when(() => service.createPaymentIntent(5)).thenThrow(alreadyPaid);
    await pay(t, PaymentMethod.stripe);
    expect(results, [true]);
  });

  testWidgets('stripe: "already completed" on an unpaid order stays an error', (
    t,
  ) async {
    when(() => service.createPaymentIntent(5)).thenThrow(alreadyPaid);
    await pay(t, PaymentMethod.stripe);
    expect(results, [alreadyPaid]);
  });
}
