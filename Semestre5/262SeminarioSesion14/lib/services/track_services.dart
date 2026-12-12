import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:track_app/models/track.dart';

/// Calls to the tracks table in Supabase.
class TrackService {
  final SupabaseClient _client = Supabase.instance.client;

  Future<List<Track>> getTracks() async {
    final userId = _client.auth.currentUser!.id;
    final rows = await _client.from('tracks').select().eq('user_id', userId);
    return rows.map(Track.fromMap).toList();
  }

  Future<Track> createTrack(Track track) async {
    final data = track.toMap();
    data['user_id'] = _client.auth.currentUser!.id;
    final row = await _client.from('tracks').insert(data).select().single();
    return Track.fromMap(row);
  }

  Future<void> deleteTrack(String id) async {
    await _client.from('tracks').delete().eq('id', id);
  }
}
