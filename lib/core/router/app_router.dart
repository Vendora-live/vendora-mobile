import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/forgot_password_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/register_screen.dart';
import '../../features/individual/addresses/addresses_screen.dart';
import '../../features/individual/cart/cart_screen.dart';
import '../../features/individual/checkout/checkout_screen.dart';
import '../../features/individual/home/home_screen.dart';
import '../../features/individual/orders/order_detail_screen.dart';
import '../../features/individual/orders/orders_screen.dart';
import '../../features/individual/products/product_detail_screen.dart';
import '../../features/individual/products/products_screen.dart';
import '../../features/individual/profile/profile_screen.dart';
import '../../features/individual/shell/individual_shell.dart';
import '../../features/shared/providers/auth_provider.dart';
import '../../features/shared/widgets/placeholder_screen.dart';
import 'fade_through_page.dart';

/// Auth redirect rule (pure, unit-tested in test/core/router).
/// Returns the path to redirect to, or null to stay.
String? authRedirect({
  required bool initDone,
  required bool loggedIn,
  required String location,
}) {
  // Init tamamlanmadan yönlendirme yapma — mevcut sayfada kal.
  if (!initDone) return null;
  final loc = location;
  final isAuthRoute =
      loc == '/login' || loc == '/register' || loc == '/forgot-password';
  // Email-link screens work signed in or out (Phase 3 E).
  final isLinkRoute =
      loc == '/verify-email' ||
      loc == '/reset-password' ||
      loc == '/check-inbox';
  final isPublicRoute =
      loc == '/individual/home' ||
      loc == '/individual/products' ||
      loc.startsWith('/individual/products/') ||
      loc == '/individual/stores' ||
      loc.startsWith('/individual/stores/') ||
      loc == '/individual/track' ||
      loc.startsWith('/individual/track/');

  if (isLinkRoute) return null;
  if (!loggedIn && !isAuthRoute && !isPublicRoute) return '/login';
  if (loggedIn && isAuthRoute) return '/individual/home';
  return null;
}

/// Phase 3 placeholder route (replaced by the feature tasks).
GoRoute _placeholder(String path, String titleKey, IconData icon) => GoRoute(
  path: path,
  builder: (context, state) =>
      PlaceholderScreen(titleKey: titleKey, icon: icon),
);

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/individual/home',
    redirect: (context, state) => authRedirect(
      initDone: ref.read(authInitProvider).hasValue,
      loggedIn: ref.read(authProvider) != null,
      location: state.matchedLocation,
    ),
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      // Phase 3 E: email-link screens (placeholders until task E).
      _placeholder(
        '/verify-email',
        'authLinks.verifyTitle',
        Icons.mark_email_read_rounded,
      ),
      _placeholder(
        '/reset-password',
        'authLinks.resetTitle',
        Icons.lock_reset_rounded,
      ),
      _placeholder('/check-inbox', 'authLinks.inboxTitle', Icons.mail_rounded),
      ShellRoute(
        builder: (context, state, child) => IndividualShell(child: child),
        routes: [
          GoRoute(
            path: '/individual/home',
            pageBuilder: (context, state) =>
                fadeThroughPage(key: state.pageKey, child: const HomeScreen()),
          ),
          GoRoute(
            path: '/individual/products',
            pageBuilder: (context, state) {
              final q = state.uri.queryParameters;
              return fadeThroughPage(
                key: state.pageKey,
                child: ProductsScreen(
                  categoryId: int.tryParse(q['categoryId'] ?? ''),
                  search: q['search'],
                  autofocus: q['focus'] == 'true',
                ),
              );
            },
          ),
          GoRoute(
            path: '/individual/products/:id',
            builder: (context, state) => ProductDetailScreen(
              productId: int.parse(state.pathParameters['id']!),
              heroTag: state.extra as String?,
            ),
            routes: [
              // Phase 3 C (placeholders until task C).
              _placeholder(
                'reviews',
                'reviews.allTitle',
                Icons.reviews_rounded,
              ),
              _placeholder(
                'questions',
                'questions.allTitle',
                Icons.forum_rounded,
              ),
            ],
          ),
          GoRoute(
            path: '/individual/cart',
            pageBuilder: (context, state) =>
                fadeThroughPage(key: state.pageKey, child: const CartScreen()),
          ),
          GoRoute(
            path: '/individual/checkout',
            builder: (context, state) => const CheckoutScreen(),
          ),
          GoRoute(
            path: '/individual/orders',
            pageBuilder: (context, state) => fadeThroughPage(
              key: state.pageKey,
              child: const OrdersScreen(),
            ),
            // Nested so `go('/individual/orders/<id>')` keeps the list below
            // the detail (back works after checkout's cancelled-payment jump).
            routes: [
              GoRoute(
                path: ':id',
                builder: (context, state) => OrderDetailScreen(
                  orderId: int.parse(state.pathParameters['id']!),
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/individual/addresses',
            builder: (context, state) => const AddressesScreen(),
          ),
          // Phase 3 placeholders (replaced by tasks B, C, D).
          _placeholder(
            '/individual/wishlist',
            'wishlist.title',
            Icons.favorite_rounded,
          ),
          GoRoute(
            path: '/individual/stores',
            builder: (context, state) => const PlaceholderScreen(
              titleKey: 'stores.title',
              icon: Icons.storefront_rounded,
            ),
            routes: [
              _placeholder(
                ':id',
                'stores.detailTitle',
                Icons.storefront_rounded,
              ),
            ],
          ),
          _placeholder(
            '/individual/refunds',
            'refunds.title',
            Icons.assignment_return_rounded,
          ),
          GoRoute(
            path: '/individual/track',
            builder: (context, state) => const PlaceholderScreen(
              titleKey: 'tracking.title',
              icon: Icons.local_shipping_rounded,
            ),
            routes: [
              _placeholder(
                ':number',
                'tracking.title',
                Icons.local_shipping_rounded,
              ),
            ],
          ),
          GoRoute(
            path: '/individual/profile',
            pageBuilder: (context, state) => fadeThroughPage(
              key: state.pageKey,
              child: const ProfileScreen(),
            ),
          ),
        ],
      ),
    ],
  );

  // Init tamamlandığında ve auth değiştiğinde router redirect'i yeniden çalıştır.
  ref.listen(authInitProvider, (_, _) => router.refresh());
  ref.listen(authProvider, (_, _) => router.refresh());

  return router;
});
