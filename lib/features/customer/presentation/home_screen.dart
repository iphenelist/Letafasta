import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';

import '../data/customer_repository.dart';
import '../domain/cart_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency.dart';
import '../../../core/utils/snackbar.dart';

final _searchProvider = StateProvider<String>((_) => '');
final _categoryProvider = StateProvider<String?>((_) => null);

final _itemsFeedProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  final search = ref.watch(_searchProvider);
  final category = ref.watch(_categoryProvider);
  return ref.read(customerRepoProvider).fetchAllItems(query: search, category: category);
});

const _categories = ['Food', 'Groceries', 'Electronics', 'Pharmacy', 'Fashion', 'Other'];

class CustomerHomeScreen extends ConsumerWidget {
  const CustomerHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemsAsync = ref.watch(_itemsFeedProvider);
    final selectedCategory = ref.watch(_categoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Letafasta',
            style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary)),
      ),
      body: CustomScrollView(
        slivers: [
          // Search bar
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Search items…',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (v) => ref.read(_searchProvider.notifier).state = v,
              ),
            ),
          ),
          // Category chips
          SliverToBoxAdapter(
            child: SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                children: [
                  _CategoryChip(
                    label: 'All',
                    selected: selectedCategory == null,
                    onTap: () => ref.read(_categoryProvider.notifier).state = null,
                  ),
                  for (final c in _categories)
                    _CategoryChip(
                      label: c,
                      selected: selectedCategory == c,
                      onTap: () => ref.read(_categoryProvider.notifier).state =
                          selectedCategory == c ? null : c,
                    ),
                ],
              ),
            ),
          ),
          // Items grid
          itemsAsync.when(
            loading: () => SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverGrid.count(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.75,
                children: List.generate(6, (_) => const _ItemCardSkeleton()),
              ),
            ),
            error: (e, _) => SliverFillRemaining(
              child: Center(
                  child: Text('Could not load items.\n$e', textAlign: TextAlign.center)),
            ),
            data: (items) => items.isEmpty
                ? const SliverFillRemaining(
                    child: Center(child: Text('No items available right now.')),
                  )
                : SliverPadding(
                    padding: const EdgeInsets.all(16),
                    sliver: SliverGrid.count(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.75,
                      children: [
                        for (final item in items) _ItemCard(item: item),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _CategoryChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: AppColors.primary.withAlpha(30),
        checkmarkColor: AppColors.primary,
      ),
    );
  }
}

class _ItemCard extends ConsumerWidget {
  final Map<String, dynamic> item;
  const _ItemCard({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = item['shops'] as Map<String, dynamic>?;
    return GestureDetector(
      onTap: () => context.push('/customer/item/${item['id']}'),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Photo
            Expanded(
              child: item['photo_url'] != null
                  ? CachedNetworkImage(
                      imageUrl: item['photo_url'] as String,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      errorWidget: (_, __, ___) => const _PhotoPlaceholder(),
                    )
                  : const _PhotoPlaceholder(),
            ),
            // Info
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['name'] as String,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    formatTzs(item['price'] as num),
                    style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13),
                  ),
                  if (shop != null) ...[
                    const SizedBox(height: 2),
                    Row(children: [
                      const Icon(Icons.store_outlined, size: 11, color: AppColors.textSecondary),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          shop['name'] as String,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                        ),
                      ),
                    ]),
                  ],
                ],
              ),
            ),
            // Add to cart
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 10),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.add_shopping_cart_rounded, size: 16),
                  label: const Text('Add to cart',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    final cart = ref.read(cartProvider.notifier);
                    final shopId = shop?['id'] as String? ?? '';
                    final existingShopId = cart.shopId;
                    if (existingShopId != null && existingShopId != shopId) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Clear cart first to add from a different shop.')),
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
        ),
      ),
    );
  }
}

class _PhotoPlaceholder extends StatelessWidget {
  const _PhotoPlaceholder();
  @override
  Widget build(BuildContext context) => Container(
      color: AppColors.divider,
      child: const Center(
          child: Icon(Icons.image_outlined, size: 40, color: AppColors.textSecondary)));
}

class _ItemCardSkeleton extends StatelessWidget {
  const _ItemCardSkeleton();
  @override
  Widget build(BuildContext context) => Shimmer.fromColors(
      baseColor: AppColors.divider,
      highlightColor: Colors.white,
      child: const Card(child: SizedBox.expand()));
}
