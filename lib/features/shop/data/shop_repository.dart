import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_client.dart';

class ShopRepository {
  Future<Map<String, dynamic>?> fetchMyShop() async {
    final uid = supabase.auth.currentUser!.id;
    return supabase.from('shops').select().eq('owner_id', uid).maybeSingle();
  }

  Future<Map<String, dynamic>> upsertShop(Map<String, dynamic> data) async {
    final uid = supabase.auth.currentUser!.id;
    return supabase.from('shops').upsert({'owner_id': uid, ...data}).select().single();
  }

  Future<String?> uploadShopPhoto(File file) async {
    final uid = supabase.auth.currentUser!.id;
    final path = 'shops/$uid/${DateTime.now().millisecondsSinceEpoch}.jpg';
    await supabase.storage.from('shop-photos').upload(path, file);
    return supabase.storage.from('shop-photos').getPublicUrl(path);
  }

  Future<List<Map<String, dynamic>>> fetchMyItems() async {
    final shop = await fetchMyShop();
    if (shop == null) return [];
    return List<Map<String, dynamic>>.from(
      await supabase.from('items').select().eq('shop_id', shop['id'] as String).order('created_at', ascending: false),
    );
  }

  Future<void> upsertItem(Map<String, dynamic> data) async {
    final shop = await fetchMyShop();
    if (shop == null) throw Exception('Set up your shop profile before adding items.');
    await supabase.from('items').upsert({'shop_id': shop['id'], ...data});
  }

  Future<void> deleteItem(String itemId) async {
    await supabase.from('items').delete().eq('id', itemId);
  }

  Future<String?> uploadItemPhoto(File file, String shopId) async {
    final path = 'items/$shopId/${DateTime.now().millisecondsSinceEpoch}.jpg';
    await supabase.storage.from('item-photos').upload(path, file);
    return supabase.storage.from('item-photos').getPublicUrl(path);
  }

  Future<List<Map<String, dynamic>>> fetchShopOrders() async {
    final shop = await fetchMyShop();
    if (shop == null) return [];
    return List<Map<String, dynamic>>.from(
      await supabase
          .from('orders')
          .select('*, profiles!customer_id(full_name), order_items(*), vehicle_types(*)')
          .eq('shop_id', shop['id'] as String)
          .order('created_at', ascending: false),
    );
  }

  Future<void> updateOrderStatus(String orderId, String status) async {
    await supabase.from('orders').update({'status': status}).eq('id', orderId);
  }

  Future<List<Map<String, dynamic>>> fetchAvailableDrivers(int vehicleTypeId) async {
    return List<Map<String, dynamic>>.from(
      await supabase
          .from('drivers')
          .select('*, profiles(full_name, phone)')
          .eq('vehicle_type_id', vehicleTypeId)
          .eq('is_online', true),
    );
  }

  Future<void> assignDriver(String orderId, String driverId) async {
    await supabase
        .from('orders')
        .update({'driver_id': driverId, 'status': 'driver_assigned'})
        .eq('id', orderId);
  }

  Future<List<Map<String, dynamic>>> fetchSalesData() async {
    final shop = await fetchMyShop();
    if (shop == null) return [];
    final since = DateTime.now().subtract(const Duration(days: 7)).toIso8601String();
    return List<Map<String, dynamic>>.from(
      await supabase
          .from('orders')
          .select('total, created_at')
          .eq('shop_id', shop['id'] as String)
          .eq('status', 'delivered')
          .gte('created_at', since)
          .order('created_at'),
    );
  }

  Future<void> setOpenStatus(String shopId, bool isOpen) async {
    await supabase.from('shops').update({'is_open': isOpen}).eq('id', shopId);
  }
}

final shopRepoProvider = Provider<ShopRepository>((_) => ShopRepository());

final myShopProvider = FutureProvider.autoDispose<Map<String, dynamic>?>(
    (ref) => ref.read(shopRepoProvider).fetchMyShop());
