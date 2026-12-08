import 'package:flutter/material.dart';
import 'package:vendora_mobile/core/utils/image_url.dart';
import 'package:vendora_mobile/features/shared/widgets/payment_success.dart';
import 'package:vendora_mobile/features/shared/widgets/product_card.dart';
import 'package:vendora_mobile/features/shared/widgets/promo_banner.dart';
import 'test_app.dart';

const _asset = 'assets/images/categories/cat-electronics.jfif';

/// Settled state of the Wave 4b creative pieces: featured card, the three
/// carousel tones and the payment-success view.
void main() {
  themedGolden(
    'featured_promo_success',
    () => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ProductCard(
          variant: ProductCardVariant.featured,
          name: 'Wireless Headphones with a very long name',
          storeName: 'Acme Store',
          featuredLabel: 'Featured',
          price: 1299.5,
          image: const AssetImageSource(_asset),
          onAdd: () {},
        ),
        const SizedBox(height: 12),
        const PromoBanner(
          title: 'Discover today\'s picks',
          subtitle: 'Fresh products from our stores',
          icon: Icons.local_offer_rounded,
        ),
        const SizedBox(height: 8),
        const PromoBanner(
          title: 'Many stores, one cart',
          subtitle: 'Shop across stores in a single checkout',
          icon: Icons.storefront_rounded,
          tone: PromoTone.soft,
        ),
        const SizedBox(height: 8),
        const PromoBanner(
          title: 'Pay securely',
          subtitle: 'Card payments are protected by Stripe',
          icon: Icons.verified_user_rounded,
          tone: PromoTone.deep,
        ),
        const SizedBox(height: 12),
        const SizedBox(height: 220, child: PaymentSuccessView()),
      ],
    ),
  );
}
