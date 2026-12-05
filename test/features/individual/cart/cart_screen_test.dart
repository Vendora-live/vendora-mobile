import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/auth/token_storage.dart';
import 'package:vendora_mobile/core/models/cart.dart';
import 'package:vendora_mobile/core/services/auth_service.dart';
import 'package:vendora_mobile/core/services/cart_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/individual/cart/cart_screen.dart';
import 'package:vendora_mobile/features/shared/widgets/error_retry_view.dart';
import 'package:vendora_mobile/features/shared/widgets/app_button.dart';
import 'package:vendora_mobile/features/shared/widgets/bottom_action_bar.dart';
import 'package:vendora_mobile/features/shared/widgets/empty_state.dart';
import 'package:vendora_mobile/features/shared/widgets/quantity_stepper.dart';
import 'package:vendora_mobile/features/shared/widgets/skeleton.dart';
import 'package:go_router/go_router.dart';

import '../../../support/fake_token_storage.dart';

class MockCartService extends Mock implements CartService {}

class MockAuthService extends Mock implements AuthService {}

Widget _app(MockCartService cart) {
  final tokens = FakeTokenStorage()
    ..meta = {'userId': 1, 'email': 'a@b.c', 'role': 'INDIVIDUAL'};
  return ProviderScope(
    overrides: [
      cartServiceProvider.overrideWithValue(cart),
      authServiceProvider.overrideWithValue(MockAuthService()),
      tokenStorageProvider.overrideWithValue(tokens),
    ],
    child: MaterialApp.router(
      theme: AppTheme.light,
      routerConfig: GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const CartScreen()),
          GoRoute(
            path: '/individual/home',
            builder: (_, _) => const Text('HOME-SCREEN'),
          ),
          GoRoute(
            path: '/individual/checkout',
            builder: (_, _) => const Text('CHECKOUT-SCREEN'),
          ),
        ],
      ),
    ),
  );
}

