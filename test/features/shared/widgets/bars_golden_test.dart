import 'package:flutter/material.dart';
import 'package:vendora_mobile/features/shared/widgets/bottom_action_bar.dart';
import 'package:vendora_mobile/features/shared/widgets/floating_nav_bar.dart';
import 'test_app.dart';

void main() {
  themedGolden(
    'floating_bars',
    () => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FloatingNavBar(
          currentIndex: 1,
          onTap: (_) {},
          items: const [
            FloatingNavItem(icon: Icons.explore_outlined, label: 'Explore'),
            FloatingNavItem(
              icon: Icons.shopping_bag_outlined,
              label: 'Cart',
              badgeCount: 3,
            ),
            FloatingNavItem(icon: Icons.receipt_long_outlined, label: 'Orders'),
            FloatingNavItem(icon: Icons.person_outline, label: 'Account'),
          ],
        ),
        const SizedBox(height: 8),
        BottomActionBar(
          label: 'Total',
          price: 1299.5,
          ctaLabel: 'Add to cart',
          onCta: () {},
        ),
      ],
    ),
  );
}
