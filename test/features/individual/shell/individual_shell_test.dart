import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/individual/shell/individual_shell.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';
import 'package:vendora_mobile/features/shared/providers/cart_provider.dart';
import 'package:vendora_mobile/features/shared/widgets/floating_nav_bar.dart';

import '../../../support/signed_in.dart';

const _paths = [
  '/individual/home',
  '/individual/products',
  '/individual/products/7',
  '/individual/cart',
  '/individual/orders',
  '/individual/orders/5',
  '/individual/profile',
  '/individual/checkout',
  '/individual/wishlist',
];

GoRouter _router(String initial) => GoRouter(
  initialLocation: initial,
  routes: [
    ShellRoute(
      builder: (context, state, child) => IndividualShell(child: child),
      routes: [
        for (final p in _paths)
          GoRoute(
            path: p,
            builder: (context, state) => Center(child: Text('page:$p')),
          ),
      ],
    ),
  ],
);

void main() {
  Future<GoRouter> pump(WidgetTester t, String initial, {int cart = 0}) async {
    final router = _router(initial);
    final container = ProviderContainer(
      overrides: [
        ...signedInOverrides(),
        cartItemCountProvider.overrideWithValue(cart),
      ],
    );
    addTearDown(container.dispose);
    // authProvider is lazy: wait for the stored session to load.
    await container.read(authProvider.notifier).initFuture;
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await t.pumpAndSettle();
    return router;
  }

  bool selected(WidgetTester t, int i) => t
      .getSemantics(find.byKey(Key('floatingNav.item.$i')))
      .flagsCollection
      .isSelected
      .toString()
      .contains('isTrue');

  Future<void> expectOnlyTab(WidgetTester t, String path, int tab) async {
    await pump(t, path);
    for (var i = 0; i < 5; i++) {
      expect(selected(t, i), i == tab, reason: '$path tab $i');
    }
  }

  testWidgets('renders the shared FloatingNavBar with 5 tabs', (t) async {
    await pump(t, '/individual/home');
    expect(find.byType(FloatingNavBar), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byKey(const Key('floatingNav.item.4')), findsOneWidget);
    expect(find.byKey(const Key('floatingNav.item.5')), findsNothing);
  });

  testWidgets('tab order: explore, cart, favorites, orders, account', (
    t,
  ) async {
    await pump(t, '/individual/home');
    final labels = [
      for (var i = 0; i < 5; i++)
        t.getSemantics(find.byKey(Key('floatingNav.item.$i'))).label,
    ];
    expect(labels[0], contains('nav.explore'));
    expect(labels[1], contains('nav.cart'));
    expect(labels[2], contains('nav.favorites'));
    expect(labels[3], contains('nav.orders'));
    expect(labels[4], contains('nav.account'));
  });

  testWidgets('wishlist selects tab 2', (t) => expectOnlyTab(t, _paths[8], 2));

  testWidgets('home selects tab 0', (t) => expectOnlyTab(t, _paths[0], 0));
  testWidgets('products selects tab 0', (t) => expectOnlyTab(t, _paths[1], 0));

  testWidgets('cart selects tab 1', (t) => expectOnlyTab(t, _paths[3], 1));
  testWidgets('orders selects tab 3', (t) => expectOnlyTab(t, _paths[4], 3));
  // Detail screens have their own floating bar (buy / pay) -> no nav.
  for (final p in [_paths[2], _paths[5], _paths[7]]) {
    testWidgets('$p hides the nav bar', (t) async {
      await pump(t, p);
      expect(find.text('page:$p'), findsOneWidget);
      expect(find.byType(FloatingNavBar), findsNothing);
    });
  }
  testWidgets('profile selects tab 4', (t) => expectOnlyTab(t, _paths[6], 4));

  testWidgets('tab 0 navigates to /individual/home', (t) async {
    final router = await pump(t, '/individual/cart');
    await t.tap(find.byKey(const Key('floatingNav.item.0')));
    await t.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/individual/home');
  });

  testWidgets('tabs 1-4 navigate to cart, wishlist, orders, profile', (
    t,
  ) async {
    final router = await pump(t, '/individual/home');
    final expected = {
      1: '/individual/cart',
      2: '/individual/wishlist',
      3: '/individual/orders',
      4: '/individual/profile',
    };
    for (final e in expected.entries) {
      await t.tap(find.byKey(Key('floatingNav.item.${e.key}')));
      await t.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, e.value);
    }
  });

  testWidgets('cart badge shows the cart count', (t) async {
    await pump(t, '/individual/home', cart: 3);
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('no badge when the cart is empty', (t) async {
    await pump(t, '/individual/home');
    expect(find.text('0'), findsNothing);
  });

  testWidgets('content ends above the bar (not hidden behind it)', (t) async {
    await pump(t, '/individual/home');
    final content = t.getBottomLeft(find.text('page:/individual/home'));
    final bar = t.getTopLeft(find.byType(FloatingNavBar));
    expect(content.dy, lessThanOrEqualTo(bar.dy));
  });
}
