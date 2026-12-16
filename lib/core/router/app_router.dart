import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/customer/presentation/customer_shell.dart';
import '../../features/customer/presentation/home_screen.dart';
import '../../features/customer/presentation/shop_screen.dart';
import '../../features/customer/presentation/item_screen.dart';
import '../../features/customer/presentation/cart_screen.dart';
import '../../features/customer/presentation/checkout_screen.dart';
import '../../features/customer/presentation/order_tracking_screen.dart';
import '../../features/customer/presentation/order_history_screen.dart';
import '../../features/shop/presentation/shop_shell.dart';
import '../../features/shop/presentation/shop_dashboard_screen.dart';
import '../../features/shop/presentation/shop_items_screen.dart';
import '../../features/shop/presentation/shop_orders_screen.dart';
import '../../features/shop/presentation/shop_sales_screen.dart';
import '../../features/shop/presentation/shop_profile_screen.dart';
import '../../features/driver/presentation/driver_shell.dart';
import '../../features/driver/presentation/driver_jobs_screen.dart';
import '../../features/driver/presentation/driver_active_screen.dart';
import '../../features/driver/presentation/driver_earnings_screen.dart';
import '../../features/driver/presentation/driver_profile_screen.dart';
import '../../features/customer/presentation/customer_profile_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

// Notifies GoRouter to re-run redirect after a short delay so any in-flight
// dialog/route animations have finished before we touch the navigator.
class _AuthNotifier extends ChangeNotifier {
  bool _disposed = false;

  _AuthNotifier(Ref ref) {
    ref.listen<AsyncValue<AuthState>>(authStateProvider, (_, next) {
      next.whenData((state) {
        if (state.event == AuthChangeEvent.signedOut ||
            state.event == AuthChangeEvent.signedIn) {
          Future.delayed(const Duration(milliseconds: 400), () {
            if (!_disposed) notifyListeners();
          });
        }
      });
    });
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final authNotifier = _AuthNotifier(ref);
  final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    refreshListenable: authNotifier,
    initialLocation: '/splash',
    redirect: (context, state) {
      final loc = state.matchedLocation;
      // Splash handles its own navigation — never redirect away from it
      if (loc == '/splash') return null;

      final session = Supabase.instance.client.auth.currentSession;
      final isAuth = session != null;
      final isLoginPath = loc.startsWith('/login') ||
          loc.startsWith('/register');

      if (!isAuth && !isLoginPath) return '/login';
      if (isAuth && isLoginPath) return _roleHome(ref);
      return null;
    },
    routes: [
      // ── Auth ──────────────────────────────────────────
      GoRoute(path: '/splash',   builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/login',    builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterScreen()),

      // ── Customer shell ────────────────────────────────
      StatefulShellRoute.indexedStack(
        builder: (_, __, shell) => CustomerShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/customer',
              builder: (_, __) => const CustomerHomeScreen(),
              routes: [
                GoRoute(path: 'shop/:shopId', builder: (_, s) => ShopScreen(shopId: s.pathParameters['shopId']!)),
                GoRoute(path: 'item/:itemId', builder: (_, s) => ItemScreen(itemId: s.pathParameters['itemId']!)),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/customer/cart', builder: (_, __) => const CartScreen()),
            GoRoute(path: '/customer/checkout', builder: (_, __) => const CheckoutScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/customer/orders',
              builder: (_, __) => const OrderHistoryScreen(),
              routes: [
                GoRoute(
                  path: ':orderId/tracking',
                  builder: (_, s) => OrderTrackingScreen(orderId: s.pathParameters['orderId']!),
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/customer/notifications', builder: (_, __) => const NotificationsScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/customer/profile', builder: (_, __) => const CustomerProfileScreen()),
          ]),
        ],
      ),

      // ── Shop shell ────────────────────────────────────
      StatefulShellRoute.indexedStack(
        builder: (_, __, shell) => ShopShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/shop', builder: (_, __) => const ShopDashboardScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/shop/orders', builder: (_, __) => const ShopOrdersScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/shop/items', builder: (_, __) => const ShopItemsScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/shop/sales', builder: (_, __) => const ShopSalesScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/shop/profile', builder: (_, __) => const ShopProfileScreen()),
          ]),
        ],
      ),

      // ── Driver shell ──────────────────────────────────
      StatefulShellRoute.indexedStack(
        builder: (_, __, shell) => DriverShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/driver', builder: (_, __) => const DriverJobsScreen()),
            GoRoute(
              path: '/driver/active/:orderId',
              builder: (_, s) => DriverActiveScreen(orderId: s.pathParameters['orderId']!),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/driver/earnings', builder: (_, __) => const DriverEarningsScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/driver/profile', builder: (_, __) => const DriverProfileScreen()),
          ]),
        ],
      ),
    ],
  );
  ref.onDispose(() {
    authNotifier.dispose();
    router.dispose();
  });
  return router;
});

String _roleHome(Ref ref) {
  final profile = ref.read(currentProfileProvider).value;
  switch (profile?['role'] as String?) {
    case 'shop':   return '/shop';
    case 'driver': return '/driver';
    default:       return '/customer';
  }
}
