import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_stripe/flutter_stripe.dart'
    show FailureCode, LocalizedErrorMessage, StripeException;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/address.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/cart.dart';
import 'package:vendora_mobile/core/models/order.dart';
import 'package:vendora_mobile/core/models/payment.dart';
import 'package:vendora_mobile/core/services/address_service.dart';
import 'package:vendora_mobile/core/services/cart_service.dart';
import 'package:vendora_mobile/core/services/order_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/individual/checkout/checkout_screen.dart';
import 'package:vendora_mobile/features/shared/widgets/app_button.dart';
import 'package:vendora_mobile/features/shared/widgets/bottom_action_bar.dart';
import 'package:vendora_mobile/features/shared/widgets/skeleton.dart';
import 'package:vendora_mobile/features/individual/checkout/stripe_payment.dart';
import 'package:vendora_mobile/features/individual/orders/orders_controller.dart';

import '../../../support/signed_in.dart';
import 'package:vendora_mobile/features/shared/widgets/pressable.dart';
import 'package:vendora_mobile/features/shared/widgets/price_text.dart';

class MockAddressService extends Mock implements AddressService {}

class MockCartService extends Mock implements CartService {}

class MockOrderService extends Mock implements OrderService {}

const _a1 = Address(
  id: 11,
  city: 'Istanbul',
  district: 'Kadikoy',
  fullAddress: 'First St 1',
  phoneNumber: '1',
);
const _a2 = Address(
  id: 22,
  city: 'Ankara',
  district: 'Cankaya',
  fullAddress: 'Second St 2',
  phoneNumber: '2',
);

