import 'package:supabase_flutter/supabase_flutter.dart';

import '../game/game_balance_settings.dart';

class AdminGameService {
  final SupabaseClient _client = Supabase.instance.client;

  Future<GameBalanceSettings> fetchSettings() async {
    final data = await _client.rpc('get_game_balance_settings');

    return GameBalanceSettings.fromMap(Map<String, dynamic>.from(data as Map));
  }

  Future<void> updateSettings({
    required double speedMultiplier,
    required double energyMultiplier,
  }) async {
    await _client.rpc(
      'admin_update_game_balance',
      params: {
        'p_speed_multiplier': speedMultiplier,
        'p_energy_multiplier': energyMultiplier,
      },
    );
  }

  Future<List<Map<String, dynamic>>> fetchScores({
    int offset = 0,
    int limit = 100,
  }) async {
    final data = await _client.rpc(
      'admin_list_scores',
      params: {'p_offset': offset, 'p_limit': limit},
    );

    return List<Map<String, dynamic>>.from(data as List);
  }

  Future<void> deleteScore(int scoreId) async {
    await _client.rpc('admin_delete_score', params: {'p_score_id': scoreId});
  }
}
