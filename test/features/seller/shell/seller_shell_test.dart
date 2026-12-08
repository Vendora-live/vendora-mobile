import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vendora_mobile/core/theme/app_colors.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/core/theme/vendora_tokens.dart';
import 'package:vendora_mobile/features/seller/account/seller_account_screen.dart';
import 'package:vendora_mobile/features/seller/orders/seller_orders_screen.dart';
import 'package:vendora_mobile/features/seller/products/seller_products_screen.dart';
import 'package:vendora_mobile/features/seller/shell/seller_shell.dart';
import 'package:vendora_mobile/features/seller/today/today_screen.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';
import 'package:vendora_mobile/features/shared/widgets/floating_nav_bar.dart';

import '../../../support/signed_in.dart';

GoRouter _router(String initial) => GoRouter(
  initialLocation: initial,
  routes: [
    ShellRoute(
      builder: (context, state, child) => SellerShell(child: child),
      routes: [
        GoRoute(
          path: '/seller/today',
          builder: (context, state) => const TodayScreen(),
        ),
        GoRoute(
          path: '/seller/orders',
          builder: (context, state) => const SellerOrdersScreen(),
        ),
        GoRoute(
          path: '/seller/orders/:id',
          builder: (context, state) => const Text('page:order'),
        ),
        GoRoute(
          path: '/seller/products',
          builder: (context, state) => const SellerProductsScreen(),
        ),
        GoRoute(
          path: '/seller/account',
          builder: (context, state) => const SellerAccountScreen(),
        ),
        GoRoute(
          path: '/seller/refunds',
          builder: (context, state) => const Text('page:refunds'),
        ),
        GoRoute(
          path: '/probe',
          builder: (context, state) => Builder(
            builder: (context) => Column(
              children: [
                Text(
                  'primary:${Theme.of(context).colorScheme.primary.toARGB32()}',
                ),
                Text(
                  'token:${Theme.of(context).extension<VendoraTokens>()!.primary.toARGB32()}',
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  ],
);

void main() {
  Future<GoRouter> pump(
    WidgetTester t,
    String initial, {
    int? storeId = 7,
    ThemeData? theme,
  }) async {
    final router = _router(initial);
    final container = ProviderContainer(
      overrides: signedInOverrides(role: 'CORPORATE', storeId: storeId),
    );
    addTearDown(container.dispose);
    await container.read(authProvider.notifier).initFuture;
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: theme ?? AppTheme.light,
          routerConfig: router,
        ),
      ),
    );
    await t.pumpAndSettle();
    return router;
  }

  String path(GoRouter r) => r.routeInformationProvider.value.uri.path;

  testWidgets('shows the four seller tabs', (t) async {
    await pump(t, '/seller/today');
    expect(find.byType(FloatingNavBar), findsOneWidget);
    final labels = [
      for (var i = 0; i < 4; i++)
        t.getSemantics(find.byKey(Key('floatingNav.item.$i'))).label,
    ];
    expect(labels[0], contains('seller.nav.today'));
    expect(labels[1], contains('seller.nav.orders'));
    expect(labels[2], contains('seller.nav.products'));
    expect(labels[3], contains('seller.nav.account'));
    expect(find.byKey(const Key('floatingNav.item.4')), findsNothing);
    expect(find.textContaining('nav.cart'), findsNothing);
  });

  testWidgets('tapping Orders goes to /seller/orders', (t) async {
    final router = await pump(t, '/seller/today');
    await t.tap(find.byKey(const Key('floatingNav.item.1')));
    await t.pumpAndSettle();
    expect(path(router), '/seller/orders');
  });

  testWidgets('every tab navigates to its seller route', (t) async {
    final router = await pump(t, '/seller/today');
    final expected = {
      2: '/seller/products',
      3: '/seller/account',
      0: '/seller/today',
    };
    for (final e in expected.entries) {
      await t.tap(find.byKey(Key('floatingNav.item.${e.key}')));
      await t.pumpAndSettle();
      expect(path(router), e.value);
    }
  });

  testWidgets('the tab matching the route is selected', (t) async {
    await pump(t, '/seller/products');
    final sem = t.getSemantics(find.byKey(const Key('floatingNav.item.2')));
    expect(sem.flagsCollection.isSelected.toString(), contains('isTrue'));
  });

  testWidgets('uses the orange accent in light and dark', (t) async {
    await pump(t, '/probe');
    expect(
      find.text('primary:${AppColors.sellerAccentLight.toARGB32()}'),
      findsOneWidget,
    );
    expect(
      find.text('token:${AppColors.sellerAccentLight.toARGB32()}'),
      findsOneWidget,
    );

    await pump(t, '/probe', theme: AppTheme.dark);
    expect(
      find.text('primary:${AppColors.sellerAccentDark.toARGB32()}'),
      findsOneWidget,
    );
    expect(
      find.text('token:${AppColors.sellerAccentDark.toARGB32()}'),
      findsOneWidget,
    );
  });

  testWidgets('pushed seller screens hide the nav', (t) async {
    for (final p in ['/seller/orders/5', '/seller/refunds']) {
      await pump(t, p);
      expect(find.byType(FloatingNavBar), findsNothing, reason: p);
    }
  });

  testWidgets('shell shows no-store state when storeId is null', (t) async {
    await pump(t, '/seller/today', storeId: null);
    expect(find.text('seller.noStore.title'), findsOneWidget);
    expect(find.text('seller.noStore.body'), findsOneWidget);
    expect(find.byType(TodayScreen), findsNothing);
  });
}
