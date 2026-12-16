import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../data/shop_repository.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency.dart';

final _salesProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>(
    (ref) => ref.read(shopRepoProvider).fetchSalesData());

class ShopSalesScreen extends ConsumerWidget {
  const ShopSalesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final salesAsync = ref.watch(_salesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Sales summary')),
      body: salesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (sales) {
          final today = DateTime.now();
          final todayTotal = sales
              .where((s) => _sameDay(DateTime.parse(s['created_at'] as String), today))
              .fold<double>(0, (sum, s) => sum + (s['total'] as num).toDouble());
          final weekTotal = sales.fold<double>(0, (sum, s) => sum + (s['total'] as num).toDouble());

          // Build 7-day bar data
          final Map<int, double> byDay = {};
          for (var i = 0; i < 7; i++) {
            final d = today.subtract(Duration(days: 6 - i));
            byDay[i] = sales
                .where((s) => _sameDay(DateTime.parse(s['created_at'] as String), d))
                .fold<double>(0, (sum, s) => sum + (s['total'] as num).toDouble());
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _StatCard(label: "Today's sales", value: formatTzs(todayTotal)),
              const SizedBox(height: 8),
              _StatCard(label: '7-day sales', value: formatTzs(weekTotal)),
              const SizedBox(height: 24),
              Text('Last 7 days', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 12),
              SizedBox(
                height: 200,
                child: BarChart(BarChartData(
                  barGroups: [
                    for (final e in byDay.entries)
                      BarChartGroupData(x: e.key, barRods: [
                        BarChartRodData(toY: e.value, color: AppColors.primary, width: 20, borderRadius: BorderRadius.circular(4)),
                      ]),
                  ],
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (v, _) {
                          final d = today.subtract(Duration(days: 6 - v.toInt()));
                          return Text(DateFormat('E').format(d),
                              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary));
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  gridData: const FlGridData(show: false),
                )),
              ),
            ],
          );
        },
      ),
    );
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  const _StatCard({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 4),
            Text(value,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.primary)),
          ],
        ),
      ),
    );
  }
}
