import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../domain/cart_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CustomerShell extends ConsumerWidget {
  final StatefulNavigationShell shell;
  const CustomerShell({super.key, required this.shell});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartCount = ref.watch(cartProvider).fold<int>(0, (s, e) => s + e.quantity);
    return Scaffold(
      body: shell,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: shell.currentIndex,
        onTap: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
        items: [
          const BottomNavigationBarItem(icon: Icon(Icons.home_outlined), label: 'Home'),
          BottomNavigationBarItem(
            icon: Badge(
              isLabelVisible: cartCount > 0,
              label: Text('$cartCount'),
              child: const Icon(Icons.shopping_cart_outlined),
            ),
            label: 'Cart',
          ),
          const BottomNavigationBarItem(icon: Icon(Icons.receipt_long_outlined), label: 'Orders'),
          const BottomNavigationBarItem(icon: Icon(Icons.notifications_outlined), label: 'Alerts'),
          const BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: 'Profile'),
        ],
      ),
    );
  }
}
