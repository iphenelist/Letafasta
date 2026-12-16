import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/driver_repository.dart';
import '../../auth/data/auth_repository.dart';
import '../../../core/supabase/supabase_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/snackbar.dart';

final _vehicleTypesProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>(
    (_) async => List<Map<String, dynamic>>.from(
        await supabase.from('vehicle_types').select().order('id')));

class DriverProfileScreen extends ConsumerStatefulWidget {
  const DriverProfileScreen({super.key});

  @override
  ConsumerState<DriverProfileScreen> createState() => _DriverProfileScreenState();
}

class _DriverProfileScreenState extends ConsumerState<DriverProfileScreen> {
  final _plateCtrl = TextEditingController();
  int? _vehicleTypeId;
  bool _loading = false;
  bool _initialised = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final driver = await ref.read(driverRepoProvider).fetchMyDriver();
    if (driver != null && mounted) {
      setState(() {
        _plateCtrl.text = driver['plate'] as String? ?? '';
        _vehicleTypeId = driver['vehicle_type_id'] as int?;
        _initialised = true;
      });
    } else {
      setState(() => _initialised = true);
    }
  }

  @override
  void dispose() {
    _plateCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_plateCtrl.text.isEmpty || _vehicleTypeId == null) {
      showError(context, 'Please fill in all fields.');
      return;
    }
    setState(() => _loading = true);
    try {
      await ref.read(driverRepoProvider).upsertDriver({
        'vehicle_type_id': _vehicleTypeId,
        'plate': _plateCtrl.text.trim().toUpperCase(),
      });
      ref.invalidate(myDriverProvider);
      if (mounted) showSuccess(context, 'Profile saved!');
    } catch (e) {
      if (mounted) showError(context, e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialised) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final vehiclesAsync = ref.watch(_vehicleTypesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Driver profile')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Vehicle type', style: Theme.of(context).textTheme.labelLarge),
            vehiclesAsync.when(
              loading: () => const CircularProgressIndicator(),
              error: (e, _) => Text('Error: $e'),
              data: (vehicles) => DropdownButton<int>(
                value: _vehicleTypeId,
                isExpanded: true,
                hint: const Text('Select vehicle type'),
                items: vehicles
                    .map((v) => DropdownMenuItem<int>(
                        value: v['id'] as int, child: Text(v['name'] as String)))
                    .toList(),
                onChanged: (v) => setState(() => _vehicleTypeId = v),
              ),
            ),
            const SizedBox(height: 16),
            Text('Number plate', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            TextField(
              controller: _plateCtrl,
              decoration: const InputDecoration(hintText: 'e.g. T123ABC'),
              textCapitalization: TextCapitalization.characters,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loading ? null : _save,
              child: _loading
                  ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Save'),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () async {
                await supabase.auth.signOut();
              },
              child: const Text('Sign out', style: TextStyle(color: AppColors.error)),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.delete_forever_outlined, color: Colors.red),
              label: const Text('Delete account', style: TextStyle(color: Colors.red)),
              style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.red)),
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (dlgCtx) => AlertDialog(
                    title: const Text('Delete account?'),
                    content: const Text(
                      'Your personal information will be removed immediately. '
                      'Your delivery history is retained for legal and audit purposes. '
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
                if (confirm == true && mounted) {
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
