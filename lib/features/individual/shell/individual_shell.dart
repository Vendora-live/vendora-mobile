import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/providers/cart_provider.dart';
import '../../shared/widgets/floating_nav_bar.dart';
import '../../shared/widgets/login_prompt.dart';

/// Hosts the 5 individual tabs behind the shared [FloatingNavBar].
///
/// Layout rule for every screen inside the shell: the bar is the Scaffold's
/// `bottomNavigationBar` (no `extendBody`), so the body always ends above the
/// bar and screens need NO extra bottom padding for it. Screens that add their
/// own floating bar (product detail, order detail, checkout) get no nav.
class IndividualShell extends ConsumerWidget {
  final Widget child;
  const IndividualShell({super.key, required this.child});

  static const _routes = [
    '/individual/home',
    '/individual/cart',
    '/individual/wishlist',
    '/individual/orders',
    '/individual/profile',
  ];

  /// Screens with their own floating bar (buy / pay) hide the nav.
  static final _noNav = RegExp(
    r'^/individual/(products/[^/]+|orders/[^/]+|checkout)$',
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartCount = ref.watch(cartItemCountProvider);
    final location = GoRouterState.of(context).matchedLocation;
    if (_noNav.hasMatch(location)) return Scaffold(body: child);

    int selectedIndex = 0;
    if (location.startsWith('/individual/cart')) {
      selectedIndex = 1;
    } else if (location.startsWith('/individual/wishlist')) {
      selectedIndex = 2;
    } else if (location.startsWith('/individual/orders')) {
      selectedIndex = 3;
    } else if (location.startsWith('/individual/profile')) {
      selectedIndex = 4;
    }

    return Scaffold(
      body: child,
      bottomNavigationBar: FloatingNavBar(
        currentIndex: selectedIndex,
        onTap: (i) {
          final isLoggedIn = ref.read(authProvider) != null;
          if (i != 0 && !isLoggedIn) {
            showLoginRequired(context);
            return;
          }
          context.go(_routes[i]);
        },
        items: [
          FloatingNavItem(
            icon: Icons.storefront_outlined,
            selectedIcon: Icons.storefront_rounded,
            label: 'nav.explore'.tr(),
          ),
          FloatingNavItem(
            icon: Icons.shopping_bag_outlined,
            selectedIcon: Icons.shopping_bag_rounded,
            label: 'nav.cart'.tr(),
            badgeCount: cartCount,
          ),
          FloatingNavItem(
            icon: Icons.favorite_border_rounded,
            selectedIcon: Icons.favorite_rounded,
            label: 'nav.favorites'.tr(),
          ),
          FloatingNavItem(
            icon: Icons.receipt_long_outlined,
            selectedIcon: Icons.receipt_long_rounded,
            label: 'nav.orders'.tr(),
          ),
          FloatingNavItem(
            icon: Icons.person_outlined,
            selectedIcon: Icons.person_rounded,
            label: 'nav.account'.tr(),
          ),
        ],
      ),
    );
  }
}
