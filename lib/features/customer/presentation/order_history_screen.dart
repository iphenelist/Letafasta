import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../data/customer_repository.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency.dart';

final _ordersProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>(
    (ref) => ref.read(customerRepoProvider).fetchOrders());

class OrderHistoryScreen extends ConsumerWidget {
  const OrderHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(_ordersProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('My orders')),
      body: ordersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (orders) {
          if (orders.isEmpty) {
            return const Center(child: Text('No orders yet.', style: TextStyle(color: AppColors.textSecondary)));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, i) {
              final o = orders[i];
              final shop = o['shops'] as Map<String, dynamic>?;
              final status = o['status'] as String;
              return Card(
                child: ListTile(
                  title: Text(shop?['name'] as String? ?? '–',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(
                    '${_statusLabel(status)} · ${formatTzs(o['total'] as num)}\n'
                    '${DateFormat('dd MMM yyyy, HH:mm').format(DateTime.parse(o['created_at'] as String))}',
                  ),
                  isThreeLine: true,
                  trailing: _StatusChip(status: status),
                  onTap: () => context.push('/customer/orders/${o['id']}/tracking'),
                ),
              );
            },
          );
        },
      ),
    );
  }

  static String _statusLabel(String s) => switch (s) {
        'placed' => 'Placed',
        'accepted' => 'Accepted',
        'driver_assigned' => 'Driver assigned',
        'picked_up' => 'Picked up',
        'on_the_way' => 'On the way',
        'delivered' => 'Delivered',
        'cancelled' => 'Cancelled',
        'rejected' => 'Rejected',
        _ => s,
      };
}

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'delivered' => AppColors.primary,
      'cancelled' || 'rejected' => AppColors.error,
      _ => AppColors.accent,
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
