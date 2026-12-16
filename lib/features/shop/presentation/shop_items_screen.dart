import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../data/shop_repository.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency.dart';
import '../../../core/utils/snackbar.dart';

final _itemsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>(
    (ref) => ref.read(shopRepoProvider).fetchMyItems());

class ShopItemsScreen extends ConsumerWidget {
  const ShopItemsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemsAsync = ref.watch(_itemsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('My items')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showItemForm(context, ref, null),
        child: const Icon(Icons.add),
      ),
      body: itemsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (items) => items.isEmpty
            ? const Center(child: Text('No items yet. Add your first item.'))
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final item = items[i];
                  return Card(
                    child: ListTile(
                      leading: item['photo_url'] != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: CachedNetworkImage(
                                imageUrl: item['photo_url'] as String,
                                width: 56,
                                height: 56,
                                fit: BoxFit.cover,
                              ),
                            )
                          : const Icon(Icons.image_outlined, size: 40),
                      title: Text(item['name'] as String),
                      subtitle: Text(
                          '${formatTzs(item['price'] as num)} · Stock: ${item['stock']}'),
                      trailing: PopupMenuButton<String>(
                        onSelected: (action) async {
                          if (action == 'edit') {
                            _showItemForm(context, ref, item);
                          } else if (action == 'delete') {
                            await ref.read(shopRepoProvider).deleteItem(item['id'] as String);
                            ref.invalidate(_itemsProvider);
                          } else if (action == 'toggle') {
                            await ref.read(shopRepoProvider).upsertItem({
                              'id': item['id'],
                              'is_available': !(item['is_available'] as bool),
                            });
                            ref.invalidate(_itemsProvider);
                          }
                        },
                        itemBuilder: (_) => [
                          const PopupMenuItem(value: 'edit', child: Text('Edit')),
                          PopupMenuItem(
                              value: 'toggle',
                              child: Text((item['is_available'] as bool) ? 'Mark out of stock' : 'Mark available')),
                          const PopupMenuItem(value: 'delete', child: Text('Delete')),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }

  void _showItemForm(BuildContext context, WidgetRef ref, Map<String, dynamic>? existing) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _ItemFormSheet(existing: existing, onSaved: () => ref.invalidate(_itemsProvider)),
    );
  }
}

class _ItemFormSheet extends ConsumerStatefulWidget {
  final Map<String, dynamic>? existing;
  final VoidCallback onSaved;
  const _ItemFormSheet({this.existing, required this.onSaved});

  @override
  ConsumerState<_ItemFormSheet> createState() => _ItemFormSheetState();
}

class _ItemFormSheetState extends ConsumerState<_ItemFormSheet> {
  late final TextEditingController _name;
  late final TextEditingController _price;
  late final TextEditingController _stock;
  late final TextEditingController _desc;
  File? _photo;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.existing?['name'] as String? ?? '');
    _price = TextEditingController(text: widget.existing?['price']?.toString() ?? '');
    _stock = TextEditingController(text: widget.existing?['stock']?.toString() ?? '0');
    _desc = TextEditingController(text: widget.existing?['description'] as String? ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _stock.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(sheetCtx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(sheetCtx, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    final picker = ImagePicker();
    final file = await picker.pickImage(source: source, imageQuality: 70);
    if (file != null) setState(() => _photo = File(file.path));
  }

  Future<void> _save() async {
    if (_name.text.isEmpty || _price.text.isEmpty) return;
    setState(() => _loading = true);
    try {
      final repo = ref.read(shopRepoProvider);
      String? photoUrl = widget.existing?['photo_url'] as String?;
      if (_photo != null) {
        final shop = await repo.fetchMyShop();
        photoUrl = await repo.uploadItemPhoto(_photo!, shop!['id'] as String);
      }
      await repo.upsertItem({
        if (widget.existing != null) 'id': widget.existing!['id'],
        'name': _name.text.trim(),
        'price': double.tryParse(_price.text) ?? 0,
        'stock': int.tryParse(_stock.text) ?? 0,
        'description': _desc.text.trim().isNotEmpty ? _desc.text.trim() : null,
        if (photoUrl != null) 'photo_url': photoUrl,
      });
      widget.onSaved();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) showError(context, e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 16, right: 16, top: 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.existing == null ? 'Add item' : 'Edit item',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: _pickPhoto,
            child: Container(
              height: 120,
              decoration: BoxDecoration(
                color: AppColors.divider,
                borderRadius: BorderRadius.circular(12),
                image: _photo != null
                    ? DecorationImage(image: FileImage(_photo!), fit: BoxFit.cover)
                    : null,
              ),
              child: _photo == null
                  ? const Center(child: Icon(Icons.add_a_photo_outlined, size: 32, color: AppColors.textSecondary))
                  : null,
            ),
          ),
          const SizedBox(height: 12),
          TextField(controller: _name, decoration: const InputDecoration(labelText: 'Name')),
          const SizedBox(height: 8),
          TextField(controller: _price, decoration: const InputDecoration(labelText: 'Price (TZS)'), keyboardType: TextInputType.number),
          const SizedBox(height: 8),
          TextField(controller: _stock, decoration: const InputDecoration(labelText: 'Stock'), keyboardType: TextInputType.number),
          const SizedBox(height: 8),
          TextField(controller: _desc, decoration: const InputDecoration(labelText: 'Description (optional)'), maxLines: 2),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loading ? null : _save,
            child: _loading
                ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('Save'),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
