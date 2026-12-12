import 'package:supabase_flutter/supabase_flutter.dart';

/// Calls to Supabase Auth: accounts and sessions.
class AuthService {
  final SupabaseClient _client = Supabase.instance.client;

  Future<String> signUp(String email, String password) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
    );
    return response.user!.id;
  }

  Future<void> signIn(String email, String password) async {
    await _client.auth.signInWithPassword(email: email, password: password);
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  bool isLoggedIn() {
    return _client.auth.currentSession != null;
  }
}
