
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../services/game_service.dart';
import '../models/leaderboard_entry.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _service = GameService();
  late Future<List<dynamic>> _future;

  @override
  void initState() {
    super.initState();

    final id = context.read<AuthProvider>().profile!.id;

    _future = Future.wait([
      _service.fetchMyProgress(id),
      _service.fetchMyScores(id),
      _service.fetchMyStatistics(id),
      _service.fetchLeaderboard(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<AuthProvider>().profile;

    return Scaffold(
      appBar: AppBar(title: const Text('O meu perfil')),
      body: FutureBuilder<List<dynamic>>(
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
                  const Text('Erro ao carregar o perfil.'),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () {
                      setState(() {
                        final id = profile!.id;
                        _future = Future.wait([
                          _service.fetchMyProgress(id),
                          _service.fetchMyScores(id),
                          _service.fetchMyStatistics(id),
                          _service.fetchLeaderboard(),
                        ]);
                      });
                    },
                    child: const Text('Tentar novamente'),
                  ),
                ],
              ),
            );
          }

          final progress =
          snap.data![0] as Map<String, dynamic>?;
          final scores =
          snap.data![1] as List<Map<String, dynamic>>;
          final stats =
          snap.data![2] as Map<String, int>;
          final leaderboard =
          snap.data![3] as List<LeaderboardEntry>;

          final myId = profile?.id;
          final myPosition = leaderboard.indexWhere(
                (entry) => entry.playerId == myId,
          );

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                profile?.username ?? '',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text('Perfil: ${profile?.role ?? ''}'),

              const SizedBox(height: 24),

              const Text(
                'As minhas estatísticas',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.35,
                children: [
                  _StatCard(
                    icon: Icons.emoji_events,
                    title: 'Melhor pontuação',
                    value: '${stats['best_score'] ?? 0}',
                  ),
                  _StatCard(
                    icon: Icons.sports_esports,
                    title: 'Jogos realizados',
                    value: '${stats['total_games'] ?? 0}',
                  ),
                  _StatCard(
                    icon: Icons.check_circle,
                    title: 'Tarefas concluídas',
                    value: '${stats['total_tasks'] ?? 0}',
                  ),
                  _StatCard(
                    icon: Icons.shield,
                    title: 'Noites sobrevividas',
                    value: '${stats['nights_survived'] ?? 0}',
                  ),
                ],
              ),

              const SizedBox(height: 16),

              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.leaderboard,
                    color: Colors.deepPurple,
                  ),
                  title: const Text('Posição no ranking'),
                  subtitle: Text(
                    myPosition == -1
                        ? 'Ainda sem classificação'
                        : '${myPosition + 1}.º lugar',
                  ),
                ),
              ),

              const SizedBox(height: 16),

              const Text(
                'Progresso',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              Card(
                child: ListTile(
                  title: const Text('Progresso das noites'),
                  subtitle: Text(
                    'Noite mais alta desbloqueada: '
                        '${progress?['highest_unlocked_night'] ?? 1}\n'
                        'Noites concluídas: '
                        '${progress?['completed_nights'] ?? 0}',
                  ),
                ),
              ),

              const SizedBox(height: 16),

              const Text(
                'Histórico de pontuações',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              if (scores.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Ainda não jogaste nenhuma noite.'),
                ),

              for (final s in scores)
                ListTile(
                  leading: Icon(
                    s['survived'] == true
                        ? Icons.check_circle
                        : Icons.cancel,
                    color: s['survived'] == true
                        ? Colors.green
                        : Colors.red,
                  ),
                  title: Text('${s['score']} pontos'),
                  subtitle: Text(
                    'Tarefas: ${s['tasks_completed']} · '
                        '${s['survived'] == true ? 'Sobreviveu' : 'Apanhado'}',
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _StatCard({
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 30,
              color: Colors.deepPurple,
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
