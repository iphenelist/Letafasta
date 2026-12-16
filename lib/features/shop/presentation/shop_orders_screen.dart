import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/shop_repository.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency.dart';
import '../../../core/utils/snackbar.dart';

final _shopOrdersProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>(
    (ref) => ref.read(shopRepoProvider).fetchShopOrders());

class ShopOrdersScreen extends ConsumerWidget {
  const ShopOrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(_shopOrdersProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Incoming orders')),
      body: ordersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (orders) => orders.isEmpty
            ? const Center(child: Text('No orders yet.'))
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: orders.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) => _OrderTile(order: orders[i]),
              ),
      ),
    );
  }
}

class _OrderTile extends ConsumerWidget {
  final Map<String, dynamic> order;
  const _OrderTile({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = order['status'] as String;
    final customer = order['profiles'] as Map<String, dynamic>?;
    final items = order['order_items'] as List?;
    final vehicle = order['vehicle_types'] as Map<String, dynamic>?;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                child: Text(customer?['full_name'] as String? ?? 'Customer',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
              _StatusChip(status: status),
            ]),
            if (vehicle != null)
              Text('Vehicle: ${vehicle['name']}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            if (items != null)
              ...items.map((item) => Text(
                  '• ${item['name']} × ${item['quantity']}',
                  style: const TextStyle(fontSize: 13))),
            const SizedBox(height: 8),
            Text(formatTzs(order['total'] as num),
                style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.primary)),
            const SizedBox(height: 8),
            if (status == 'placed')
              Row(children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      await ref.read(shopRepoProvider).updateOrderStatus(order['id'] as String, 'accepted');
                      ref.invalidate(_shopOrdersProvider);
                    },
                    child: const Text('Accept'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
                    onPressed: () async {
                      await ref.read(shopRepoProvider).updateOrderStatus(order['id'] as String, 'rejected');
                      ref.invalidate(_shopOrdersProvider);
                    },
                    child: const Text('Reject'),
                  ),
                ),
              ]),
            if (status == 'accepted')
              ElevatedButton(
                onPressed: () => _showDriverPicker(context, ref, order),
                child: const Text('Assign driver'),
              ),
          ],
        ),
      ),
    );
  }

  void _showDriverPicker(BuildContext context, WidgetRef ref, Map<String, dynamic> order) async {
    final vehicle = order['vehicle_types'] as Map<String, dynamic>?;
    if (vehicle == null) return;
    final drivers = await ref.read(shopRepoProvider).fetchAvailableDrivers(vehicle['id'] as int);
    if (!context.mounted) return;
    if (drivers.isEmpty) {
      showError(context, 'No available drivers for ${vehicle['name']} right now.');
      return;
    }
    showModalBottomSheet(
      context: context,
      builder: (_) => ListView(
        shrinkWrap: true,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text('Select driver', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          ),
          for (final d in drivers)
            Builder(builder: (ctx) {
              final profiles = d['profiles'] as Map<String, dynamic>?;
              final name = profiles?['full_name'] as String? ?? '–';
              final phone = profiles?['phone'] as String? ?? '';
              return ListTile(
                title: Text(name),
                subtitle: Text('$phone · Plate: ${d['plate']}'),
                onTap: () async {
                  await ref.read(shopRepoProvider).assignDriver(order['id'] as String, d['id'] as String);
                  ref.invalidate(_shopOrdersProvider);
                  Navigator.pop(ctx);
                },
              );
            }),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'placed' => Colors.blue,
      'accepted' => AppColors.accent,
      'driver_assigned' => Colors.purple,
      'picked_up' || 'on_the_way' => AppColors.primary,
      'delivered' => Colors.teal,
      'cancelled' || 'rejected' => AppColors.error,
      _ => AppColors.textSecondary,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withAlpha(25),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withAlpha(80)),
      ),
      child: Text(status, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}
