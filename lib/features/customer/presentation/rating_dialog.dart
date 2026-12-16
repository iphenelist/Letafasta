import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/customer_repository.dart';
import '../../../core/utils/snackbar.dart';

class RatingDialog extends ConsumerStatefulWidget {
  final Map<String, dynamic> order;
  const RatingDialog({super.key, required this.order});

  @override
  ConsumerState<RatingDialog> createState() => _RatingDialogState();
}

class _RatingDialogState extends ConsumerState<RatingDialog> {
  int _shopStars = 5;
  int _driverStars = 5;
  final _commentCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _loading = true);
    try {
      final repo = ref.read(customerRepoProvider);
      final orderId = widget.order['id'] as String;
      final shopId = widget.order['shop_id'] as String;
      final driverRow = widget.order['drivers'] as Map<String, dynamic>?;

      await repo.submitRating(
        orderId: orderId,
        targetType: 'shop',
        targetId: shopId,
        stars: _shopStars,
        comment: _commentCtrl.text.trim().isNotEmpty ? _commentCtrl.text.trim() : null,
      );

      if (driverRow != null) {
        await repo.submitRating(
          orderId: orderId,
          targetType: 'driver',
          targetId: driverRow['id'] as String,
          stars: _driverStars,
        );
      }

      if (mounted) {
        Navigator.pop(context);
        showSuccess(context, 'Thanks for your feedback!');
      }
    } catch (e) {
      if (mounted) showError(context, e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final driver = widget.order['drivers'] as Map<String, dynamic>?;
    return AlertDialog(
      title: const Text('Rate your experience'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Shop', style: TextStyle(fontWeight: FontWeight.w600)),
            _StarPicker(value: _shopStars, onChanged: (v) => setState(() => _shopStars = v)),
            if (driver != null) ...[
              const SizedBox(height: 12),
              const Text('Driver', style: TextStyle(fontWeight: FontWeight.w600)),
              _StarPicker(value: _driverStars, onChanged: (v) => setState(() => _driverStars = v)),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _commentCtrl,
              maxLines: 2,
              decoration: const InputDecoration(hintText: 'Comment (optional)'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Skip')),
        ElevatedButton(
          onPressed: _loading ? null : _submit,
          child: _loading
              ? const SizedBox.square(
                  dimension: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Text('Submit'),
        ),
      ],
    );
  }
}

class _StarPicker extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;
  const _StarPicker({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(
        5,
        (i) => IconButton(
          padding: const EdgeInsets.all(4),
          constraints: const BoxConstraints(),
          icon: Icon(
            i < value ? Icons.star : Icons.star_border,
            color: Colors.amber,
          ),
          onPressed: () => onChanged(i + 1),
        ),
      ),
    );
  }
}
