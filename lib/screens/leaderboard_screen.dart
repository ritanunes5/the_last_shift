import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/leaderboard_entry.dart';
import '../providers/auth_provider.dart';
import '../services/game_service.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  final _service = GameService();
  late Future<List<LeaderboardEntry>> _future;

  @override
  void initState() {
    super.initState();
    _future = _service.fetchLeaderboard();
  }

  Future<void> _refresh() async {
    final f = _service.fetchLeaderboard();
    setState(() => _future = f);
    await f;
  }

  @override
  Widget build(BuildContext context) {
    final myId = context.read<AuthProvider>().profile?.id;
    return Scaffold(
      appBar: AppBar(title: const Text('Ranking global')),
      body: FutureBuilder<List<LeaderboardEntry>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Não foi possível carregar o ranking.\n'
                      'Verifica a ligação à Internet.',
                      textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton(
                      onPressed: _refresh, child: const Text('Tentar de novo')),
                ],
              ),
            );
          }
          final list = snap.data ?? [];
          if (list.isEmpty) {
            return const Center(child: Text('Ainda não há pontuações.'));
          }
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: list.length,
              itemBuilder: (context, i) {
                final e = list[i];
                final isMe = e.playerId == myId;
                return ListTile(
                  tileColor:
                  isMe ? Colors.deepPurple.withValues(alpha: 0.3) : null,
                  leading: CircleAvatar(child: Text('${e.rank}')),
                  title: Text(isMe ? '${e.username} (tu)' : e.username),
                  trailing: Text('${e.bestScore}',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                );
              },
            ),
          );
        },
      ),
    );
  }
}