import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client.dart';

// ── providers ────────────────────────────────────────────────

final authStateProvider = StreamProvider<AuthState>((ref) {
  return supabase.auth.onAuthStateChange;
});

final currentProfileProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  ref.watch(authStateProvider);
  final uid = supabase.auth.currentUser?.id;
  if (uid == null) return null;
  final row = await supabase.from('profiles').select().eq('id', uid).maybeSingle();
  return row;
});

// ── repository ────────────────────────────────────────────────

class AuthRepository {
  Future<void> signInWithPhone(String phone) async {
    await supabase.auth.signInWithOtp(phone: phone);
  }

  Future<void> verifyOtp({required String phone, required String token}) async {
    await supabase.auth.verifyOTP(phone: phone, token: token, type: OtpType.sms);
  }

  Future<void> createProfile({
    required String fullName,
    required String role,
    String? phone,
  }) async {
    final uid = supabase.auth.currentUser!.id;
    await supabase.from('profiles').upsert({
      'id': uid,
      'full_name': fullName,
      'role': role,
      'phone': phone,
    });
  }

  Future<void> signOut() async => supabase.auth.signOut();
}

final authRepoProvider = Provider<AuthRepository>((_) => AuthRepository());