void main() {
  late MockCartService service;
  setUp(() => service = MockCartService());

  testWidgets('shows skeleton rows while loading', (tester) async {
    final gate = Completer<Cart>();
    when(() => service.getCart()).thenAnswer((_) => gate.future);

    await tester.pumpWidget(_app(service));
    await tester.pump();

    expect(find.byType(Skeleton), findsWidgets);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(ErrorRetryView), findsNothing);
  });

  testWidgets('error shows ErrorRetryView and Retry reloads', (tester) async {
    var calls = 0;
    when(() => service.getCart()).thenAnswer((_) async {
      if (calls++ == 0) {
        throw DioException(
          requestOptions: RequestOptions(path: '/cart'),
          type: DioExceptionType.connectionError,
        );
      }
      return Cart(cartId: 'c', userId: 1, total: 0);
    });

    await tester.pumpWidget(_app(service));
    await tester.pumpAndSettle();
    expect(find.byType(ErrorRetryView), findsOneWidget);
    expect(
      find.text('cart.empty'),
      findsNothing,
      reason: 'a failed load is not an empty cart',
    );

    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(find.byType(ErrorRetryView), findsNothing);
    expect(find.text('cart.empty'), findsOneWidget);
  });

  testWidgets('data renders the cart items', (tester) async {
    when(() => service.getCart()).thenAnswer(
      (_) async => Cart(
        cartId: 'c',
        userId: 1,
        total: 10,
        items: [
          CartItem(
            itemId: 1,
            productId: 2,
            productName: 'Mug',
            unitPrice: 10,
            quantity: 1,
          ),
        ],
      ),
    );

    await tester.pumpWidget(_app(service));
    await tester.pumpAndSettle();

    expect(find.text('Mug'), findsOneWidget);
  });

  Cart filled({double? discounted}) => Cart(
    cartId: 'c',
    userId: 1,
    total: 30,
    discountedTotal: discounted,
    discountAmount: discounted == null ? null : 30 - discounted,
    items: [
      CartItem(
        itemId: 1,
        productId: 2,
        productName: 'Mug',
        unitPrice: 10,
        quantity: 2,
      ),
      CartItem(
        itemId: 3,
        productId: 4,
        productName: 'Pen',
        unitPrice: 5,
        quantity: 2,
      ),
    ],
  );

  testWidgets('item count shown and stepper updates quantity', (tester) async {
    when(() => service.getCart()).thenAnswer((_) async => filled());
    when(() => service.updateItem(1, 3)).thenAnswer((_) async => filled());
    await tester.pumpWidget(_app(service));
    await tester.pumpAndSettle();

    expect(find.byType(QuantityStepper), findsNWidgets(2));
    expect(find.byKey(const Key('cart.count')), findsOneWidget);

    await tester.tap(find.byKey(const Key('quantity.plus')).first);
    await tester.pumpAndSettle();
    verify(() => service.updateItem(1, 3)).called(1);
  });

  testWidgets('clear asks for confirmation then clears', (tester) async {
    when(() => service.getCart()).thenAnswer((_) async => filled());
    when(() => service.clearCart()).thenAnswer((_) async {});
    await tester.pumpWidget(_app(service));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('cart.clear')));
    await tester.pumpAndSettle();
    verifyNever(() => service.clearCart());
    await tester.tap(find.byKey(const Key('cart.clear.confirm')));
    await tester.pumpAndSettle();
    verify(() => service.clearCart()).called(1);
  });

  testWidgets('discount line only when the cart has a discount', (t) async {
    when(() => service.getCart()).thenAnswer((_) async => filled());
    await t.pumpWidget(_app(service));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('cart.discount')), findsNothing);

    when(
      () => service.getCart(),
    ).thenAnswer((_) async => filled(discounted: 25));
    await t.pumpWidget(_app(service));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('cart.discount')), findsOneWidget);
  });

  testWidgets('floating CTA goes to checkout', (tester) async {
    when(() => service.getCart()).thenAnswer((_) async => filled());
    await tester.pumpWidget(_app(service));
    await tester.pumpAndSettle();

    expect(find.byType(BottomActionBar), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('cart.checkout')),
        matching: find.byType(AppButton),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('CHECKOUT-SCREEN'), findsOneWidget);
  });

  testWidgets('empty cart shows EmptyState whose action goes home', (
    tester,
  ) async {
    when(
      () => service.getCart(),
    ).thenAnswer((_) async => Cart(cartId: 'c', userId: 1, total: 0));
    await tester.pumpWidget(_app(service));
    await tester.pumpAndSettle();

    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.byType(BottomActionBar), findsNothing);
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.text('HOME-SCREEN'), findsOneWidget);
  });

  group('coupon', () {
    Cart withCoupon() => Cart(
      cartId: 'c',
      userId: 1,
      total: 30,
      discountedTotal: 25,
      discountAmount: 5,
      appliedCouponCode: 'SAVE10',
      items: filled().items,
    );

    DioException badCoupon(String message, [String? key]) {
      final req = RequestOptions(path: '/api/coupons/apply');
      return DioException(
        requestOptions: req,
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: req,
          statusCode: 400,
          data: {
            'status': 400,
            'exception': {'message': message, 'errorKey': ?key},
          },
        ),
      );
    }

    Future<void> pumpCart(WidgetTester tester, Cart cart) async {
      when(() => service.getCart()).thenAnswer((_) async => cart);
      await tester.pumpWidget(_app(service));
      await tester.pumpAndSettle();
    }

    testWidgets('empty: field + disabled Apply, no applied card', (t) async {
      await pumpCart(t, filled());

      expect(find.byKey(const Key('coupon.field')), findsOneWidget);
      expect(find.byKey(const Key('coupon.applied')), findsNothing);
      final apply = t.widget<FilledButton>(
        find.descendant(
          of: find.byKey(const Key('coupon.apply')),
          matching: find.byType(FilledButton),
        ),
      );
      expect(apply.onPressed, isNull, reason: 'nothing typed yet');
    });

    testWidgets('apply sends the upper-cased code and shows the applied card', (
      t,
    ) async {
      await pumpCart(t, filled());
      when(
        () => service.applyCoupon('SAVE10'),
      ).thenAnswer((_) async => withCoupon());

      await t.enterText(find.byKey(const Key('coupon.field')), 'save10');
      await t.pump();
      await t.tap(find.byKey(const Key('coupon.apply')));
      await t.pumpAndSettle();

      verify(() => service.applyCoupon('SAVE10')).called(1);
      expect(find.byKey(const Key('coupon.field')), findsNothing);
      final card = find.byKey(const Key('coupon.applied'));
      expect(card, findsOneWidget);
      expect(
        find.descendant(of: card, matching: find.text('SAVE10')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('cart.discount')), findsOneWidget);
      expect(
        find.byKey(const Key('cart.total.old')),
        findsOneWidget,
        reason: 'old total struck through in the bottom bar',
      );
    });

    testWidgets('no old total in the bar without a discount', (t) async {
      await pumpCart(t, filled());
      expect(find.byKey(const Key('cart.total.old')), findsNothing);
    });

    testWidgets('error shows the backend message under the field', (t) async {
      await pumpCart(t, filled());
      when(
        () => service.applyCoupon('OLD'),
      ).thenThrow(badCoupon('This coupon has expired.', 'COUPON_EXPIRED'));

      await t.enterText(find.byKey(const Key('coupon.field')), 'old');
      await t.pump();
      await t.tap(find.byKey(const Key('coupon.apply')));
      await t.pumpAndSettle();

      expect(find.text('This coupon has expired.'), findsOneWidget);
      expect(find.byKey(const Key('coupon.field')), findsOneWidget);
      expect(find.byKey(const Key('coupon.applied')), findsNothing);

      await t.enterText(find.byKey(const Key('coupon.field')), 'olde');
      await t.pump();
      expect(find.text('This coupon has expired.'), findsNothing);
    });

    testWidgets('remove button: 48dp, tooltip, shows removing, then field', (
      t,
    ) async {
      await pumpCart(t, withCoupon());
      final gate = Completer<Cart>();
      when(() => service.removeCoupon()).thenAnswer((_) => gate.future);

      final remove = find.byKey(const Key('coupon.remove'));
      expect(t.getSize(remove).shortestSide, greaterThanOrEqualTo(48));
      expect(find.byTooltip('coupon.remove'), findsOneWidget);

      await t.tap(remove);
      await t.pump();
      expect(find.byKey(const Key('coupon.removing')), findsOneWidget);

      gate.complete(filled());
      await t.pumpAndSettle();
      verify(() => service.removeCoupon()).called(1);
      expect(find.byKey(const Key('coupon.applied')), findsNothing);
      expect(find.byKey(const Key('coupon.field')), findsOneWidget);
    });
  });
}
