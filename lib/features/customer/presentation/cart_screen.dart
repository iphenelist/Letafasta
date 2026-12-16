import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../domain/cart_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final notifier = ref.read(cartProvider.notifier);

    if (cart.isEmpty) {
      return const Scaffold(
        body: Center(child: Text('Your cart is empty.', style: TextStyle(color: AppColors.textSecondary))),
      );
    }

    final subtotal = notifier.subtotal;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cart'),
        actions: [
          TextButton(onPressed: notifier.clear, child: const Text('Clear')),
        ],
      ),
      body: ListView(
        children: [
          for (final item in cart)
            ListTile(
              title: Text(item.name),
              subtitle: Text(formatTzs(item.price)),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: () => notifier.updateQuantity(item.itemId, item.quantity - 1),
                  ),
                  Text('${item.quantity}', style: const TextStyle(fontWeight: FontWeight.w600)),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline, color: AppColors.primary),
                    onPressed: () => notifier.updateQuantity(item.itemId, item.quantity + 1),
                  ),
                ],
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Subtotal', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                  Text(formatTzs(subtotal),
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.primary)),
                ],
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => context.push('/customer/checkout'),
                child: const Text('Proceed to checkout'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
