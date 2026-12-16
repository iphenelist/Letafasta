import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../data/customer_repository.dart';
import '../domain/cart_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency.dart';
import '../../../core/utils/snackbar.dart';

final _vehicleTypesProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>(
    (ref) => ref.read(customerRepoProvider).fetchVehicleTypes());

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  LatLng? _dropoff;
  Map<String, dynamic>? _vehicle;
  bool _loading = false;
  final _notesCtrl = TextEditingController();

  LatLng? _shopLatLng;

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<LatLng?> _currentLocation() async {
    final perm = await Geolocator.requestPermission();
    if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) return null;
    final pos = await Geolocator.getCurrentPosition();
    return LatLng(pos.latitude, pos.longitude);
  }

  double _deliveryFee() {
    if (_vehicle == null || _dropoff == null || _shopLatLng == null) return 0;
    final base = (_vehicle!['base_rate'] as num).toDouble();
    final perKm = (_vehicle!['per_km_rate'] as num).toDouble();
    const dist = Distance();
    final km = dist(_shopLatLng!, _dropoff!) / 1000;
    return base + perKm * km;
  }

  Future<void> _placeOrder() async {
    final cartNotifier = ref.read(cartProvider.notifier);
    final cartItems = ref.read(cartProvider);
    if (_dropoff == null || _vehicle == null) {
      showError(context, 'Please select a delivery location and vehicle type.');
      return;
    }
    setState(() => _loading = true);
    try {
      final shopLoc = await ref.read(customerRepoProvider).fetchShop(cartNotifier.shopId!);
      final orderId = await ref.read(customerRepoProvider).placeOrder(
            shopId: cartNotifier.shopId!,
            vehicleTypeId: _vehicle!['id'] as int,
            items: cartItems.map((e) => e.toMap()).toList(),
            subtotal: cartNotifier.subtotal,
            deliveryFee: _deliveryFee(),
            pickupLat: (shopLoc?['lat'] as num?)?.toDouble() ?? 0,
            pickupLng: (shopLoc?['lng'] as num?)?.toDouble() ?? 0,
            pickupAddress: shopLoc?['address'] as String? ?? '',
            dropoffLat: _dropoff!.latitude,
            dropoffLng: _dropoff!.longitude,
            dropoffAddress: 'Dropped pin',
            notes: _notesCtrl.text.trim().isNotEmpty ? _notesCtrl.text.trim() : null,
          );
      cartNotifier.clear();
      if (mounted) {
        showSuccess(context, 'Order placed!');
        context.go('/customer/orders/$orderId/tracking');
      }
    } catch (e) {
      if (mounted) showError(context, e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartNotifier = ref.read(cartProvider.notifier);
    final vehiclesAsync = ref.watch(_vehicleTypesProvider);
    final subtotal = cartNotifier.subtotal;
    final fee = _deliveryFee();

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Map to drop pin
            Text('Drop delivery pin', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                height: 220,
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: const LatLng(-6.792354, 39.208328),
                    initialZoom: 13,
                    onTap: (_, point) => setState(() => _dropoff = point),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.letafasta',
                    ),
                    if (_dropoff != null)
                      MarkerLayer(markers: [
                        Marker(
                          point: _dropoff!,
                          child: const Icon(Icons.location_pin, color: AppColors.accent, size: 36),
                        ),
                      ]),
                  ],
                ),
              ),
            ),
            if (_dropoff == null)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text('Tap on the map to set your delivery location.',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              ),
            const SizedBox(height: 20),

            // Vehicle type
            Text('Vehicle type', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            vehiclesAsync.when(
              loading: () => const CircularProgressIndicator(),
              error: (e, _) => Text('Error: $e'),
              data: (vehicles) => Column(
                children: [
                  for (final v in vehicles)
                    RadioListTile<String>(
                      value: v['id'].toString(),
                      groupValue: _vehicle?['id'].toString(),
                      onChanged: (_) => setState(() => _vehicle = v),
                      title: Text(v['name'] as String),
                      subtitle: Text(
                          'Up to ${v['max_load_kg']} kg · Base ${formatTzs(v['base_rate'])} + ${formatTzs(v['per_km_rate'])}/km'),
                      contentPadding: EdgeInsets.zero,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Notes
            Text('Notes (optional)', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            TextField(
              controller: _notesCtrl,
              maxLines: 2,
              decoration: const InputDecoration(hintText: 'Any special instructions?'),
            ),
            const SizedBox(height: 24),

            // Summary
            _SummaryRow(label: 'Subtotal', value: formatTzs(subtotal)),
            _SummaryRow(label: 'Delivery fee', value: fee > 0 ? formatTzs(fee) : 'Select vehicle & pin'),
            const Divider(),
            _SummaryRow(
              label: 'Total',
              value: fee > 0 ? formatTzs(subtotal + fee) : '–',
              bold: true,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loading ? null : _placeOrder,
              child: _loading
                  ? const SizedBox.square(
                      dimension: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Place order'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  const _SummaryRow({required this.label, required this.value, this.bold = false});

  @override
  Widget build(BuildContext context) {
    final style = bold
        ? const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)
        : const TextStyle(fontSize: 15);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(label, style: style), Text(value, style: style.copyWith(color: AppColors.primary))],
      ),
    );
  }
}
