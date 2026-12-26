import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/check_inbox_screen.dart';
import '../../features/auth/forgot_password_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/register_screen.dart';
import '../../features/auth/reset_password_screen.dart';
import '../../features/auth/verify_email_screen.dart';
import '../../features/individual/addresses/addresses_screen.dart';
import '../../features/individual/cart/cart_screen.dart';
import '../../features/individual/checkout/checkout_screen.dart';
import '../../features/individual/home/home_screen.dart';
import '../../features/individual/orders/order_detail_screen.dart';
import '../../features/individual/orders/orders_screen.dart';
import '../../features/individual/products/product_detail_screen.dart';
import '../../features/individual/products/product_questions_screen.dart';
import '../../features/individual/products/product_reviews_screen.dart';
import '../../features/individual/products/products_screen.dart';
import '../../features/individual/profile/profile_screen.dart';
import '../../features/individual/refunds/refunds_screen.dart';
import '../../features/individual/stores/store_detail_screen.dart';
import '../../features/individual/stores/stores_screen.dart';
import '../../features/individual/tracking/track_package_screen.dart';
import '../../features/individual/tracking/tracking_screen.dart';
import '../../features/individual/wishlist/wishlist_screen.dart';
import '../../features/individual/shell/individual_shell.dart';
import '../../features/seller/account/seller_account_screen.dart';
import '../../features/seller/orders/seller_order_detail_screen.dart';
import '../../features/seller/orders/seller_orders_screen.dart';
import '../../features/seller/products/seller_products_screen.dart';
import '../../features/seller/questions/seller_questions_screen.dart';
import '../../features/seller/refunds/seller_refunds_screen.dart';
import '../../features/seller/reviews/seller_reviews_screen.dart';
import '../../features/seller/shell/seller_shell.dart';
import '../../features/seller/today/today_screen.dart';
import '../../features/shared/notifications/notifications_screen.dart';
import '../../features/shared/providers/auth_provider.dart';
import '../models/order.dart';
import 'fade_through_page.dart';

/// Auth redirect rule (pure, unit-tested in test/core/router).
/// Returns the path to redirect to, or null to stay.
String? authRedirect({
  required bool initDone,
  required bool loggedIn,
  required String location,
  String? role,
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
  final isSellerRoute = loc == '/seller' || loc.startsWith('/seller/');
  if (!loggedIn && isSellerRoute) return '/login';
  if (loggedIn && role == 'CORPORATE') {
    if (isAuthRoute || loc == '/individual' || loc.startsWith('/individual/')) {
      return '/seller/today';
    }
    if (isSellerRoute) return null;
  }
  if (loggedIn && isSellerRoute) return '/individual/home';
  if (!loggedIn && !isAuthRoute && !isPublicRoute) return '/login';
  if (loggedIn && isAuthRoute) return '/individual/home';
  return null;
}

/// `?tab=<n>` on seller list routes (Today cards deep-link into a tab).
int _tab(GoRouterState state) =>
    int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0;

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/individual/home',
    redirect: (context, state) => authRedirect(
      initDone: ref.read(authInitProvider).hasValue,
      loggedIn: ref.read(authProvider) != null,
      location: state.matchedLocation,
      role: ref.read(authProvider)?.role,
    ),
    routes: [
      GoRoute(
        path: '/login',
        // `extra` = pending 2FA token handed over by register + Google (never in the URL).
        builder: (context, state) =>
            LoginScreen(initialPendingToken: state.extra as String?),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      // Email-link screens (public; opened by App Links from the mail).
      GoRoute(
        path: '/verify-email',
        builder: (context, state) =>
            VerifyEmailScreen(token: state.uri.queryParameters['token']),
      ),
      GoRoute(
        path: '/reset-password',
        builder: (context, state) =>
            ResetPasswordScreen(token: state.uri.queryParameters['token']),
      ),
      GoRoute(
        path: '/check-inbox',
        builder: (context, state) =>
            CheckInboxScreen(email: state.uri.queryParameters['email'] ?? ''),
      ),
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
              GoRoute(
                path: 'reviews',
                builder: (context, state) => ProductReviewsScreen(
                  productId: int.parse(state.pathParameters['id']!),
                ),
              ),
              GoRoute(
                path: 'questions',
                builder: (context, state) => ProductQuestionsScreen(
                  productId: int.parse(state.pathParameters['id']!),
                ),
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
                  openReview: state.uri.queryParameters.containsKey('review'),
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/individual/addresses',
            builder: (context, state) => const AddressesScreen(),
          ),
          GoRoute(
            path: '/individual/wishlist',
            pageBuilder: (context, state) => fadeThroughPage(
              key: state.pageKey,
              child: const WishlistScreen(),
            ),
          ),
          GoRoute(
            path: '/individual/stores',
            builder: (context, state) => const StoresScreen(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (context, state) => StoreDetailScreen(
                  storeId: int.parse(state.pathParameters['id']!),
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/individual/refunds',
            builder: (context, state) => const RefundsScreen(),
          ),
          GoRoute(
            path: '/individual/notifications',
            builder: (context, state) => const NotificationsScreen(),
          ),
          GoRoute(
            path: '/individual/track',
            builder: (context, state) => const TrackPackageScreen(),
            routes: [
              GoRoute(
                path: ':number',
                builder: (context, state) => TrackingScreen(
                  trackingNumber: state.pathParameters['number']!,
                ),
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
      ShellRoute(
        builder: (context, state, child) => SellerShell(child: child),
        routes: [
          GoRoute(
            path: '/seller/today',
            pageBuilder: (context, state) =>
                fadeThroughPage(key: state.pageKey, child: const TodayScreen()),
          ),
          GoRoute(
            path: '/seller/orders',
            pageBuilder: (context, state) => fadeThroughPage(
              key: state.pageKey,
              child: SellerOrdersScreen(initialTab: _tab(state)),
            ),
            routes: [
              GoRoute(
                path: ':id',
                builder: (context, state) => SellerOrderDetailScreen(
                  subOrderId: int.parse(state.pathParameters['id']!),
                  initial: state.extra as Order?,
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/seller/products',
            pageBuilder: (context, state) => fadeThroughPage(
              key: state.pageKey,
              child: SellerProductsScreen(
                lowStockOnly: state.uri.queryParameters['filter'] == 'low',
              ),
            ),
          ),
          GoRoute(
            path: '/seller/account',
            pageBuilder: (context, state) => fadeThroughPage(
              key: state.pageKey,
              child: const SellerAccountScreen(),
            ),
          ),
          GoRoute(
            path: '/seller/refunds',
            builder: (context, state) => const SellerRefundsScreen(),
          ),
          GoRoute(
            path: '/seller/notifications',
            builder: (context, state) => const NotificationsScreen(),
          ),
          GoRoute(
            path: '/seller/questions',
            builder: (context, state) =>
                SellerQuestionsScreen(initialTab: _tab(state)),
          ),
          GoRoute(
            path: '/seller/reviews',
            builder: (context, state) =>
                SellerReviewsScreen(initialTab: _tab(state)),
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
