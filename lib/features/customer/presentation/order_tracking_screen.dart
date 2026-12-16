import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/customer_repository.dart';
import '../../../core/supabase/supabase_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency.dart';
import 'rating_dialog.dart';

final _orderProvider = FutureProvider.autoDispose.family<Map<String, dynamic>?, String>(
    (ref, id) => ref.read(customerRepoProvider).fetchOrder(id));

class OrderTrackingScreen extends ConsumerStatefulWidget {
  final String orderId;
  const OrderTrackingScreen({super.key, required this.orderId});

  @override
  ConsumerState<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends ConsumerState<OrderTrackingScreen> {
  LatLng? _driverPos;
  RealtimeChannel? _orderChannel;
  RealtimeChannel? _driverChannel;

  @override
  void initState() {
    super.initState();
    _subscribeRealtime();
  }

  void _subscribeRealtime() {
    _orderChannel = supabase
        .channel('order-${widget.orderId}')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'orders',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'id', value: widget.orderId),
          callback: (_) => ref.invalidate(_orderProvider(widget.orderId)),
        )
        .subscribe();
  }

  void _subscribeDriverLocation(String driverId) {
    _driverChannel?.unsubscribe();
    _driverChannel = supabase
        .channel('driver-$driverId')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'drivers',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'id', value: driverId),
          callback: (payload) {
            final data = payload.newRecord;
            final lat = data['lat'] as double?;
            final lng = data['lng'] as double?;
            if (lat != null && lng != null) {
              setState(() => _driverPos = LatLng(lat, lng));
            }
          },
        )
        .subscribe();
  }

  @override
  void dispose() {
    _orderChannel?.unsubscribe();
    _driverChannel?.unsubscribe();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final orderAsync = ref.watch(_orderProvider(widget.orderId));

    return Scaffold(
      appBar: AppBar(title: const Text('Track order')),
      body: orderAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (order) {
          if (order == null) return const Center(child: Text('Order not found.'));
          final status = order['status'] as String;
          final driver = order['drivers'] as Map<String, dynamic>?;
          if (driver != null) _subscribeDriverLocation(driver['id'] as String);

          final dropoffLat = (order['dropoff_lat'] as num?)?.toDouble() ?? 0;
          final dropoffLng = (order['dropoff_lng'] as num?)?.toDouble() ?? 0;
          final center = _driverPos ?? LatLng(dropoffLat, dropoffLng);

          return Column(
            children: [
              // Status pill
              _StatusBar(status: status),
              // Map
              Expanded(
                child: FlutterMap(
                  options: MapOptions(initialCenter: center, initialZoom: 14),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.letafasta',
                    ),
                    MarkerLayer(markers: [
                      Marker(
                        point: LatLng(dropoffLat, dropoffLng),
                        child: const Icon(Icons.location_pin, color: AppColors.primary, size: 36),
                      ),
                      if (_driverPos != null)
                        Marker(
                          point: _driverPos!,
                          child: const Icon(Icons.delivery_dining, color: AppColors.accent, size: 36),
                        ),
                    ]),
                  ],
                ),
              ),
              // Order summary + actions
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total: ${formatTzs(order['total'] as num)}',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    if (driver != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Builder(builder: (context) {
                          final profiles = driver['profiles'] as Map<String, dynamic>?;
                          final name = profiles?['full_name'] as String? ?? '–';
                          return Text('Driver: $name',
                              style: const TextStyle(color: AppColors.textSecondary));
                        }),
                      ),
                    const SizedBox(height: 12),
                    if (['placed', 'accepted', 'driver_assigned'].contains(status))
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
                        onPressed: () async {
                          await ref.read(customerRepoProvider).cancelOrder(widget.orderId);
                          ref.invalidate(_orderProvider(widget.orderId));
                        },
                        child: const Text('Cancel order'),
                      ),
                    if (status == 'delivered')
                      ElevatedButton(
                        onPressed: () => showDialog(
                          context: context,
                          builder: (_) => RatingDialog(order: order),
                        ),
                        child: const Text('Rate shop & driver'),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StatusBar extends StatelessWidget {
  final String status;
  const _StatusBar({required this.status});

  static const _labels = {
    'placed': 'Order placed',
    'accepted': 'Accepted by shop',
    'driver_assigned': 'Driver assigned',
    'picked_up': 'Order picked up',
    'on_the_way': 'On the way',
    'delivered': 'Delivered',
    'cancelled': 'Cancelled',
    'rejected': 'Rejected',
  };

  @override
  Widget build(BuildContext context) {
    final label = _labels[status] ?? status;
    final color = switch (status) {
      'delivered' => AppColors.primary,
      'cancelled' || 'rejected' => AppColors.error,
      _ => AppColors.accent,
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12),
      color: color.withAlpha(20),
      child: Center(
        child: Text(label,
            style: TextStyle(fontWeight: FontWeight.w700, color: color, fontSize: 15)),
      ),
    );
  }
}
