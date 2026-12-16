import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class ShopShell extends StatelessWidget {
  final StatefulNavigationShell shell;
  const ShopShell({super.key, required this.shell});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: shell.currentIndex,
        onTap: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard_outlined), label: 'Dashboard'),
          BottomNavigationBarItem(icon: Icon(Icons.receipt_long_outlined), label: 'Orders'),
          BottomNavigationBarItem(icon: Icon(Icons.inventory_2_outlined), label: 'Items'),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart_outlined), label: 'Sales'),
          BottomNavigationBarItem(icon: Icon(Icons.store_outlined), label: 'Profile'),
        ],
      ),
    );
  }
}
