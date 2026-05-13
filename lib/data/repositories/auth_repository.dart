import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import '../local/app_database.dart';

class AuthRepository {
  final sb.SupabaseClient _client;
  final AppDatabase _db;

  AuthRepository(this._client, this._db);

  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
    required String role,
    String? alsCenterId,
  }) async {
    await _client.auth.signUp(
      email: email,
      password: password,
      data: {
        'full_name': fullName,
        'role': role,
        if (alsCenterId != null) 'als_center_id': alsCenterId,
      },
    );
  }

  Future<void> signUpCenterAdmin({
    required String email,
    required String password,
    required String fullName,
    required String centerName,
    required String centerLocation,
  }) async {
    // 1. Sign up the user
    final authResponse = await _client.auth.signUp(
      email: email,
      password: password,
      data: {
        'full_name': fullName,
        'role': 'center_admin',
      },
    );

    if (authResponse.user != null) {
      // 2. Create the ALS Center record in 'pending' status
      await _client.from('als_centers').insert({
        'name': centerName,
        'location': centerLocation,
        'status': 'pending',
        'admin_id': authResponse.user!.id,
      });
    }
  }

  Future<void> signIn(String email, String password) async {
    await _client.auth.signInWithPassword(email: email, password: password);
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  sb.User? get currentUser => _client.auth.currentUser;
}
