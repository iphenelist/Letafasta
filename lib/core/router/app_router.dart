import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/otp_screen.dart';
import '../../features/auth/presentation/create_profile_screen.dart';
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
import '../../features/notifications/presentation/notifications_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);

  ref.watch(authStateProvider);
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/login',
    redirect: (context, state) {
      final session = Supabase.instance.client.auth.currentSession;
      final isAuth = session != null;
      final isLoginPath = state.matchedLocation.startsWith('/login') ||
          state.matchedLocation.startsWith('/otp') ||
          state.matchedLocation.startsWith('/create-profile');

      if (!isAuth && !isLoginPath) return '/login';
      if (isAuth && isLoginPath && !state.matchedLocation.startsWith('/create-profile')) {
        return _roleHome(ref);
      }
      return null;
    },
    routes: [
      // ── Auth ──────────────────────────────────────────
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/otp', builder: (_, state) {
        final phone = state.extra as String;
        return OtpScreen(phone: phone);
      }),
      GoRoute(path: '/create-profile', builder: (_, __) => const CreateProfileScreen()),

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
});

String _roleHome(Ref ref) {
  final profile = ref.read(currentProfileProvider).value;
  if (profile == null) return '/create-profile';
  switch (profile['role'] as String?) {
    case 'shop':   return '/shop';
    case 'driver': return '/driver';
    default:       return '/customer';
  }
}
