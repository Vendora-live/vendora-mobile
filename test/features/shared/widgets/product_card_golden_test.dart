import 'package:flutter/material.dart';
import 'package:vendora_mobile/core/utils/image_url.dart';
import 'package:vendora_mobile/features/shared/widgets/product_card.dart';
import 'test_app.dart';

const _asset = 'assets/images/categories/cat-electronics.jfif';

void main() {
  themedGolden(
    'product_card',
    () => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 159,
          child: ProductCard(
            variant: ProductCardVariant.grid,
            name: 'Wireless Headphones with a very long name',
            storeName: 'Acme Store',
            price: 1299.5,
            image: const AssetImageSource(_asset),
            onAdd: () {},
          ),
        ),
        const SizedBox(width: 10),
        const ProductCard(
          variant: ProductCardVariant.rail,
          name: 'Wireless Headphones with a very long name',
          storeName: 'Acme Store',
          price: 1299.5,
          image: NoImageSource(),
        ),
      ],
    ),
  );
}
