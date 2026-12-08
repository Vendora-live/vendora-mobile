import 'package:flutter/material.dart';
import 'package:vendora_mobile/features/shared/widgets/category_tile.dart';
import 'package:vendora_mobile/features/shared/widgets/empty_state.dart';
import 'package:vendora_mobile/features/shared/widgets/promo_banner.dart';
import 'package:vendora_mobile/features/shared/widgets/section_header.dart';
import 'test_app.dart';

void main() {
  themedGolden(
    'tiles_section_promo_empty',
    () => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SectionHeader(
          title: 'Categories',
          actionLabel: 'See all',
          onAction: () {},
        ),
        Wrap(
          children: [
            for (var i = 0; i < 6; i++)
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: CategoryTile(
                  index: i,
                  icon: Icons.category_outlined,
                  label: 'Tile $i',
                  onTap: () {},
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        const PromoBanner(
          title: 'Free shipping',
          subtitle: 'On orders over 500',
          icon: Icons.local_shipping_outlined,
        ),
        EmptyState(
          icon: Icons.inbox_outlined,
          title: 'Nothing here',
          message: 'Come back later',
          actionLabel: 'Shop',
          onAction: () {},
        ),
      ],
    ),
  );
}
