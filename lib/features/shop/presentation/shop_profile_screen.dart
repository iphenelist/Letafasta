import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../data/shop_repository.dart';
import '../../auth/data/auth_repository.dart';
import '../../../core/supabase/supabase_client.dart';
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

  String _initials(String name) {
    if (name.isEmpty || name == '—') return '?';
    final parts = name.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return parts[0][0].toUpperCase();
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need to sign in again.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dlgCtx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dlgCtx, true),
            child: const Text('Log out', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ref.read(authRepoProvider).signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialised) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final profileAsync = ref.watch(currentProfileProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Shop profile')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // User account header
            profileAsync.whenData((profile) {
              final name = profile?['full_name'] as String? ?? '—';
              final email = ref.watch(authStateProvider).value?.session?.user.email ?? '—';
              final initials = _initials(name);
              return Column(
                children: [
                  Center(
                    child: CircleAvatar(
                      radius: 36,
                      backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                      child: Text(initials,
                          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.primary)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(child: Text(name, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                  Center(child: Text(email, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary))),
                  const Divider(height: 24),
                ],
              );
            }).value ?? const SizedBox.shrink(),
            Text('Shop details', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 12),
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
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Log out', style: TextStyle(color: Colors.red)),
              onTap: _logout,
            ),
            ListTile(
              leading: const Icon(Icons.delete_forever_outlined, color: Colors.red),
              title: const Text('Delete account', style: TextStyle(color: Colors.red)),
              onTap: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (dlgCtx) => AlertDialog(
                    title: const Text('Delete account?'),
                    content: const Text(
                      'Your personal information will be removed immediately. '
                      'Your shop, items, and order history are retained for legal and audit purposes. '
                      'This cannot be undone.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dlgCtx, false),
                        child: const Text('Cancel'),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                        onPressed: () => Navigator.pop(dlgCtx, true),
                        child: const Text('Delete', style: TextStyle(color: Colors.white)),
                      ),
                    ],
                  ),
                );
                if (confirm == true) {
                  try {
                    await supabase.rpc('delete_my_account');
                    await ref.read(authRepoProvider).signOut();
                  } catch (e) {
                    if (mounted) showError(context, e.toString());
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
