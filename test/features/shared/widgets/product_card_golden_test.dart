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

  themedGolden(
    'product_card_favorite',
    () => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 159,
          child: ProductCard(
            name: 'Heart off',
            storeName: 'Acme Store',
            price: 1299.5,
            image: const AssetImageSource(_asset),
            onAdd: () {},
            onFavorite: () {},
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 159,
          child: ProductCard(
            name: 'Heart on',
            storeName: 'Acme Store',
            price: 1299.5,
            image: const AssetImageSource(_asset),
            onAdd: () {},
            isFavorite: true,
            onFavorite: () {},
          ),
        ),
      ],
    ),
  );

  themedGolden(
    'product_card_rating',
    () => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 159,
          child: ProductCard(
            name: 'Wireless Headphones with a very long name',
            storeName: 'Acme Store',
            price: 1299.5,
            image: const AssetImageSource(_asset),
            onAdd: () {},
            onFavorite: () {},
            rating: 4.46,
            reviewCount: 128,
          ),
        ),
        const SizedBox(width: 10),
        const ProductCard(
          variant: ProductCardVariant.rail,
          name: 'Rail with rating',
          price: 99,
          image: AssetImageSource(_asset),
          rating: 3.8,
          reviewCount: 6,
        ),
      ],
    ),
  );

  themedGolden(
    'product_card_favorite_rail',
    () => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProductCard(
          variant: ProductCardVariant.rail,
          name: 'Rail off',
          price: 99,
          image: const AssetImageSource(_asset),
          onFavorite: () {},
        ),
        const SizedBox(width: 10),
        ProductCard(
          variant: ProductCardVariant.rail,
          name: 'Rail on',
          price: 99,
          image: const AssetImageSource(_asset),
          isFavorite: true,
          onFavorite: () {},
        ),
      ],
    ),
  );
}
