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
import 'fade_through_page.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/individual/home',
    redirect: (context, state) {
      // Init tamamlanmadan yönlendirme yapma — mevcut sayfada kal.
      final asyncInit = ref.read(authInitProvider);
      if (!asyncInit.hasValue) return null;

      final user = ref.read(authProvider);
      final isLoggedIn = user != null;
      final loc = state.matchedLocation;
      final isAuthRoute =
          loc == '/login' || loc == '/register' || loc == '/forgot-password';
      final isPublicRoute =
          loc == '/individual/home' ||
          loc == '/individual/products' ||
          loc.startsWith('/individual/products/');

      if (!isLoggedIn && !isAuthRoute && !isPublicRoute) return '/login';
      if (isLoggedIn && isAuthRoute) return '/individual/home';
      return null;
    },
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
