import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/driver_repository.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency.dart';
import '../../../core/utils/snackbar.dart';

final _activeOrderDetailProvider =
    FutureProvider.autoDispose.family<Map<String, dynamic>?, String>((ref, id) async {
  final res = await ref.read(driverRepoProvider).fetchActiveOrder();
  return res;
});

class DriverActiveScreen extends ConsumerWidget {
  final String orderId;
  const DriverActiveScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderAsync = ref.watch(_activeOrderDetailProvider(orderId));

    return Scaffold(
      appBar: AppBar(title: const Text('Active delivery')),
      body: orderAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (order) {
          if (order == null) {
            return const Center(child: Text('No active order found.'));
          }
          final status = order['status'] as String;
          final shop = order['shops'] as Map<String, dynamic>?;
          final items = order['order_items'] as List?;

          String? nextStatus;
          String? nextLabel;
          if (status == 'driver_assigned') { nextStatus = 'picked_up'; nextLabel = 'Confirm pickup'; }
          else if (status == 'picked_up') { nextStatus = 'on_the_way'; nextLabel = 'On the way'; }
          else if (status == 'on_the_way') { nextStatus = 'delivered'; nextLabel = 'Mark delivered'; }

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _StatusChip(status: status),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Pickup', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textSecondary, fontSize: 12)),
                        Text(shop?['name'] as String? ?? '–', style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text(shop?['address'] as String? ?? '–', style: const TextStyle(color: AppColors.textSecondary)),
                        const Divider(height: 20),
                        const Text('Dropoff', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textSecondary, fontSize: 12)),
                        Text(order['dropoff_address'] as String? ?? '–', style: const TextStyle(fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (items != null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Items', style: TextStyle(fontWeight: FontWeight.w700)),
                          ...items.map((it) => Text('• ${it['name']} × ${it['quantity']}')),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                Text('Delivery fee: ${formatTzs(order['delivery_fee'] as num)}',
                    style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary, fontSize: 16)),
                const Spacer(),
                if (nextStatus != null)
                  ElevatedButton(
                    onPressed: () async {
                      try {
                        await ref.read(driverRepoProvider).updateStatus(orderId, nextStatus!);
                        if (nextStatus == 'delivered') {
                          ref.read(driverRepoProvider).stopLocationUpdates();
                          if (context.mounted) context.go('/driver');
                        } else {
                          ref.invalidate(_activeOrderDetailProvider(orderId));
                        }
                      } catch (e) {
                        if (context.mounted) showError(context, e.toString());
                      }
                    },
                    child: Text(nextLabel!),
                  ),
              ],
            ),
          );
        },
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
      'driver_assigned' => Colors.blue,
      'picked_up' => AppColors.accent,
      'on_the_way' => AppColors.primary,
      'delivered' => Colors.teal,
      _ => AppColors.textSecondary,
    };
    final label = switch (status) {
      'driver_assigned' => 'Head to shop',
      'picked_up' => 'Picked up',
      'on_the_way' => 'On the way',
      'delivered' => 'Delivered',
      _ => status,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: color.withAlpha(25), borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700)),
    );
  }
}
