import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/shop_repository.dart';
import '../../../core/theme/app_theme.dart';

class ShopDashboardScreen extends ConsumerWidget {
  const ShopDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shopAsync = ref.watch(myShopProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard')),
      body: shopAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (shop) {
          if (shop == null) {
            return const Center(child: Text('Set up your shop profile first.'));
          }
          final isOpen = shop['is_open'] as bool;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Open/closed toggle
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(isOpen ? 'Shop is OPEN' : 'Shop is CLOSED',
                            style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: isOpen ? AppColors.primary : AppColors.textSecondary,
                                fontSize: 16)),
                      ),
                      Switch.adaptive(
                        value: isOpen,
                        activeColor: AppColors.primary,
                        onChanged: (v) async {
                          await ref.read(shopRepoProvider).setOpenStatus(shop['id'] as String, v);
                          ref.invalidate(myShopProvider);
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Rating
              Card(
                child: ListTile(
                  leading: const Icon(Icons.star, color: Colors.amber),
                  title: Text(
                      'Rating: ${(shop['rating_avg'] as num).toStringAsFixed(1)} / 5',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
