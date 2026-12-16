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

class ItemScreen extends ConsumerWidget {
  final String itemId;
  const ItemScreen({super.key, required this.itemId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemAsync = ref.watch(_itemProvider(itemId));
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: itemAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (item) {
          if (item == null) return const Center(child: Text('Item not found.'));
          final shop = item['shops'] as Map<String, dynamic>?;
          return Stack(
            children: [
              CustomScrollView(
                slivers: [
                  // Hero image with back button
                  SliverAppBar(
                    expandedHeight: 280,
                    pinned: true,
                    backgroundColor: Colors.white,
                    flexibleSpace: FlexibleSpaceBar(
                      background: item['photo_url'] != null
                          ? CachedNetworkImage(
                              imageUrl: item['photo_url'] as String,
                              fit: BoxFit.cover,
                              errorWidget: (_, __, ___) => _placeholder(),
                            )
                          : _placeholder(),
                    ),
                  ),

                  SliverToBoxAdapter(
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                      ),
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Name + price row
                          Text(item['name'] as String,
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.w800)),
                          const SizedBox(height: 6),
                          Text(formatTzs(item['price'] as num),
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  color: AppColors.primary, fontWeight: FontWeight.w700)),

                          // Stock badge
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withAlpha(20),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'In stock: ${item['stock']}',
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w600),
                            ),
                          ),

                          const SizedBox(height: 20),
                          const Divider(),

                          // Shop section
                          if (shop != null) ...[
                            const SizedBox(height: 8),
                            GestureDetector(
                              onTap: () => context.push('/customer/shop/${shop['id']}'),
                              child: Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withAlpha(15),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(Icons.store_rounded,
                                        color: AppColors.primary, size: 24),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(shop['name'] as String,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w700, fontSize: 15)),
                                        const Text('Tap to visit shop',
                                            style: TextStyle(
                                                fontSize: 12,
                                                color: AppColors.textSecondary)),
                                      ],
                                    ),
                                  ),
                                  const Icon(Icons.chevron_right,
                                      color: AppColors.textSecondary),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Rate shop
                            _RateShopRow(
                              shopId: shop['id'] as String,
                              shopName: shop['name'] as String,
                            ),
                            const Divider(),
                          ],

                          // Description
                          if ((item['description'] as String?)?.isNotEmpty == true) ...[
                            const SizedBox(height: 12),
                            Text('Description',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelLarge
                                    ?.copyWith(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 6),
                            Text(item['description'] as String,
                                style: const TextStyle(
                                    color: AppColors.textSecondary, height: 1.6, fontSize: 14)),
                          ],

                          // Bottom padding for FAB
                          const SizedBox(height: 90),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              // Floating Add to cart button
              Positioned(
                left: 16,
                right: 16,
                bottom: 24,
                child: SafeArea(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.add_shopping_cart_rounded),
                    label: const Text('Add to cart',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: () {
                      final cart = ref.read(cartProvider.notifier);
                      final shopId = shop?['id'] as String? ?? '';
                      final existingShopId = cart.shopId;
                      if (existingShopId != null && existingShopId != shopId) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content:
                                  Text('Clear cart first to add from a different shop.')),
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

  Widget _placeholder() => Container(
        color: AppColors.divider,
        child: const Center(
            child: Icon(Icons.image_outlined, size: 64, color: AppColors.textSecondary)));
}

// Inline star-tap row for rating
class _RateShopRow extends ConsumerStatefulWidget {
  final String shopId;
  final String shopName;
  const _RateShopRow({required this.shopId, required this.shopName});

  @override
  ConsumerState<_RateShopRow> createState() => _RateShopRowState();
}

class _RateShopRowState extends ConsumerState<_RateShopRow> {
  bool _submitted = false;

  Future<void> _submit(int stars) async {
    final commentCtrl = TextEditingController();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        title: Text('Rate ${widget.shopName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                5,
                (i) => Icon(
                  Icons.star_outline_rounded,
                  color: Colors.amber,
                  size: 32,
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: commentCtrl,
              decoration: const InputDecoration(
                  hintText: 'Leave a comment (optional)', border: OutlineInputBorder()),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dlgCtx, false),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(dlgCtx, true),
              child: const Text('Submit')),
        ],
      ),
    );
    if (confirm == true && mounted) {
      try {
        await ref.read(customerRepoProvider).submitRating(
              targetType: 'shop',
              targetId: widget.shopId,
              stars: stars,
              comment: commentCtrl.text.trim().isNotEmpty ? commentCtrl.text.trim() : null,
            );
        setState(() => _submitted = true);
        if (mounted) showSuccess(context, 'Thanks for your rating!');
      } catch (e) {
        if (mounted) showError(context, e.toString());
      }
    }
    commentCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          const Text('Rate this shop:',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
          const SizedBox(width: 8),
          if (_submitted)
            const Row(children: [
              Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 20),
              SizedBox(width: 4),
              Text('Rated!',
                  style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)),
            ])
          else
            Row(
              children: List.generate(
                5,
                (i) => GestureDetector(
                  onTap: () => _submit(i + 1),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: const Icon(
                      Icons.star_outline_rounded,
                      color: Colors.amber,
                      size: 28,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
