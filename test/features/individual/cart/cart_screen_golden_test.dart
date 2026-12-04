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
}
