import 'package:flutter/material.dart';

import '../services/admin_service.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  final _service = AdminService();
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = _service.fetchPlayers();
  }

  Future<void> _refresh() async {
    final f = _service.fetchPlayers();
    setState(() => _future = f);
    await f;
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
      await _refresh();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Erro: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Jogadores')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(
              child: FilledButton(
                  onPressed: _refresh, child: const Text('Tentar de novo')),
            );
          }
          final players = snap.data ?? [];
          if (players.isEmpty) {
            return const Center(child: Text('Sem jogadores registados.'));
          }
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: players.length,
              itemBuilder: (context, i) {
                final p = players[i];
                final id = p['id'] as String;
                final blocked = p['is_blocked'] == true;
                return ListTile(
                  leading: Icon(blocked ? Icons.block : Icons.person,
                      color: blocked ? Colors.redAccent : null),
                  title: Text('${p['username']}'),
                  subtitle: Text(blocked ? 'Bloqueado' : 'Ativo'),
                  trailing: PopupMenuButton<String>(
                    onSelected: (v) {
                      if (v == 'block') {
                        _run(() => blocked
                            ? _service.unblockPlayer(id)
                            : _service.blockPlayer(id));
                      } else if (v == 'admin') {
                        _run(() => _service.promoteToAdmin(id));
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'block',
                        child: Text(blocked ? 'Desbloquear' : 'Bloquear'),
                      ),
                      const PopupMenuItem(
                        value: 'admin',
                        child: Text('Passar a administrador'),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}