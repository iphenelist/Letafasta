import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_client.dart';

class CustomerRepository {
  Future<List<Map<String, dynamic>>> fetchShops({String? category, String? query}) async {
    var q = supabase.from('shops').select('*, items(count)').eq('is_open', true);
    if (category != null && category.isNotEmpty) q = q.eq('category', category);
    if (query != null && query.isNotEmpty) q = q.ilike('name', '%$query%');
    return List<Map<String, dynamic>>.from(await q.order('rating_avg', ascending: false));
  }

  Future<List<Map<String, dynamic>>> fetchAllItems({String? category, String? query}) async {
    var q = supabase
        .from('items')
        .select('*, shops!inner(id, name, is_open, category)')
        .eq('is_available', true)
        .eq('shops.is_open', true);
    if (category != null && category.isNotEmpty) q = q.eq('shops.category', category);
    if (query != null && query.isNotEmpty) q = q.ilike('name', '%$query%');
    return List<Map<String, dynamic>>.from(await q.order('created_at', ascending: false));
  }

  Future<Map<String, dynamic>?> fetchShop(String shopId) async {
    return supabase.from('shops').select().eq('id', shopId).maybeSingle();
  }

  Future<List<Map<String, dynamic>>> fetchShopItems(String shopId) async {
    return List<Map<String, dynamic>>.from(
      await supabase.from('items').select().eq('shop_id', shopId).eq('is_available', true),
    );
  }

  Future<Map<String, dynamic>?> fetchItem(String itemId) async {
    return supabase.from('items').select('*, shops(*)').eq('id', itemId).maybeSingle();
  }

  Future<List<Map<String, dynamic>>> fetchVehicleTypes() async {
    return List<Map<String, dynamic>>.from(
      await supabase.from('vehicle_types').select().order('id'),
    );
  }

  Future<String> placeOrder({
    required String shopId,
    required int vehicleTypeId,
    required List<Map<String, dynamic>> items,
    required double subtotal,
    required double deliveryFee,
    required double pickupLat,
    required double pickupLng,
    required String pickupAddress,
    required double dropoffLat,
    required double dropoffLng,
    required String dropoffAddress,
    String? notes,
  }) async {
    final total = subtotal + deliveryFee;
    final uid = supabase.auth.currentUser!.id;
    final order = await supabase.from('orders').insert({
      'customer_id': uid,
      'shop_id': shopId,
      'vehicle_type_id': vehicleTypeId,
      'subtotal': subtotal,
      'delivery_fee': deliveryFee,
      'total': total,
      'pickup_lat': pickupLat,
      'pickup_lng': pickupLng,
      'pickup_address': pickupAddress,
      'dropoff_lat': dropoffLat,
      'dropoff_lng': dropoffLng,
      'dropoff_address': dropoffAddress,
      'notes': notes,
    }).select().single();

    final orderId = order['id'] as String;
    await supabase.from('order_items').insert(
      items.map((e) => {
        'order_id': orderId,
        'item_id': e['id'],
        'name': e['name'],
        'price': e['price'],
        'quantity': e['quantity'],
        'subtotal': (e['price'] as num) * (e['quantity'] as int),
      }).toList(),
    );
    return orderId;
  }

  Future<List<Map<String, dynamic>>> fetchOrders() async {
    final uid = supabase.auth.currentUser!.id;
    return List<Map<String, dynamic>>.from(
      await supabase
          .from('orders')
          .select('*, shops(name, photo_url), order_items(*)')
          .eq('customer_id', uid)
          .order('created_at', ascending: false),
    );
  }

  Future<Map<String, dynamic>?> fetchOrder(String orderId) async {
    return supabase
        .from('orders')
        .select('*, shops(*), drivers(*, profiles(*)), order_items(*), vehicle_types(*)')
        .eq('id', orderId)
        .maybeSingle();
  }

  Future<void> cancelOrder(String orderId) async {
    await supabase
        .from('orders')
        .update({'status': 'cancelled'})
        .eq('id', orderId);
  }

  Future<bool> hasRated({required String orderId, required String targetType}) async {
    final uid = supabase.auth.currentUser!.id;
    final row = await supabase
        .from('ratings')
        .select()
        .eq('order_id', orderId)
        .eq('rater_id', uid)
        .eq('target_type', targetType)
        .maybeSingle();
    return row != null;
  }

  Future<void> submitRating({
    String? orderId,
    required String targetType,
    required String targetId,
    required int stars,
    String? comment,
  }) async {
    final uid = supabase.auth.currentUser!.id;
    await supabase.from('ratings').insert({
      if (orderId != null) 'order_id': orderId,
      'rater_id': uid,
      'target_type': targetType,
      'target_id': targetId,
      'stars': stars,
      'comment': comment,
    });
  }
}

final customerRepoProvider = Provider<CustomerRepository>((_) => CustomerRepository());
