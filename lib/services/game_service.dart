import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/leaderboard_entry.dart';

class GameService {
  final SupabaseClient _client = Supabase.instance.client;

  Future<List<LeaderboardEntry>> fetchLeaderboard() async {
    final data = await _client.rpc('get_leaderboard') as List<dynamic>;
    return data
        .map((e) => LeaderboardEntry.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<Map<String, dynamic>?> fetchMyProgress(String playerId) async {
    return await _client
        .from('player_progress')
        .select()
        .eq('player_id', playerId)
        .maybeSingle();
  }

  Future<List<Map<String, dynamic>>> fetchMyScores(String playerId) async {
    final data = await _client
        .from('scores')
        .select()
        .eq('player_id', playerId)
        .order('created_at', ascending: false)
        .limit(20);
    return List<Map<String, dynamic>>.from(data);
  }


  Future<Map<String, int>> fetchMyStatistics(String playerId) async {
    final data = await _client
        .from('scores')
        .select('score, tasks_completed, survived')
        .eq('player_id', playerId);

    final scores = List<Map<String, dynamic>>.from(data);

    if (scores.isEmpty) {
      return {
        'best_score': 0,
        'total_games': 0,
        'total_tasks': 0,
        'nights_survived': 0,
      };
    }

    return {
      'best_score': scores
          .map((s) => (s['score'] as num).toInt())
          .reduce((a, b) => a > b ? a : b),
      'total_games': scores.length,
      'total_tasks': scores.fold<int>(
        0,
            (sum, s) => sum + (s['tasks_completed'] as num).toInt(),
      ),
      'nights_survived': scores
          .where((s) => s['survived'] == true)
          .length,
    };
  }
}