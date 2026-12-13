import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/admin_service.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final _service = AdminService();
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = _service.fetchStats();
  }

  Future<void> _refresh() async {
    final f = _service.fetchStats();
    setState(() => _future = f);
    await f;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Administração')),
      body: FutureBuilder<Map<String, dynamic>>(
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
                  const Text('Não foi possível carregar as estatísticas.'),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _refresh,
                    child: const Text('Tentar de novo'),
                  ),
                ],
              ),
            );
          }

          final s = snap.data!;

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                _StatCard('Jogadores registados', '${s['total_players']}'),

                _StatCard(
                  'Registos nos últimos 7 dias',
                  '${s['new_last_7_days']}',
                ),

                _StatCard('Noites concluídas', '${s['nights_completed']}'),

                _StatCard('Pontuações registadas', '${s['total_scores']}'),

                const SizedBox(height: 16),

                FilledButton.icon(
                  onPressed: () => context.push('/admin/users'),
                  icon: const Icon(Icons.people),
                  label: const Text('Gerir utilizadores'),
                ),

                const SizedBox(height: 10),

                FilledButton.icon(
                  onPressed: () => context.push('/admin/scores'),
                  icon: const Icon(Icons.emoji_events_outlined),
                  label: const Text('Gerir pontuações'),
                ),

                const SizedBox(height: 10),

                FilledButton.icon(
                  onPressed: () => context.push('/admin/game-settings'),
                  icon: const Icon(Icons.settings_outlined),
                  label: const Text('Configurar jogo'),
                ),

                const SizedBox(height: 10),

                FilledButton.icon(
                  onPressed: () => context.push('/admin/notifications'),
                  icon: const Icon(Icons.campaign_outlined),
                  label: const Text('Enviar notificações'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;

  const _StatCard(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(label),
        trailing: Text(
          value,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
