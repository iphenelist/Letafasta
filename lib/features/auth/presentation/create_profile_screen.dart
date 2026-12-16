import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/auth_repository.dart';
import '../../../core/utils/snackbar.dart';

class CreateProfileScreen extends ConsumerStatefulWidget {
  const CreateProfileScreen({super.key});

  @override
  ConsumerState<CreateProfileScreen> createState() => _CreateProfileScreenState();
}

class _CreateProfileScreenState extends ConsumerState<CreateProfileScreen> {
  final _nameCtrl = TextEditingController();
  String _role = 'customer';
  bool _loading = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      showError(context, 'Please enter your name.');
      return;
    }
    setState(() => _loading = true);
    try {
      await ref.read(authRepoProvider).createProfile(fullName: name, role: _role);
      if (!mounted) return;
      switch (_role) {
        case 'shop':   context.go('/shop');   break;
        case 'driver': context.go('/driver'); break;
        default:       context.go('/customer');
      }
    } catch (e) {
      if (mounted) showError(context, e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create profile')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Full name', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(hintText: 'Your full name'),
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 24),
            Text('I am a…', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            for (final r in [
              ('customer', 'Customer', Icons.shopping_bag_outlined),
              ('shop', 'Shop / Supplier', Icons.store_outlined),
              ('driver', 'Driver', Icons.delivery_dining_outlined),
            ])
              RadioListTile<String>(
                value: r.$1,
                groupValue: _role,
                onChanged: (v) => setState(() => _role = v!),
                title: Row(children: [
                  Icon(r.$3, size: 20),
                  const SizedBox(width: 8),
                  Text(r.$2),
                ]),
                contentPadding: EdgeInsets.zero,
              ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loading ? null : _save,
              child: _loading
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Continue'),
            ),
          ],
        ),
      ),
    );
  }
}
