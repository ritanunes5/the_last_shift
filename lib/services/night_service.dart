import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/night.dart';

class NightService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<List<Night>> fetchNights() async {
    final data = await _supabase
        .from('nights')
        .select()
        .order('number', ascending: true);

    return data.map((item) => Night.fromMap(item)).toList();
  }

  Future<Map<String, dynamic>> fetchProgress() async {
    final user = _supabase.auth.currentUser;

    if (user == null) {
      throw StateError('Jogador não autenticado.');
    }

    final data = await _supabase
        .from('player_progress')
        .select()
        .eq('player_id', user.id)
        .maybeSingle();

    return data ??
        {
          'highest_unlocked_night': 1,
          'completed_nights': 0,
        };
  }
}