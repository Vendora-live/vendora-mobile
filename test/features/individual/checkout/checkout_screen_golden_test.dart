import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/address.dart';
import 'package:vendora_mobile/core/models/cart.dart';
import 'package:vendora_mobile/core/services/address_service.dart';
import 'package:vendora_mobile/core/services/cart_service.dart';
import 'package:vendora_mobile/features/individual/checkout/checkout_screen.dart';

import '../../../support/screen_golden.dart';
import '../../../support/signed_in.dart';

class _MockAddressService extends Mock implements AddressService {}

class _MockCartService extends Mock implements CartService {}

void main() {
  final addresses = _MockAddressService();
  when(() => addresses.getMyAddresses()).thenAnswer(
    (_) async => const [
      Address(
        id: 1,
        city: 'Istanbul',
        district: 'Kadikoy',
        fullAddress: 'Moda Cad. No 5 Daire 3',
        phoneNumber: '5551112233',
      ),
      Address(
        id: 2,
        city: 'Ankara',
        district: 'Cankaya',
        fullAddress: 'Tunali Hilmi Cad. 12',
        phoneNumber: '5554445566',
      ),
    ],
  );
  final cart = _MockCartService();
  when(() => cart.getCart()).thenAnswer(
    (_) async => Cart(
      cartId: 'c',
      userId: 1,
      total: 579.7,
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
          unitPrice: 79.9,
          quantity: 1,
        ),
      ],
    ),
  );

  screenGolden(
    'checkout',
    overrides: [
      ...signedInOverrides(),
      addressServiceProvider.overrideWithValue(addresses),
      cartServiceProvider.overrideWithValue(cart),
    ],
    home: () => const CheckoutScreen(),
  );

  final discounted = _MockCartService();
  when(() => discounted.getCart()).thenAnswer(
    (_) async => Cart(
      cartId: 'c',
      userId: 1,
      total: 579.7,
      discountedTotal: 521.73,
      discountAmount: 57.97,
      appliedCouponCode: 'SAVE10',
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
          unitPrice: 79.9,
          quantity: 1,
        ),
      ],
    ),
  );
  screenGolden(
    'checkout_discount',
    overrides: [
      ...signedInOverrides(),
      addressServiceProvider.overrideWithValue(addresses),
      cartServiceProvider.overrideWithValue(discounted),
    ],
    home: () => const CheckoutScreen(),
  );
}
