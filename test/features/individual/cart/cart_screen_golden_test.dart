import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/cart.dart';
import 'package:vendora_mobile/core/services/cart_service.dart';
import 'package:vendora_mobile/features/individual/cart/cart_screen.dart';

import '../../../support/screen_golden.dart';
import '../../../support/signed_in.dart';

class _MockCartService extends Mock implements CartService {}

_MockCartService _service(Cart cart) {
  final s = _MockCartService();
  when(() => s.getCart()).thenAnswer((_) async => cart);
  return s;
}

void main() {
  screenGolden(
    'cart_filled',
    overrides: [
      ...signedInOverrides(),
      cartServiceProvider.overrideWithValue(
        _service(
          Cart(
            cartId: 'c',
            userId: 1,
            total: 1299.5,
            discountedTotal: 1169.55,
            discountAmount: 129.95,
            appliedCouponCode: 'SAVE10',
            items: [
              CartItem(
                itemId: 1,
                productId: 1,
                productName: 'Ceramic coffee mug with a long descriptive name',
                unitPrice: 249.9,
                quantity: 2,
              ),
              CartItem(
                itemId: 2,
                productId: 2,
                productName: 'Notebook A5',
                unitPrice: 79.9,
                quantity: 1,
              ),
              CartItem(
                itemId: 3,
                productId: 3,
                productName: 'Desk lamp',
                unitPrice: 720,
                quantity: 1,
              ),
            ],
          ),
        ),
      ),
    ],
    home: () => const CartScreen(),
  );

  screenGolden(
    'cart_empty',
    overrides: [
      ...signedInOverrides(),
      cartServiceProvider.overrideWithValue(
        _service(Cart(cartId: 'c', userId: 1, total: 0)),
      ),
    ],
    home: () => const CartScreen(),
  );

  // Coupon entry with a rejected code (the backend message shows under the
  // field). The same screen is pumped once per theme, so drive each copy.
  final rejecting = _service(
    Cart(
      cartId: 'c',
      userId: 1,
      total: 519.7,
      items: [
        CartItem(
          itemId: 1,
          productId: 1,
          productName: 'Ceramic coffee mug',
          unitPrice: 249.9,
          quantity: 2,
        ),
        CartItem(
          itemId: 2,
          productId: 2,
          productName: 'Notebook A5',
          unitPrice: 19.9,
          quantity: 1,
        ),
      ],
    ),
  );
  final req = RequestOptions(path: '/api/coupons/apply');
  when(() => rejecting.applyCoupon(any())).thenThrow(
    DioException(
      requestOptions: req,
      type: DioExceptionType.badResponse,
      response: Response(
        requestOptions: req,
        statusCode: 400,
        data: {
          'exception': {'message': 'This coupon has expired.'},
        },
      ),
    ),
  );
  screenGolden(
    'cart_coupon_error',
    overrides: [
      ...signedInOverrides(),
      cartServiceProvider.overrideWithValue(rejecting),
    ],
    home: () => const CartScreen(),
    afterPump: (tester) async {
      final fields = find.byKey(const Key('coupon.field'));
      for (var i = 0; i < fields.evaluate().length; i++) {
        await tester.enterText(fields.at(i), 'yaz25');
      }
      await tester.pump();
      final apply = find.byKey(const Key('coupon.apply'));
      for (var i = 0; i < apply.evaluate().length; i++) {
        await tester.tap(apply.at(i));
      }
      await tester.pumpAndSettle();
    },
  );
}
