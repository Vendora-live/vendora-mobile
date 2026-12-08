import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/widgets/floating_nav_bar.dart';
import '../../../core/theme/seller_theme.dart';

/// Hosts the 4 seller tabs behind the shared [FloatingNavBar], re-themed
/// orange. Pushed screens (order detail, refunds, questions, reviews) get no
/// nav. A corporate account without a store shows a "create it on the web"
/// message instead of the tab content.
class SellerShell extends ConsumerWidget {
  final Widget child;
  const SellerShell({super.key, required this.child});

  static const _routes = [
    '/seller/today',
    '/seller/orders',
    '/seller/products',
    '/seller/account',
  ];

  /// Only the four tab roots show the nav; anything deeper is a pushed screen.
  static final _tabRoot = RegExp(r'^/seller/(today|orders|products|account)$');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasStore = ref.watch(authProvider)?.storeId != null;
    final location = GoRouterState.of(context).matchedLocation;
    final showNav = hasStore && _tabRoot.hasMatch(location);
    final selected = _routes.indexWhere(location.startsWith);

    return Theme(
      data: sellerTheme(Theme.of(context)),
      child: Builder(
        builder: (context) => Scaffold(
          body: hasStore ? child : const _NoStore(),
          bottomNavigationBar: showNav
              ? FloatingNavBar(
                  currentIndex: selected < 0 ? 0 : selected,
                  onTap: (i) => context.go(_routes[i]),
                  items: [
                    FloatingNavItem(
                      icon: Icons.today_outlined,
                      selectedIcon: Icons.today_rounded,
                      label: 'seller.nav.today'.tr(),
                    ),
                    FloatingNavItem(
                      icon: Icons.inventory_2_outlined,
                      selectedIcon: Icons.inventory_2_rounded,
                      label: 'seller.nav.orders'.tr(),
                    ),
                    FloatingNavItem(
                      icon: Icons.storefront_outlined,
                      selectedIcon: Icons.storefront_rounded,
                      label: 'seller.nav.products'.tr(),
                    ),
                    FloatingNavItem(
                      icon: Icons.person_outlined,
                      selectedIcon: Icons.person_rounded,
                      label: 'seller.nav.account'.tr(),
                    ),
                  ],
                )
              : null,
        ),
      ),
    );
  }
}

class _NoStore extends StatelessWidget {
  const _NoStore();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(VendoraTokens.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.storefront_outlined,
                size: 48,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: VendoraTokens.s12),
              Text(
                'seller.noStore.title'.tr(),
                style: text.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: VendoraTokens.s8),
              Text(
                'seller.noStore.body'.tr(),
                style: text.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
