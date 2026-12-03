import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/providers/cart_provider.dart';
import '../../shared/widgets/login_prompt.dart';

class IndividualShell extends ConsumerWidget {
  final Widget child;
  const IndividualShell({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartCount = ref.watch(cartItemCountProvider);
    final location  = GoRouterState.of(context).matchedLocation;

    int selectedIndex = 0;
    if (location.startsWith('/individual/cart')) {
      selectedIndex = 1;
    } else if (location.startsWith('/individual/orders')) {
      selectedIndex = 2;
    } else if (location.startsWith('/individual/profile')) {
      selectedIndex = 3;
    }

    return Scaffold(
      body: child,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: selectedIndex,
          onDestinationSelected: (i) {
            final isLoggedIn = ref.read(authProvider) != null;
            if (i != 0 && !isLoggedIn) {
              showLoginRequired(context);
              return;
            }
            switch (i) {
              case 0: context.go('/individual/products');
              case 1: context.go('/individual/cart');
              case 2: context.go('/individual/orders');
              case 3: context.go('/individual/profile');
            }
          },
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.storefront_outlined),
              selectedIcon: Icon(Icons.storefront_rounded),
              label: 'Ürünler',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: cartCount > 0,
                label: Text('$cartCount',
                    style: const TextStyle(fontSize: 10, color: Colors.white)),
                backgroundColor: AppColors.primary,
                child: const Icon(Icons.shopping_bag_outlined),
              ),
              selectedIcon: Badge(
                isLabelVisible: cartCount > 0,
                label: Text('$cartCount',
                    style: const TextStyle(fontSize: 10, color: Colors.white)),
                backgroundColor: AppColors.primary,
                child: const Icon(Icons.shopping_bag_rounded),
              ),
              label: 'Sepet',
            ),
            const NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long_rounded),
              label: 'Siparişler',
            ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Hesabım',
            ),
          ],
        ),
      ),
    );
  }
}
