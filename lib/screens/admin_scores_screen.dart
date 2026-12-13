import 'package:flutter/material.dart';

import '../services/admin_game_service.dart';

class AdminScoresScreen extends StatefulWidget {
  const AdminScoresScreen({super.key});

  @override
  State<AdminScoresScreen> createState() => _AdminScoresScreenState();
}

class _AdminScoresScreenState extends State<AdminScoresScreen> {
  final _service = AdminGameService();

  static const _gold = Color(0xFFE0B34C);
  static const _pageSize = 100;

  late Future<List<Map<String, dynamic>>> _future;

  int _offset = 0;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    _future = _service.fetchScores(limit: _pageSize);
  }

  void _load({int? offset}) {
    setState(() {
      _offset = offset ?? _offset;

      _future = _service.fetchScores(offset: _offset, limit: _pageSize);
    });
  }

  Future<void> _delete(Map<String, dynamic> score) async {
    if (_deleting) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar pontuação?'),
        content: Text(
          'Pretendes eliminar a pontuação de '
          '${score['score']} pontos do jogador '
          '${score['username']}?\n\n'
          'Esta ação não pode ser anulada.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade800,
              foregroundColor: Colors.white,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _deleting = true);

    try {
      await _service.deleteScore(score['id'] as int);

      if (!mounted) return;

      _load();

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Pontuação eliminada.')));
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível eliminar a pontuação.')),
      );
    } finally {
      if (mounted) {
        setState(() => _deleting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF09070D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF17131D),
        foregroundColor: _gold,
        title: const Text('GERIR PONTUAÇÕES'),
        actions: [
          IconButton(
            onPressed: _deleting ? null : () => _load(),
            icon: const Icon(Icons.refresh),
            tooltip: 'Atualizar',
          ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Não foi possível carregar as pontuações.',
                      style: TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => _load(),
                      child: const Text('Tentar novamente'),
                    ),
                  ],
                ),
              );
            }

            final scores = snapshot.data ?? [];

            return Column(
              children: [
                Expanded(
                  child: scores.isEmpty
                      ? const Center(
                          child: Text(
                            'Não existem pontuações nesta página.',
                            style: TextStyle(color: Colors.white70),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: scores.length,
                          itemBuilder: (context, index) {
                            final score = scores[index];
                            final survived = score['survived'] == true;

                            return Card(
                              color: const Color(0xFF17131D),
                              child: ListTile(
                                leading: Icon(
                                  survived
                                      ? Icons.emoji_events
                                      : Icons.sports_esports,
                                  color: _gold,
                                ),
                                title: Text(
                                  '${score['username']} — '
                                  '${score['score']} PTS',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Text(
                                  'Noite ${score['night_number']} | '
                                  '${score['tasks_completed']}/8 tarefas | '
                                  '${survived ? "Vitória" : "Derrota"}',
                                  style: const TextStyle(color: Colors.white54),
                                ),
                                trailing: IconButton(
                                  onPressed: _deleting
                                      ? null
                                      : () => _delete(score),
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.redAccent,
                                  ),
                                  tooltip: 'Eliminar pontuação',
                                ),
                              ),
                            );
                          },
                        ),
                ),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      onPressed: _offset == 0 || _deleting
                          ? null
                          : () => _load(offset: _offset - _pageSize),
                      icon: const Icon(Icons.chevron_left, color: _gold),
                    ),
                    Text(
                      'Página ${(_offset ~/ _pageSize) + 1}',
                      style: const TextStyle(color: Colors.white),
                    ),
                    IconButton(
                      onPressed: scores.length < _pageSize || _deleting
                          ? null
                          : () => _load(offset: _offset + _pageSize),
                      icon: const Icon(Icons.chevron_right, color: _gold),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
