import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/supabase/supabase_client.dart';

class DriverRepository {
  Timer? _locationTimer;

  Future<Map<String, dynamic>?> fetchMyDriver() async {
    final uid = supabase.auth.currentUser!.id;
    return supabase.from('drivers').select('*, vehicle_types(*)').eq('profile_id', uid).maybeSingle();
  }

  Future<void> upsertDriver(Map<String, dynamic> data) async {
    final uid = supabase.auth.currentUser!.id;
    await supabase.from('drivers').upsert({'profile_id': uid, ...data});
  }

  Future<List<Map<String, dynamic>>> fetchOpenJobs(int vehicleTypeId) async {
    return List<Map<String, dynamic>>.from(
      await supabase
          .from('orders')
          .select('*, shops(name, address, lat, lng), vehicle_types(*)')
          .eq('status', 'accepted')
          .eq('vehicle_type_id', vehicleTypeId)
          .order('created_at'),
    );
  }

  Future<Map<String, dynamic>?> fetchActiveOrder() async {
    final driver = await fetchMyDriver();
    if (driver == null) return null;
    return supabase
        .from('orders')
        .select('*, shops(*), profiles!customer_id(*), order_items(*)')
        .eq('driver_id', driver['id'] as String)
        .inFilter('status', ['driver_assigned', 'picked_up', 'on_the_way'])
        .maybeSingle();
  }

  Future<void> acceptJob(String orderId) async {
    final driver = await fetchMyDriver();
    await supabase.from('orders').update({
      'driver_id': driver!['id'],
      'status': 'driver_assigned',
    }).eq('id', orderId);
  }

  Future<void> updateStatus(String orderId, String status) async {
    await supabase.from('orders').update({'status': status}).eq('id', orderId);
  }

  Future<void> setOnline(String driverId, bool online) async {
    await supabase.from('drivers').update({'is_online': online}).eq('id', driverId);
  }

  void startLocationUpdates(String driverId) {
    _locationTimer?.cancel();
    _locationTimer = Timer.periodic(const Duration(seconds: 10), (_) async {
      try {
        final perm = await Geolocator.checkPermission();
        if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) return;
        final pos = await Geolocator.getCurrentPosition();
        await supabase.from('drivers').update({
          'lat': pos.latitude,
          'lng': pos.longitude,
          'location_updated_at': DateTime.now().toIso8601String(),
        }).eq('id', driverId);
      } catch (_) {}
    });
  }

  void stopLocationUpdates() {
    _locationTimer?.cancel();
    _locationTimer = null;
  }

  Future<List<Map<String, dynamic>>> fetchEarnings() async {
    final driver = await fetchMyDriver();
    if (driver == null) return [];
    final since = DateTime.now().subtract(const Duration(days: 7)).toIso8601String();
    return List<Map<String, dynamic>>.from(
      await supabase
          .from('orders')
          .select('delivery_fee, created_at')
          .eq('driver_id', driver['id'] as String)
          .eq('status', 'delivered')
          .gte('created_at', since)
          .order('created_at', ascending: false),
    );
  }

  void dispose() {
    stopLocationUpdates();
  }
}

final driverRepoProvider = Provider<DriverRepository>((_) => DriverRepository());

final myDriverProvider = FutureProvider.autoDispose<Map<String, dynamic>?>(
    (ref) => ref.read(driverRepoProvider).fetchMyDriver());
