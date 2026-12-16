import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';

import '../data/customer_repository.dart';
import '../../../core/theme/app_theme.dart';

final _searchProvider = StateProvider<String>((_) => '');
final _categoryProvider = StateProvider<String?>((_) => null);

final _shopsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  final search = ref.watch(_searchProvider);
  final category = ref.watch(_categoryProvider);
  return ref.read(customerRepoProvider).fetchShops(query: search, category: category);
});

const _categories = ['Food', 'Groceries', 'Electronics', 'Pharmacy', 'Fashion', 'Other'];

class CustomerHomeScreen extends ConsumerWidget {
  const CustomerHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shopsAsync = ref.watch(_shopsProvider);
    final selectedCategory = ref.watch(_categoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Letafasta', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary)),
        actions: [
          IconButton(icon: const Icon(Icons.search), onPressed: () {}),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          // Search bar
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Search shops or items…',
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
          // Shops grid
          shopsAsync.when(
            loading: () => SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverGrid.count(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.85,
                children: List.generate(6, (_) => const _ShopCardSkeleton()),
              ),
            ),
            error: (e, _) => SliverFillRemaining(
              child: Center(child: Text('Could not load shops.\n$e', textAlign: TextAlign.center)),
            ),
            data: (shops) => shops.isEmpty
                ? const SliverFillRemaining(
                    child: Center(child: Text('No shops available right now.')),
                  )
                : SliverPadding(
                    padding: const EdgeInsets.all(16),
                    sliver: SliverGrid.count(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.85,
                      children: [
                        for (final shop in shops)
                          _ShopCard(shop: shop),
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

class _ShopCard extends StatelessWidget {
  final Map<String, dynamic> shop;
  const _ShopCard({required this.shop});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/customer/shop/${shop['id']}'),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: shop['photo_url'] != null
                  ? CachedNetworkImage(
                      imageUrl: shop['photo_url'] as String,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      errorWidget: (_, __, ___) => const _PhotoPlaceholder(),
                    )
                  : const _PhotoPlaceholder(),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(shop['name'] as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Row(children: [
                    const Icon(Icons.star, size: 13, color: Colors.amber),
                    const SizedBox(width: 2),
                    Text(
                      (shop['rating_avg'] as num).toStringAsFixed(1),
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ]),
                ],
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
      child: const Center(child: Icon(Icons.store, size: 40, color: AppColors.textSecondary)));
}

class _ShopCardSkeleton extends StatelessWidget {
  const _ShopCardSkeleton();
  @override
  Widget build(BuildContext context) => Shimmer.fromColors(
      baseColor: AppColors.divider,
      highlightColor: Colors.white,
      child: const Card(child: SizedBox.expand()));
}
