import 'package:supabase_flutter/supabase_flutter.dart';

class AdminService {
  final SupabaseClient _client = Supabase.instance.client;

  Future<List<Map<String, dynamic>>> fetchPlayers() async {
    final data = await _client
        .from('profiles')
        .select()
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(data);
  }

  Future<void> blockPlayer(String playerId) async {
    await _client.rpc(
      'admin_set_player_blocked',
      params: {
        'p_player_id': playerId,
        'p_blocked': true,
      },
    );
  }

  Future<void> unblockPlayer(String playerId) async {
    await _client.rpc(
      'admin_set_player_blocked',
      params: {
        'p_player_id': playerId,
        'p_blocked': false,
      },
    );
  }

  Future<Map<String, dynamic>> fetchStats() async {
    final data = await _client.rpc('get_admin_stats') as List<dynamic>;
    return data.first as Map<String, dynamic>;
  }

  Future<void> promoteToAdmin(String playerId) async {
    await _client.rpc(
      'admin_set_player_role',
      params: {
        'p_player_id': playerId,
        'p_role': 'admin',
      },
    );
  }

  Future<void> removeAdmin(String playerId) async {
    await _client.rpc(
      'admin_set_player_role',
      params: {
        'p_player_id': playerId,
        'p_role': 'player',
      },
    );
  }
}
