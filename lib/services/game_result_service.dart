import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

class GameResultService {
  final SupabaseClient _supabase = Supabase.instance.client;

  final Uuid _uuid = Uuid();

  // Criar um identificador único para cada partida.
  String createMatchId() {
    return _uuid.v4();
  }

  // Guardar o resultado da partida no Supabase.
  Future<Map<String, dynamic>> submitGameResult({
    required String matchId,
    required int nightId,
    required int score,
    required int tasksCompleted,
    required bool survived,
  }) async {
    final user = _supabase.auth.currentUser;

    if (user == null) {
      throw StateError('Jogador não autenticado.');
    }

    final response = await _supabase.rpc(
      'submit_game_result',
      params: {
        'p_match_id': matchId,
        'p_night_id': nightId,
        'p_score': score,
        'p_tasks_completed': tasksCompleted,
        'p_survived': survived,
      },
    );

    if (response is! Map) {
      throw StateError(
        'Resposta inválida do servidor.',
      );
    }

    final result = Map<String, dynamic>.from(response);

    if (result['success'] != true) {
      throw StateError(
        'Não foi possível guardar a partida.',
      );
    }

    return result;
  }
}
