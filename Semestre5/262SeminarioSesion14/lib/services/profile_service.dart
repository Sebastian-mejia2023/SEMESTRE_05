import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:track_app/models/profile.dart';

/// Calls to the profiles table in Supabase.
class ProfileService {
  final SupabaseClient _client = Supabase.instance.client;

  Future<void> createProfile(Profile profile) async {
    await _client.from('profiles').insert(profile.toMap());
  }

  Future<Profile> getMyProfile() async {
    final userId = _client.auth.currentUser!.id;
    final row = await _client
        .from('profiles')
        .select()
        .eq('id', userId)
        .single();
    return Profile.fromMap(row);
  }
}
