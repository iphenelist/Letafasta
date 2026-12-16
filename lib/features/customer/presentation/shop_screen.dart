import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/customer_repository.dart';
import '../domain/cart_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency.dart';
import '../../../core/utils/snackbar.dart';

class ShopScreen extends ConsumerWidget {
  final String shopId;
  const ShopScreen({super.key, required this.shopId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemsAsync = ref.watch(
      FutureProvider.autoDispose.family<List<Map<String, dynamic>>, String>(
        (r, id) => r.read(customerRepoProvider).fetchShopItems(id),
      )(shopId),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Shop')),
      body: itemsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (items) => ListView(
          children: [
            // items list
            for (final item in items)
              ListTile(
                leading: item['photo_url'] != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: CachedNetworkImage(
                          imageUrl: item['photo_url'] as String,
                          width: 60,
                          height: 60,
                          fit: BoxFit.cover,
                        ),
                      )
                    : const Icon(Icons.fastfood_outlined, size: 40),
                title: Text(item['name'] as String, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(formatTzs(item['price'] as num)),
                trailing: IconButton(
                  icon: const Icon(Icons.add_circle_outline, color: AppColors.primary),
                  onPressed: () {
                    final cart = ref.read(cartProvider.notifier);
                    final existingShopId = cart.shopId;
                    if (existingShopId != null && existingShopId != shopId) {
                      showDialog(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: const Text('Start new cart?'),
                          content: const Text(
                              'Your cart has items from another shop. Clear it to add from this shop?'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                            ElevatedButton(
                              onPressed: () {
                                cart.clear();
                                cart.addItem(CartItem(
                                  itemId: item['id'] as String,
                                  shopId: shopId,
                                  name: item['name'] as String,
                                  price: (item['price'] as num).toDouble(),
                                ));
                                Navigator.pop(context);
                                showSuccess(context, 'Added to cart');
                              },
                              child: const Text('Clear & add'),
                            ),
                          ],
                        ),
                      );
                    } else {
                      cart.addItem(CartItem(
                        itemId: item['id'] as String,
                        shopId: shopId,
                        name: item['name'] as String,
                        price: (item['price'] as num).toDouble(),
                      ));
                      showSuccess(context, 'Added to cart');
                    }
                  },
                ),
                onTap: () => context.push('/customer/item/${item['id']}'),
              ),
          ],
        ),
      ),
    );
  }
}
