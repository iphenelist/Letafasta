import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../data/shop_repository.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/snackbar.dart';

const _categories = ['Food', 'Groceries', 'Electronics', 'Pharmacy', 'Fashion', 'Other'];

class ShopProfileScreen extends ConsumerStatefulWidget {
  const ShopProfileScreen({super.key});

  @override
  ConsumerState<ShopProfileScreen> createState() => _ShopProfileScreenState();
}

class _ShopProfileScreenState extends ConsumerState<ShopProfileScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  String _category = _categories.first;
  LatLng? _pin;
  File? _photo;
  bool _loading = false;
  bool _initialised = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final shop = await ref.read(shopRepoProvider).fetchMyShop();
    if (shop != null && mounted) {
      setState(() {
        _nameCtrl.text = shop['name'] as String? ?? '';
        _phoneCtrl.text = shop['phone'] as String? ?? '';
        _addressCtrl.text = shop['address'] as String? ?? '';
        _category = shop['category'] as String? ?? _categories.first;
        final lat = shop['lat'] as double?;
        final lng = shop['lng'] as double?;
        if (lat != null && lng != null) _pin = LatLng(lat, lng);
        _initialised = true;
      });
    } else {
      setState(() => _initialised = true);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_nameCtrl.text.isEmpty) return;
    setState(() => _loading = true);
    try {
      final repo = ref.read(shopRepoProvider);
      String? photoUrl;
      if (_photo != null) photoUrl = await repo.uploadShopPhoto(_photo!);
      await repo.upsertShop({
        'name': _nameCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim().isNotEmpty ? _phoneCtrl.text.trim() : null,
        'address': _addressCtrl.text.trim().isNotEmpty ? _addressCtrl.text.trim() : null,
        'category': _category,
        if (_pin != null) 'lat': _pin!.latitude,
        if (_pin != null) 'lng': _pin!.longitude,
        if (photoUrl != null) 'photo_url': photoUrl,
      });
      ref.invalidate(myShopProvider);
      if (mounted) showSuccess(context, 'Shop profile saved!');
    } catch (e) {
      if (mounted) showError(context, e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialised) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      appBar: AppBar(title: const Text('Shop profile')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Photo picker
            GestureDetector(
              onTap: () async {
                final f = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 70);
                if (f != null) setState(() => _photo = File(f.path));
              },
              child: Center(
                child: CircleAvatar(
                  radius: 48,
                  backgroundImage: _photo != null ? FileImage(_photo!) : null,
                  child: _photo == null ? const Icon(Icons.add_a_photo, size: 32) : null,
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Shop name')),
            const SizedBox(height: 8),
            TextField(controller: _phoneCtrl, decoration: const InputDecoration(labelText: 'Phone'), keyboardType: TextInputType.phone),
            const SizedBox(height: 8),
            TextField(controller: _addressCtrl, decoration: const InputDecoration(labelText: 'Address')),
            const SizedBox(height: 16),
            Text('Category', style: Theme.of(context).textTheme.labelLarge),
            DropdownButton<String>(
              value: _category,
              isExpanded: true,
              items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (v) => setState(() => _category = v!),
            ),
            const SizedBox(height: 16),
            Text('Shop location (tap map)', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                height: 200,
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: _pin ?? const LatLng(-6.792354, 39.208328),
                    initialZoom: 14,
                    onTap: (_, point) => setState(() => _pin = point),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.letafasta',
                    ),
                    if (_pin != null)
                      MarkerLayer(markers: [
                        Marker(
                          point: _pin!,
                          child: const Icon(Icons.store, color: AppColors.primary, size: 36),
                        ),
                      ]),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loading ? null : _save,
              child: _loading
                  ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Save profile'),
            ),
          ],
        ),
      ),
    );
  }
}