void main() {
  late MockAddressService addresses;
  late MockCartService cart;
  late MockOrderService orders;
  late List<String> paid;
  Object? payError;

  setUpAll(() => registerFallbackValue(CreateOrderRequest(addressId: 0)));
  setUp(() {
    addresses = MockAddressService();
    cart = MockCartService();
    orders = MockOrderService();
    paid = [];
    payError = null;
    when(() => cart.getCart()).thenAnswer(
      (_) async => Cart(cartId: 'c', userId: 1, total: 10, items: []),
    );
    when(() => orders.createOrder(any())).thenAnswer(
      (_) async => Order(
        id: 77,
        status: OrderStatus.PENDING,
        grandTotal: 10,
        createdAt: '2025-01-01',
      ),
    );
    when(
      () => orders.createPaymentIntent(77),
    ).thenAnswer((_) async => 'secret_77');
  });

  Future<void> pump(WidgetTester t, List<Address> list) {
    when(() => addresses.getMyAddresses()).thenAnswer((_) async => list);
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const CheckoutScreen()),
        GoRoute(
          path: '/individual/orders',
          builder: (_, _) => const Text('ORDERS-LIST'),
        ),
        GoRoute(
          path: '/individual/orders/:id',
          builder: (_, s) => Text('ORDER-DETAIL-${s.pathParameters['id']}'),
        ),
      ],
    );
    return t.pumpWidget(
      ProviderScope(
        overrides: [
          ...signedInOverrides(),
          addressServiceProvider.overrideWithValue(addresses),
          cartServiceProvider.overrideWithValue(cart),
          orderServiceProvider.overrideWithValue(orders),
          stripePaymentProvider.overrideWithValue((secret) async {
            paid.add(secret);
            if (payError != null) throw payError!;
          }),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
  }

  // The pay CTA is the AppButton inside the BottomActionBar keyed checkout-pay.
  Finder payCta() => find.descendant(
    of: find.byKey(const Key('checkout-pay')),
    matching: find.byType(AppButton),
  );
  AppButton payButton(WidgetTester t) => t.widget<AppButton>(payCta());

  testWidgets('discounted cart: discount line and struck-through old total', (
    t,
  ) async {
    when(() => cart.getCart()).thenAnswer(
      (_) async => Cart(
        cartId: 'c',
        userId: 1,
        total: 100,
        discountedTotal: 90,
        discountAmount: 10,
        appliedCouponCode: 'SAVE10',
        items: [
          CartItem(
            itemId: 1,
            productId: 1,
            productName: 'Mug',
            unitPrice: 100,
            quantity: 1,
          ),
        ],
      ),
    );
    await pump(t, [_a1]);
    await t.pumpAndSettle();

    expect(find.byKey(const Key('checkout.discount')), findsOneWidget);
    expect(find.byKey(const Key('cart.total.old')), findsOneWidget);
    expect(find.text('-₺10.00'), findsOneWidget);
    expect(find.text('₺90.00'), findsWidgets);
  });

  testWidgets('no discount: no discount line, no old total', (t) async {
    await pump(t, [_a1]);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('checkout.discount')), findsNothing);
    expect(find.byKey(const Key('cart.total.old')), findsNothing);
  });

  testWidgets('no addresses: add-address action shown and Pay disabled', (
    t,
  ) async {
    await pump(t, []);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('checkout-add-address')), findsOneWidget);
    expect(payButton(t).onPressed, isNull);
    expect(find.byKey(const Key('checkout-note')), findsNothing);
  });

  testWidgets('first address auto-selected and its id is sent', (t) async {
    await pump(t, [_a1, _a2]);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('address-selected-11')), findsOneWidget);
    expect(find.byKey(const Key('address-selected-22')), findsNothing);
    expect(payButton(t).onPressed, isNotNull);

    payError = const StripeException(
      error: LocalizedErrorMessage(code: FailureCode.Canceled),
    );
    await t.tap(payCta());
    await t.pumpAndSettle();

    final req =
        verify(() => orders.createOrder(captureAny())).captured.single
            as CreateOrderRequest;
    expect(req.addressId, 11);
  });

  testWidgets('tapping another address selects it', (t) async {
    await pump(t, [_a1, _a2]);
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const Key('address-option-22')));
    await t.tap(find.byKey(const Key('address-option-22')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('address-selected-22')), findsOneWidget);
    payError = const StripeException(
      error: LocalizedErrorMessage(code: FailureCode.Canceled),
    );
    await t.tap(payCta());
    await t.pumpAndSettle();
    final req =
        verify(() => orders.createOrder(captureAny())).captured.single
            as CreateOrderRequest;
    expect(req.addressId, 22);
  });

  testWidgets('success: reloads cart (not clear) and goes to orders', (
    t,
  ) async {
    await pump(t, [_a1]);
    await t.pumpAndSettle();
    await t.tap(payCta());
    await t.pumpAndSettle();

    expect(paid, ['secret_77']);
    expect(find.text('ORDERS-LIST'), findsOneWidget);
    verify(() => cart.getCart()).called(2); // initial load + reload after order
    verifyNever(() => cart.clearCart());
  });

  testWidgets('a created order refreshes the cached orders list', (t) async {
    when(() => orders.getOrders(page: any(named: 'page'))).thenAnswer(
      (_) async => PageableResponse<Order>(
        content: const [],
        totalPages: 0,
        totalElements: 0,
        pageNumber: 0,
      ),
    );
    await pump(t, [_a1]);
    await t.pumpAndSettle();
    final container = ProviderScope.containerOf(
      t.element(find.byType(CheckoutScreen)),
    );
    container.listen(ordersProvider, (_, _) {});
    await container.read(ordersProvider.future);

    await t.tap(payCta());
    await t.pumpAndSettle();

    // initial load + reload because the new order must show up
    verify(() => orders.getOrders(page: any(named: 'page'))).called(2);
  });

  testWidgets('one payment method: no choice is shown', (t) async {
    await pump(t, [_a1]);
    await t.pumpAndSettle();
    expect(find.text('payment.title'), findsNothing);
  });

  testWidgets('pays with the chosen method; the free order succeeds', (
    t,
  ) async {
    when(
      () => orders.getPaymentMethods(),
    ).thenAnswer((_) async => [PaymentMethod.stripe, PaymentMethod.iyzico]);
    when(
      () => orders.createPayment(77, PaymentMethod.iyzico),
    ).thenAnswer((_) async => null);
    when(() => orders.getOrder(77)).thenAnswer(
      (_) async => Order(
        id: 77,
        status: OrderStatus.PAID,
        grandTotal: 0,
        createdAt: '2025-01-01',
      ),
    );
    await pump(t, [_a1]);
    await t.pumpAndSettle();
    final option = find.byKey(const Key('payment-method-iyzico'));
    await t.ensureVisible(option);
    await t.tap(option);
    await t.pumpAndSettle();
    await t.tap(payCta());
    await t.pumpAndSettle();

    expect(paid, isEmpty);
    expect(find.text('ORDERS-LIST'), findsOneWidget);
  });

  testWidgets('cancelled payment goes to the order detail', (t) async {
    payError = const StripeException(
      error: LocalizedErrorMessage(code: FailureCode.Canceled),
    );
    await pump(t, [_a1]);
    await t.pumpAndSettle();
    await t.tap(payCta());
    await t.pumpAndSettle();

    expect(find.text('ORDER-DETAIL-77'), findsOneWidget);
    verify(() => cart.getCart()).called(2);
  });

  testWidgets('payment-intent failure after order goes to order detail', (
    t,
  ) async {
    when(() => orders.createPaymentIntent(77)).thenThrow(Exception('SECRET'));
    await pump(t, [_a1]);
    await t.pumpAndSettle();
    await t.tap(payCta());
    await t.pumpAndSettle();

    expect(find.text('ORDER-DETAIL-77'), findsOneWidget);
    expect(find.textContaining('SECRET'), findsNothing);
  });

  testWidgets('createOrder failure stays on checkout with a mapped message', (
    t,
  ) async {
    when(() => orders.createOrder(any())).thenThrow(Exception('SECRET'));
    await pump(t, [_a1]);
    await t.pumpAndSettle();
    await t.tap(payCta());
    await t.pumpAndSettle();

    expect(find.byType(BottomActionBar), findsOneWidget);
    expect(find.text('errors.unknown'), findsOneWidget);
    expect(find.textContaining('SECRET'), findsNothing);
    expect(paid, isEmpty);
  });

  testWidgets('pay CTA shows loading while the order is processed', (t) async {
    final gate = Completer<Order>();
    when(() => orders.createOrder(any())).thenAnswer((_) => gate.future);
    await pump(t, [_a1]);
    await t.pumpAndSettle();
    await t.tap(payCta());
    await t.pump();
    expect(payButton(t).loading, isTrue);
    gate.completeError(Exception('x'));
    await t.pumpAndSettle();
    expect(payButton(t).loading, isFalse);
  });

  testWidgets('address loading shows skeletons, not a spinner', (t) async {
    final gate = Completer<List<Address>>();
    when(() => addresses.getMyAddresses()).thenAnswer((_) => gate.future);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          ...signedInOverrides(),
          addressServiceProvider.overrideWithValue(addresses),
          cartServiceProvider.overrideWithValue(cart),
          orderServiceProvider.overrideWithValue(orders),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const CheckoutScreen()),
      ),
    );
    await t.pump();
    expect(find.byType(Skeleton), findsWidgets);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    gate.complete([]);
    await t.pumpAndSettle();
  });

  testWidgets('tappable address options have press feedback', (t) async {
    await pump(t, [_a1, _a2]);
    await t.pumpAndSettle();
    expect(
      find.ancestor(
        of: find.byKey(const Key('address-option-11')),
        matching: find.byType(Pressable),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the total in the pay bar animates on change', (t) async {
    await pump(t, [_a1]);
    await t.pumpAndSettle();
    final price = find.descendant(
      of: find.byKey(const Key('checkout-pay')),
      matching: find.byType(PriceText),
    );
    expect(t.widget<PriceText>(price).animate, isTrue);
  });

  testWidgets('success shows the payment-success state, then navigates', (
    t,
  ) async {
    await pump(t, [_a1]);
    await t.pumpAndSettle();
    await t.tap(payCta());
    await t.pump(); // order created, intent, sheet (all instant fakes)
    await t.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('paymentSuccess')), findsOneWidget);
    expect(find.text('checkout.successTitle'), findsOneWidget);
    expect(find.text('ORDERS-LIST'), findsNothing);

    await t.pump(const Duration(milliseconds: 1000));
    expect(find.text('ORDERS-LIST'), findsNothing); // still ~1.2 s window
    await t.pump(const Duration(milliseconds: 400));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('paymentSuccess')), findsNothing);
    expect(find.text('ORDERS-LIST'), findsOneWidget);
  });

  testWidgets('failed or cancelled payment never shows the success state', (
    t,
  ) async {
    payError = const StripeException(
      error: LocalizedErrorMessage(code: FailureCode.Canceled),
    );
    await pump(t, [_a1]);
    await t.pumpAndSettle();
    await t.tap(payCta());
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('paymentSuccess')), findsNothing);
    await t.pumpAndSettle();
    expect(find.text('ORDER-DETAIL-77'), findsOneWidget);
  });
}
