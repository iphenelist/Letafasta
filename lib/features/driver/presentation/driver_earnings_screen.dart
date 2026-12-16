import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../data/driver_repository.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency.dart';

final _earningsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>(
    (ref) => ref.read(driverRepoProvider).fetchEarnings());

class DriverEarningsScreen extends ConsumerWidget {
  const DriverEarningsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final earningsAsync = ref.watch(_earningsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Earnings')),
      body: earningsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (rows) {
          final today = DateTime.now();
          final todayTotal = rows
              .where((r) {
                final d = DateTime.parse(r['created_at'] as String);
                return d.year == today.year && d.month == today.month && d.day == today.day;
              })
              .fold<double>(0, (sum, r) => sum + (r['delivery_fee'] as num).toDouble());
          final weekTotal = rows.fold<double>(0, (sum, r) => sum + (r['delivery_fee'] as num).toDouble());

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(children: [
                Expanded(child: _StatCard(label: "Today", value: formatTzs(todayTotal))),
                const SizedBox(width: 12),
                Expanded(child: _StatCard(label: "This week", value: formatTzs(weekTotal))),
              ]),
              const SizedBox(height: 20),
              const Text('Deliveries', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              const SizedBox(height: 8),
              if (rows.isEmpty)
                const Center(child: Padding(
                  padding: EdgeInsets.only(top: 24),
                  child: Text('No deliveries yet.', style: TextStyle(color: AppColors.textSecondary)),
                )),
              for (final r in rows)
                ListTile(
                  title: Text(formatTzs(r['delivery_fee'] as num)),
                  subtitle: Text(DateFormat('dd MMM yyyy, HH:mm').format(DateTime.parse(r['created_at'] as String))),
                  leading: const Icon(Icons.delivery_dining_outlined, color: AppColors.primary),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  const _StatCard({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            const SizedBox(height: 4),
            Text(value,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.primary)),
          ]),
        ),
      );
}
