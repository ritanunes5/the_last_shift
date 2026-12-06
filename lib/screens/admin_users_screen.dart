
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

    setState(() {
      _future = f;
    });

    await f;
  }

  Future<void> _run(
      Future<void> Function() action,
      String successMessage,
      ) async {
    try {
      await action();
      await _refresh();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(successMessage)),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gestão de utilizadores')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snap.hasError) {
            return Center(
              child: FilledButton(
                onPressed: _refresh,
                child: const Text('Tentar de novo'),
              ),
            );
          }

          final users = snap.data ?? [];

          if (users.isEmpty) {
            return const Center(
              child: Text('Sem utilizadores registados.'),
            );
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: users.length,
              itemBuilder: (context, i) {
                final user = users[i];

                final id = user['id'] as String;
                final role = user['role'] as String? ?? 'player';
                final blocked = user['is_blocked'] == true;
                final isAdmin = role == 'admin';

                return ListTile(
                  leading: Icon(
                    isAdmin
                        ? Icons.admin_panel_settings
                        : blocked
                        ? Icons.block
                        : Icons.person,
                    color: isAdmin
                        ? Colors.amber
                        : blocked
                        ? Colors.redAccent
                        : null,
                  ),
                  title: Text('${user['username']}'),
                  subtitle: Text(
                    isAdmin
                        ? 'Administrador'
                        : blocked
                        ? 'Jogador bloqueado'
                        : 'Jogador ativo',
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'block') {
                        _run(
                              () => blocked
                              ? _service.unblockPlayer(id)
                              : _service.blockPlayer(id),
                          blocked
                              ? 'Jogador desbloqueado.'
                              : 'Jogador bloqueado.',
                        );
                      } else if (value == 'admin') {
                        _run(
                              () => _service.promoteToAdmin(id),
                          'Utilizador promovido a administrador.',
                        );
                      } else if (value == 'remove_admin') {
                        _run(
                              () => _service.removeAdmin(id),
                          'Cargo de administrador removido.',
                        );
                      }
                    },
                    itemBuilder: (context) => [
                      if (isAdmin)
                        const PopupMenuItem(
                          value: 'remove_admin',
                          child: Text('Retirar cargo de administrador'),
                        )
                      else ...[
                        PopupMenuItem(
                          value: 'block',
                          child: Text(
                            blocked ? 'Desbloquear jogador' : 'Bloquear jogador',
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'admin',
                          child: Text('Passar a administrador'),
                        ),
                      ],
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
