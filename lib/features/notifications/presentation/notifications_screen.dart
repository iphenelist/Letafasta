import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/supabase/supabase_client.dart';
import '../../../core/theme/app_theme.dart';

final _notificationsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final uid = supabase.auth.currentUser!.id;
  return List<Map<String, dynamic>>.from(
    await supabase
        .from('notifications')
        .select()
        .eq('user_id', uid)
        .order('created_at', ascending: false)
        .limit(50),
  );
});

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifsAsync = ref.watch(_notificationsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          TextButton(
            onPressed: () async {
              final uid = supabase.auth.currentUser!.id;
              await supabase.from('notifications').update({'is_read': true}).eq('user_id', uid);
              ref.invalidate(_notificationsProvider);
            },
            child: const Text('Mark all read'),
          ),
        ],
      ),
      body: notifsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (notifs) {
          if (notifs.isEmpty) {
            return const Center(child: Text('No notifications yet.', style: TextStyle(color: AppColors.textSecondary)));
          }
          return ListView.separated(
            itemCount: notifs.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final n = notifs[i];
              final isRead = n['is_read'] as bool;
              return ListTile(
                tileColor: isRead ? null : AppColors.primary.withAlpha(10),
                leading: CircleAvatar(
                  backgroundColor: AppColors.primary.withAlpha(20),
                  child: const Icon(Icons.notifications_outlined, color: AppColors.primary),
                ),
                title: Text(n['title'] as String,
                    style: TextStyle(
                        fontWeight: isRead ? FontWeight.normal : FontWeight.w700)),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(n['body'] as String),
                    Text(
                      DateFormat('dd MMM, HH:mm').format(DateTime.parse(n['created_at'] as String)),
                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                    ),
                  ],
                ),
                isThreeLine: true,
                onTap: () async {
                  if (!isRead) {
                    await supabase.from('notifications').update({'is_read': true}).eq('id', n['id']);
                    ref.invalidate(_notificationsProvider);
                  }
                },
              );
            },
          );
        },
      ),
    );
  }
}
