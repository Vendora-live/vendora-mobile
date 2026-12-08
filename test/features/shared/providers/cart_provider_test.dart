import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/auth/token_storage.dart';
import 'package:vendora_mobile/core/models/cart.dart';
import 'package:vendora_mobile/core/services/auth_service.dart';
import 'package:vendora_mobile/core/services/cart_service.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';
import 'package:vendora_mobile/features/shared/providers/cart_provider.dart';

import '../../../support/fake_token_storage.dart';

class MockCartService extends Mock implements CartService {}

class MockAuthService extends Mock implements AuthService {}

Cart _cart({int userId = 1, int qty = 1}) => Cart(
  cartId: 'c$userId',
  userId: userId,
  total: 10.0 * qty,
  items: [
    CartItem(
      itemId: 7,
      productId: 3,
      productName: 'Mug',
      unitPrice: 10,
      quantity: qty,
    ),
  ],
);

DioException _netError() => DioException(
  requestOptions: RequestOptions(path: '/cart'),
  type: DioExceptionType.connectionError,
);

void main() {
  late MockCartService cartService;
  late MockAuthService authService;
  late FakeTokenStorage tokens;

  ProviderContainer makeContainer() {
    final c = ProviderContainer(
      overrides: [
        cartServiceProvider.overrideWithValue(cartService),
        authServiceProvider.overrideWithValue(authService),
        tokenStorageProvider.overrideWithValue(tokens),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<ProviderContainer> loggedIn() async {
    final c = makeContainer();
    await c.read(authProvider.notifier).initFuture;
    return c;
  }

  setUp(() {
    cartService = MockCartService();
    authService = MockAuthService();
    tokens = FakeTokenStorage()
      ..meta = {'userId': 1, 'email': 'a@b.c', 'role': 'INDIVIDUAL'};
    when(() => authService.logout()).thenAnswer((_) async {});
  });

  test('load failure becomes AsyncError, not an empty cart', () async {
    when(() => cartService.getCart()).thenThrow(_netError());
    final c = await loggedIn();

    await expectLater(
      c.read(cartProvider.future),
      throwsA(isA<DioException>()),
    );

    final s = c.read(cartProvider);
    expect(s.hasError, isTrue);
    expect(s.valueOrNull, isNull);
  });

  test('loads the cart for the signed-in user', () async {
    when(() => cartService.getCart()).thenAnswer((_) async => _cart());
    final c = await loggedIn();

    final cart = await c.read(cartProvider.future);

    expect(cart?.itemCount, 1);
    expect(c.read(cartItemCountProvider), 1);
  });

  test('signed-out user gets no cart and no request', () async {
    tokens.meta = null;
    final c = await loggedIn();

    expect(await c.read(cartProvider.future), isNull);
    verifyNever(() => cartService.getCart());
  });

  test('mutation keeps previous data while in flight', () async {
    when(() => cartService.getCart()).thenAnswer((_) async => _cart());
    final gate = Completer<Cart>();
    when(() => cartService.updateItem(7, 2)).thenAnswer((_) => gate.future);
    final c = await loggedIn();
    await c.read(cartProvider.future);

    final pending = c.read(cartProvider.notifier).updateItem(7, 2);

    final mid = c.read(cartProvider);
    expect(mid.isLoading, isTrue);
    expect(mid.valueOrNull?.itemCount, 1, reason: 'previous cart still shown');

    gate.complete(_cart(qty: 2));
    await pending;
    expect(c.read(cartProvider).valueOrNull?.itemCount, 2);
  });

  test('failed mutation rethrows and keeps the previous cart', () async {
    when(() => cartService.getCart()).thenAnswer((_) async => _cart());
    when(() => cartService.removeItem(7)).thenThrow(_netError());
    final c = await loggedIn();
    await c.read(cartProvider.future);

    await expectLater(
      c.read(cartProvider.notifier).removeItem(7),
      throwsA(isA<DioException>()),
    );

    final s = c.read(cartProvider);
    expect(s.hasError, isFalse);
    expect(s.valueOrNull?.itemCount, 1);
  });

  test('addItem keeps its signature and stores the returned cart', () async {
    when(() => cartService.getCart()).thenAnswer((_) async => _cart());
    when(
      () => cartService.addToCart(3, 2),
    ).thenAnswer((_) async => _cart(qty: 3));
    final c = await loggedIn();
    await c.read(cartProvider.future);

    await c.read(cartProvider.notifier).addItem(3, 2);

    expect(c.read(cartItemCountProvider), 3);
  });

  test('clear empties the cart', () async {
    when(() => cartService.getCart()).thenAnswer((_) async => _cart());
    when(() => cartService.clearCart()).thenAnswer((_) async {});
    final c = await loggedIn();
    await c.read(cartProvider.future);

    await c.read(cartProvider.notifier).clear();

    expect(c.read(cartProvider).valueOrNull, isNull);
    expect(c.read(cartItemCountProvider), 0);
  });

  test('load() retries after an error', () async {
    var calls = 0;
    when(() => cartService.getCart()).thenAnswer((_) async {
      if (calls++ == 0) throw _netError();
      return _cart();
    });
    final c = await loggedIn();
    await expectLater(c.read(cartProvider.future), throwsA(anything));

    await c.read(cartProvider.notifier).load();

    expect(c.read(cartProvider).valueOrNull?.itemCount, 1);
  });

  test('after logout the provider no longer holds the previous cart', () async {
    when(() => cartService.getCart()).thenAnswer((_) async => _cart());
    final c = await loggedIn();
    await c.read(cartProvider.future);
    expect(c.read(cartItemCountProvider), 1);

    await c.read(authProvider.notifier).logout();

    expect(await c.read(cartProvider.future), isNull);
    expect(c.read(cartItemCountProvider), 0);
  });

  test('session expiry (clearSession) also drops the cart', () async {
    when(() => cartService.getCart()).thenAnswer((_) async => _cart());
    final c = await loggedIn();
    await c.read(cartProvider.future);

    c.read(authProvider.notifier).clearSession();

    expect(await c.read(cartProvider.future), isNull);
  });

  test('mutation finishing after logout does not write the old cart', () async {
    when(() => cartService.getCart()).thenAnswer((_) async => _cart());
    final gate = Completer<Cart>();
    when(() => cartService.addToCart(3, 1)).thenAnswer((_) => gate.future);
    final c = await loggedIn();
    await c.read(cartProvider.future);

    final pending = c.read(cartProvider.notifier).addItem(3, 1);
    c.read(authProvider.notifier).clearSession();
    await c.read(cartProvider.future);
    gate.complete(_cart(qty: 5));
    await pending;

    expect(c.read(cartProvider).valueOrNull, isNull);
    expect(c.read(cartItemCountProvider), 0);
  });

  test('mutation failing after logout does not restore the old cart', () async {
    when(() => cartService.getCart()).thenAnswer((_) async => _cart());
    final gate = Completer<Cart>();
    when(() => cartService.addToCart(3, 1)).thenAnswer((_) => gate.future);
    final c = await loggedIn();
    await c.read(cartProvider.future);

    final pending = c.read(cartProvider.notifier).addItem(3, 1);
    final expectation = expectLater(pending, throwsA(isA<DioException>()));
    c.read(authProvider.notifier).clearSession();
    await c.read(cartProvider.future);
    gate.completeError(_netError());
    await expectation;

    expect(c.read(cartProvider).valueOrNull, isNull);
  });

  test('load() with no signed-in user never calls the service', () async {
    tokens.meta = null;
    final c = await loggedIn();
    await c.read(cartProvider.future);

    await c.read(cartProvider.notifier).load();

    verifyNever(() => cartService.getCart());
    expect(c.read(cartProvider).hasError, isFalse);
    expect(c.read(cartProvider).valueOrNull, isNull);
  });

  group('coupon', () {
    Cart couponCart() => Cart(
      cartId: 'c1',
      userId: 1,
      total: 10,
      discountedTotal: 9,
      discountAmount: 1,
      appliedCouponCode: 'SAVE10',
    );

    test('applyCoupon stores the returned cart and passes the code', () async {
      when(() => cartService.getCart()).thenAnswer((_) async => _cart());
      when(
        () => cartService.applyCoupon('SAVE10'),
      ).thenAnswer((_) async => couponCart());
      final c = await loggedIn();
      await c.read(cartProvider.future);

      await c.read(cartProvider.notifier).applyCoupon('SAVE10');

      final cart = c.read(cartProvider).valueOrNull;
      expect(cart?.appliedCouponCode, 'SAVE10');
      expect(cart?.effectiveTotal, 9);
    });

    test('applyCoupon failure rethrows and keeps the previous cart', () async {
      when(() => cartService.getCart()).thenAnswer((_) async => _cart());
      when(() => cartService.applyCoupon('NOPE')).thenThrow(_netError());
      final c = await loggedIn();
      await c.read(cartProvider.future);

      await expectLater(
        c.read(cartProvider.notifier).applyCoupon('NOPE'),
        throwsA(isA<DioException>()),
      );

      final s = c.read(cartProvider);
      expect(s.hasError, isFalse);
      expect(s.valueOrNull?.appliedCouponCode, isNull);
      expect(s.valueOrNull?.itemCount, 1);
    });

    test('removeCoupon stores the returned cart without the coupon', () async {
      when(() => cartService.getCart()).thenAnswer((_) async => couponCart());
      when(() => cartService.removeCoupon()).thenAnswer((_) async => _cart());
      final c = await loggedIn();
      await c.read(cartProvider.future);

      await c.read(cartProvider.notifier).removeCoupon();

      expect(c.read(cartProvider).valueOrNull?.appliedCouponCode, isNull);
      verify(() => cartService.removeCoupon()).called(1);
    });
  });
}
