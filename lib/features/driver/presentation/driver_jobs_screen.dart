import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/driver_repository.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency.dart';
import '../../../core/utils/snackbar.dart';

final _openJobsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final driver = await ref.read(driverRepoProvider).fetchMyDriver();
  if (driver == null) return [];
  return ref.read(driverRepoProvider).fetchOpenJobs(driver['vehicle_type_id'] as int);
});

final _activeOrderProvider = FutureProvider.autoDispose<Map<String, dynamic>?>(
    (ref) => ref.read(driverRepoProvider).fetchActiveOrder());

class DriverJobsScreen extends ConsumerWidget {
  const DriverJobsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final driverAsync = ref.watch(myDriverProvider);
    final activeAsync = ref.watch(_activeOrderProvider);
    final jobsAsync = ref.watch(_openJobsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Jobs'),
        actions: [
          driverAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
            data: (driver) {
              if (driver == null) return const SizedBox.shrink();
              final online = driver['is_online'] as bool;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(online ? 'Online' : 'Offline',
                        style: TextStyle(color: online ? AppColors.primary : AppColors.textSecondary)),
                    Switch.adaptive(
                      value: online,
                      activeColor: AppColors.primary,
                      onChanged: (v) async {
                        await ref.read(driverRepoProvider).setOnline(driver['id'] as String, v);
                        if (v) {
                          ref.read(driverRepoProvider).startLocationUpdates(driver['id'] as String);
                        } else {
                          ref.read(driverRepoProvider).stopLocationUpdates();
                        }
                        ref.invalidate(myDriverProvider);
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: activeAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (active) {
          if (active != null) {
            return _ActiveOrderBanner(order: active);
          }
          return jobsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error: $e')),
            data: (jobs) => jobs.isEmpty
                ? const Center(child: Text('No open jobs matching your vehicle type.'))
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: jobs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) => _JobCard(job: jobs[i]),
                  ),
          );
        },
      ),
    );
  }
}

class _ActiveOrderBanner extends StatelessWidget {
  final Map<String, dynamic> order;
  const _ActiveOrderBanner({required this.order});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Active delivery', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              const SizedBox(height: 8),
              Text('Status: ${order['status']}', style: const TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => context.push('/driver/active/${order['id']}'),
                child: const Text('View & update'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _JobCard extends ConsumerWidget {
  final Map<String, dynamic> job;
  const _JobCard({required this.job});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = job['shops'] as Map<String, dynamic>?;
    final vehicle = job['vehicle_types'] as Map<String, dynamic>?;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(shop?['name'] as String? ?? '–', style: const TextStyle(fontWeight: FontWeight.w700)),
            if (shop?['address'] != null)
              Text('Pickup: ${shop!['address']}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            Text('Delivery: ${job['dropoff_address'] ?? '–'}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            Text('Fee: ${formatTzs(job['delivery_fee'] as num)}',
                style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)),
            if (vehicle != null)
              Text('Vehicle: ${vehicle['name']}', style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () async {
                try {
                  await ref.read(driverRepoProvider).acceptJob(job['id'] as String);
                  ref.invalidate(_openJobsProvider);
                  ref.invalidate(_activeOrderProvider);
                  if (context.mounted) context.push('/driver/active/${job['id']}');
                } catch (e) {
                  if (context.mounted) showError(context, e.toString());
                }
              },
              child: const Text('Accept job'),
            ),
          ],
        ),
      ),
    );
  }
}
