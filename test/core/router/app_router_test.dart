import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/core/router/app_router.dart';

import '../../support/signed_in.dart';

void main() {
  group('authRedirect', () {
    String? guest(String loc) =>
        authRedirect(initDone: true, loggedIn: false, location: loc);
    String? user(String loc) =>
        authRedirect(initDone: true, loggedIn: true, location: loc);

    test('waits for auth init', () {
      expect(
        authRedirect(
          initDone: false,
          loggedIn: false,
          location: '/individual/orders',
        ),
        isNull,
      );
    });

    test('existing rules are unchanged', () {
      expect(guest('/individual/home'), isNull);
      expect(guest('/individual/products'), isNull);
      expect(guest('/individual/products/7'), isNull);
      expect(guest('/individual/cart'), '/login');
      expect(guest('/individual/orders'), '/login');
      expect(guest('/individual/profile'), '/login');
      expect(guest('/login'), isNull);
      expect(user('/login'), '/individual/home');
      expect(user('/register'), '/individual/home');
      expect(user('/individual/cart'), isNull);
    });

    test('guests can browse stores, reviews, Q&A and track a package', () {
      for (final loc in [
        '/individual/stores',
        '/individual/stores/3',
        '/individual/products/7/reviews',
        '/individual/products/7/questions',
        '/individual/track',
        '/individual/track/FRK-1F0B77D2',
      ]) {
        expect(guest(loc), isNull, reason: loc);
      }
    });

    test('wishlist and refunds need a login', () {
      expect(guest('/individual/wishlist'), '/login');
      expect(guest('/individual/refunds'), '/login');
      expect(user('/individual/wishlist'), isNull);
      expect(user('/individual/refunds'), isNull);
    });

    test('email link screens open for guests and signed-in users', () {
      for (final loc in ['/verify-email', '/reset-password', '/check-inbox']) {
        expect(guest(loc), isNull, reason: 'guest $loc');
        expect(user(loc), isNull, reason: 'user $loc');
      }
    });
  });

  test('every Phase 3 path has a route', () {
    final container = ProviderContainer(overrides: signedInOverrides());
    addTearDown(container.dispose);
    final config = container.read(routerProvider).configuration;
    for (final path in [
      '/individual/wishlist',
      '/individual/stores',
      '/individual/stores/3',
      '/individual/products/7/reviews',
      '/individual/products/7/questions',
      '/individual/refunds',
      '/individual/track',
      '/individual/track/FRK-1F0B77D2',
      '/verify-email?token=abc',
      '/reset-password?token=abc',
      '/check-inbox?email=a%40b.c',
    ]) {
      expect(
        config.findMatch(Uri.parse(path)).isNotEmpty,
        isTrue,
        reason: path,
      );
    }
  });

  group('seller routing', () {
    String? corp(String loc) => authRedirect(
      initDone: true,
      loggedIn: true,
      location: loc,
      role: 'CORPORATE',
    );
    String? asRole(String? role, String loc) =>
        authRedirect(initDone: true, loggedIn: true, location: loc, role: role);

    test('corporate login lands on the seller panel', () {
      expect(corp('/login'), '/seller/today');
    });

    test('corporate never sees customer screens', () {
      for (final loc in [
        '/individual/home',
        '/individual/products/7',
        '/individual/cart',
      ]) {
        expect(corp(loc), '/seller/today', reason: loc);
      }
    });

    test('corporate can open seller routes', () {
      for (final loc in [
        '/seller/today',
        '/seller/orders/5',
        '/seller/refunds',
      ]) {
        expect(corp(loc), isNull, reason: loc);
      }
    });

    test('guests and customers are kept out of the seller panel', () {
      expect(
        authRedirect(
          initDone: true,
          loggedIn: false,
          location: '/seller/today',
        ),
        '/login',
      );
      expect(asRole('INDIVIDUAL', '/seller/today'), '/individual/home');
    });

    test('admin keeps the customer routes', () {
      expect(asRole('ADMIN', '/individual/home'), isNull);
      expect(asRole('ADMIN', '/seller/today'), '/individual/home');
    });

    test('every seller path has a route', () {
      final container = ProviderContainer(overrides: signedInOverrides());
      addTearDown(container.dispose);
      final config = container.read(routerProvider).configuration;
      for (final path in [
        '/seller/today',
        '/seller/orders',
        '/seller/orders/5',
        '/seller/products',
        '/seller/account',
        '/seller/refunds',
        '/seller/questions',
        '/seller/reviews',
      ]) {
        expect(
          config.findMatch(Uri.parse(path)).isNotEmpty,
          isTrue,
          reason: path,
        );
      }
    });
  });
}
