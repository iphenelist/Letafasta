import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/customer_repository.dart';
import '../domain/cart_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency.dart';
import '../../../core/utils/snackbar.dart';

final _itemProvider = FutureProvider.autoDispose.family<Map<String, dynamic>?, String>(
    (ref, id) => ref.read(customerRepoProvider).fetchItem(id));

Future<void> _showRateDialog(
  BuildContext context,
  WidgetRef ref, {
  required String shopId,
  required String shopName,
}) async {
  int selected = 0;
  final commentCtrl = TextEditingController();

  await showDialog<void>(
    context: context,
    builder: (dlgCtx) => StatefulBuilder(
      builder: (_, setState) => AlertDialog(
        title: Text('Rate $shopName'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (i) => IconButton(
                icon: Icon(
                  i < selected ? Icons.star : Icons.star_border,
                  color: Colors.amber,
                  size: 32,
                ),
                onPressed: () => setState(() => selected = i + 1),
              )),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: commentCtrl,
              decoration: const InputDecoration(hintText: 'Comment (optional)'),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dlgCtx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: selected == 0 ? null : () async {
              Navigator.pop(dlgCtx);
              try {
                await ref.read(customerRepoProvider).submitRating(
                  targetType: 'shop',
                  targetId: shopId,
                  stars: selected,
                  comment: commentCtrl.text.trim().isNotEmpty ? commentCtrl.text.trim() : null,
                );
                if (context.mounted) showSuccess(context, 'Thanks for your rating!');
              } catch (e) {
                if (context.mounted) showError(context, e.toString());
              }
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    ),
  );
  commentCtrl.dispose();
}

class ItemScreen extends ConsumerWidget {
  final String itemId;
  const ItemScreen({super.key, required this.itemId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemAsync = ref.watch(_itemProvider(itemId));
    return Scaffold(
      appBar: AppBar(title: const Text('Item details')),
      body: itemAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (item) {
          if (item == null) return const Center(child: Text('Item not found.'));
          final shop = item['shops'] as Map<String, dynamic>?;
          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (item['photo_url'] != null)
                        CachedNetworkImage(
                          imageUrl: item['photo_url'] as String,
                          height: 240,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        )
                      else
                        Container(
                          height: 240,
                          color: AppColors.divider,
                          child: const Center(
                            child: Icon(Icons.image_outlined, size: 64, color: AppColors.textSecondary),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item['name'] as String,
                                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.w700)),
                            const SizedBox(height: 8),
                            Text(formatTzs(item['price'] as num),
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                    color: AppColors.primary, fontWeight: FontWeight.w600)),
                            if (shop != null) ...[
                              const SizedBox(height: 12),
                              const Divider(),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.store_outlined, size: 18, color: AppColors.primary),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () => context.push('/customer/shop/${shop['id']}'),
                                      child: Text(
                                        shop['name'] as String,
                                        style: const TextStyle(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.w600,
                                          decoration: TextDecoration.underline,
                                        ),
                                      ),
                                    ),
                                  ),
                                  TextButton.icon(
                                    icon: const Icon(Icons.star_outline, size: 18),
                                    label: const Text('Rate shop'),
                                    onPressed: () => _showRateDialog(
                                      context, ref,
                                      shopId: shop['id'] as String,
                                      shopName: shop['name'] as String,
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(),
                            ],
                            if ((item['description'] as String?)?.isNotEmpty == true) ...[
                              const SizedBox(height: 16),
                              Text(item['description'] as String,
                                  style: const TextStyle(color: AppColors.textSecondary, height: 1.5)),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.add_shopping_cart),
                    label: const Text('Add to cart'),
                    onPressed: () {
                      final cart = ref.read(cartProvider.notifier);
                      final shopId = shop?['id'] as String? ?? '';
                      final existingShopId = cart.shopId;
                      if (existingShopId != null && existingShopId != shopId) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Clear cart first to add from a different shop.')),
                        );
                        return;
                      }
                      cart.addItem(CartItem(
                        itemId: item['id'] as String,
                        shopId: shopId,
                        name: item['name'] as String,
                        price: (item['price'] as num).toDouble(),
                      ));
                      showSuccess(context, 'Added to cart');
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
