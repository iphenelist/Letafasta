import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client.dart';

final authStateProvider = StreamProvider<AuthState>((ref) {
  return supabase.auth.onAuthStateChange;
});

final currentProfileProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  ref.watch(authStateProvider);
  final uid = supabase.auth.currentUser?.id;
  if (uid == null) return null;
  return supabase.from('profiles').select().eq('id', uid).maybeSingle();
});

class AuthRepository {
  Future<void> signIn({required String email, required String password}) async {
    await supabase.auth.signInWithPassword(email: email, password: password);
  }

  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
    required String role,
    String? phone,
  }) async {
    // Pass profile data as metadata — a DB trigger creates the profiles row
    // automatically on insert into auth.users, so this works even when
    // email confirmation is required (no active session yet).
    final res = await supabase.auth.signUp(
      email: email,
      password: password,
      data: {
        'full_name': fullName,
        'role': role,
        'phone': phone ?? '',
      },
    );
    if (res.user == null) return false;
    return res.session != null; // false = email confirmation required
  }

  Future<void> signOut() async => supabase.auth.signOut();
}

final authRepoProvider = Provider<AuthRepository>((_) => AuthRepository());
