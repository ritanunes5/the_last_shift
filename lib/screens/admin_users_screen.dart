
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/admin_service.dart';

const Color _gold = Color(0xFFE0B34C);
const Color _cream = Color(0xFFE4D9C5);
const Color _muted = Color(0xFF9C8EA3);
const Color _green = Color(0xFF91C99B);
const Color _red = Color(0xFFE57373);
const Color _background = Color(0xFF100D15);
const Color _panelColor = Color(0xFF1B1622);
const Color _borderColor = Color(0xFF514657);

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() =>
      _AdminUsersScreenState();
}

class _AdminUsersScreenState
    extends State<AdminUsersScreen> {
  final _service = AdminService();

  late Future<List<Map<String, dynamic>>> _future;

  bool _busy = false;

  @override
  void initState() {
    super.initState();

    _future = _service.fetchPlayers();
  }

  Future<void> _refresh() async {
    if (!mounted) return;

    final future = _service.fetchPlayers();

    setState(() {
      _future = future;
    });

    try {
      await future;
    } catch (_) {
      // O FutureBuilder apresenta o erro.
    }
  }

  Future<void> _run(
      Future<void> Function() action,
      String successMessage,
      ) async {
    if (_busy || !mounted) return;

    setState(() {
      _busy = true;
    });

    try {
      await action();

      if (!mounted) return;

      await _refresh();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF25352A),
          content: Text(
            successMessage,
            style: const TextStyle(
              color: _green,
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF392026),
          content: Text(
            'Erro: $e',
            style: const TextStyle(
              color: _red,
            ),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  void _returnToMenu() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/menu');
    }
  }

  Future<bool> _confirmAction(
      String title,
      String message,
      ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: _panelColor,
          title: Text(
            title,
            style: const TextStyle(
              color: _gold,
              fontFamily: 'monospace',
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            message,
            style: const TextStyle(
              color: _cream,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text(
                'Cancelar',
                style: TextStyle(color: _muted),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text(
                'Confirmar',
                style: TextStyle(
                  color: _gold,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );

    return confirmed ?? false;
  }

  Future<void> _handleAction(
      String value,
      Map<String, dynamic> user,
      ) async {
    if (_busy) return;

    final id = user['id'] as String;
    final username = '${user['username']}';
    final blocked = user['is_blocked'] == true;

    if (value == 'block') {
      final confirmed = await _confirmAction(
        blocked
            ? 'Desbloquear jogador?'
            : 'Bloquear jogador?',
        blocked
            ? 'Pretendes autorizar novamente o acesso '
            'de $username?'
            : 'Pretendes bloquear o acesso de $username?',
      );

      if (!mounted || !confirmed) return;

      await _run(
            () => blocked
            ? _service.unblockPlayer(id)
            : _service.blockPlayer(id),
        blocked
            ? 'Jogador desbloqueado.'
            : 'Jogador bloqueado.',
      );
    } else if (value == 'admin') {
      final confirmed = await _confirmAction(
        'Promover a administrador?',
        'O utilizador $username passará a ter '
            'permissões administrativas.',
      );

      if (!mounted || !confirmed) return;

      await _run(
            () => _service.promoteToAdmin(id),
        'Utilizador promovido a administrador.',
      );
    } else if (value == 'remove_admin') {
      final confirmed = await _confirmAction(
        'Retirar cargo de administrador?',
        'O utilizador $username perderá '
            'as permissões administrativas.',
      );

      if (!mounted || !confirmed) return;

      await _run(
            () => _service.removeAdmin(id),
        'Cargo de administrador removido.',
      );
    }
  }

  Widget _buildHeader(bool loading) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 8,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFF141019),
        border: Border(
          bottom: BorderSide(color: _borderColor),
        ),
      ),
      child: Row(
        children: [
          _HeaderButton(
            icon: Icons.arrow_back_rounded,
            tooltip: 'Regressar ao menu',
            onPressed: _returnToMenu,
          ),

          const SizedBox(width: 14),

          const Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Text(
                  'FAZBEAR ENTERTAINMENT · ACESSO RESTRITO',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _muted,
                    fontSize: 9,
                    letterSpacing: 1.5,
                    fontFamily: 'monospace',
                  ),
                ),

                SizedBox(height: 4),

                Text(
                  'TERMINAL DE ADMINISTRAÇÃO',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _gold,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'monospace',
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          _HeaderButton(
            icon: Icons.refresh_rounded,
            tooltip: 'Atualizar utilizadores',
            onPressed: loading || _busy
                ? null
                : _refresh,
          ),
        ],
      ),
    );
  }

  Widget _buildStatistics(
      List<Map<String, dynamic>> users,
      ) {
    final active = users.where(
          (user) => user['is_blocked'] != true,
    ).length;

    final blocked = users.where(
          (user) => user['is_blocked'] == true,
    ).length;

    return Row(
      children: [
        Expanded(
          child: _AdminStatCard(
            icon: Icons.groups_outlined,
            title: 'Funcionários',
            value: users.length,
            color: _gold,
          ),
        ),

        const SizedBox(width: 10),

        Expanded(
          child: _AdminStatCard(
            icon: Icons.verified_user_outlined,
            title: 'Ativos',
            value: active,
            color: _green,
          ),
        ),

        const SizedBox(width: 10),

        Expanded(
          child: _AdminStatCard(
            icon: Icons.block_rounded,
            title: 'Bloqueados',
            value: blocked,
            color: _red,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 15,
          color: _gold,
        ),

        const SizedBox(width: 8),

        Text(
          title,
          style: const TextStyle(
            color: _gold,
            fontFamily: 'monospace',
            fontWeight: FontWeight.bold,
            fontSize: 12,
            letterSpacing: 1,
          ),
        ),

        const SizedBox(width: 12),

        const Expanded(
          child: Divider(color: _borderColor),
        ),
      ],
    );
  }

  Widget _buildUserCard(
      Map<String, dynamic> user,
      ) {
    final role =
        user['role'] as String? ?? 'player';

    final blocked = user['is_blocked'] == true;

    final isAdmin = role == 'admin';

    final color = blocked
        ? _red
        : isAdmin
        ? _gold
        : _green;

    final icon = isAdmin
        ? Icons.admin_panel_settings_outlined
        : blocked
        ? Icons.block_rounded
        : Icons.person_outline_rounded;

    final status = blocked
        ? 'ACESSO BLOQUEADO'
        : isAdmin
        ? 'ACESSO ADMINISTRATIVO'
        : 'ACESSO AUTORIZADO';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: _panelColor,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: color.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius:
              BorderRadius.circular(4),
              border: Border.all(
                color: color.withValues(alpha: 0.45),
              ),
            ),
            child: Icon(
              icon,
              color: color,
              size: 25,
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Text(
                  '${user['username']}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _cream,
                    fontSize: 16,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  status,
                  style: TextStyle(
                    color: color,
                    fontSize: 10,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  isAdmin
                      ? 'Administrador'
                      : 'Guarda-noturno',
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),

          PopupMenuButton<String>(
            enabled: !_busy,
            color: _panelColor,
            tooltip: 'Gerir funcionário',
            icon: const Icon(
              Icons.more_vert_rounded,
              color: _gold,
            ),
            onSelected: (value) {
              _handleAction(value, user);
            },
            itemBuilder: (context) => [
              if (isAdmin)
                const PopupMenuItem<String>(
                  value: 'remove_admin',
                  child: ListTile(
                    leading: Icon(
                      Icons.remove_moderator_outlined,
                      color: _red,
                    ),
                    title: Text(
                      'Retirar cargo de administrador',
                      style: TextStyle(color: _cream),
                    ),
                  ),
                )
              else ...[
                PopupMenuItem<String>(
                  value: 'block',
                  child: ListTile(
                    leading: Icon(
                      blocked
                          ? Icons.lock_open_rounded
                          : Icons.block_rounded,
                      color: blocked ? _green : _red,
                    ),
                    title: Text(
                      blocked
                          ? 'Desbloquear jogador'
                          : 'Bloquear jogador',
                      style: const TextStyle(
                        color: _cream,
                      ),
                    ),
                  ),
                ),

                const PopupMenuItem<String>(
                  value: 'admin',
                  child: ListTile(
                    leading: Icon(
                      Icons.admin_panel_settings_outlined,
                      color: _gold,
                    ),
                    title: Text(
                      'Passar a administrador',
                      style: TextStyle(color: _cream),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLoading() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(
            color: _gold,
            strokeWidth: 2,
          ),

          SizedBox(height: 16),

          Text(
            'A CONSULTAR FUNCIONÁRIOS...',
            style: TextStyle(
              color: _muted,
              fontSize: 12,
              fontFamily: 'monospace',
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              color: _red,
              size: 40,
            ),

            const SizedBox(height: 12),

            const Text(
              'ERRO DE ACESSO AOS REGISTOS',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _red,
                fontFamily: 'monospace',
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Não foi possível carregar os utilizadores.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _muted),
            ),

            const SizedBox(height: 16),

            OutlinedButton.icon(
              onPressed: _busy ? null : _refresh,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('TENTAR NOVAMENTE'),
              style: OutlinedButton.styleFrom(
                foregroundColor: _gold,
                side: const BorderSide(color: _gold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _panelColor,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: _borderColor),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.folder_open_outlined,
            color: _muted,
            size: 36,
          ),

          SizedBox(height: 12),

          Text(
            'SEM FUNCIONÁRIOS REGISTADOS',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _cream,
              fontFamily: 'monospace',
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUsers(
      List<Map<String, dynamic>> users,
      ) {
    return RefreshIndicator(
      color: _gold,
      backgroundColor: _panelColor,
      onRefresh: () async {
        if (!_busy) {
          await _refresh();
        }
      },
      child: CustomScrollView(
        physics:
        const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              18, 18, 18, 10,
            ),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.stretch,
                children: [
                  _buildStatistics(users),

                  const SizedBox(height: 18),

                  _buildSectionTitle(
                    'REGISTO DE FUNCIONÁRIOS',
                  ),

                  const SizedBox(height: 12),

                  if (users.isEmpty)
                    _buildEmptyState(),
                ],
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: 18,
            ),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                    (context, index) {
                  return _buildUserCard(users[index]);
                },
                childCount: users.length,
              ),
            ),
          ),

          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Column(
                children: [
                  Divider(color: _borderColor),

                  SizedBox(height: 8),

                  Text(
                    'DOCUMENTO INTERNO · GESTÃO DE ACESSOS',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _muted,
                      fontFamily: 'monospace',
                      fontSize: 9,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF211A28),
              _background,
              Color(0xFF09070D),
            ],
          ),
        ),
        child: SafeArea(
          child: FutureBuilder<
              List<Map<String, dynamic>>>(
            future: _future,
            builder: (context, snap) {
              final loading =
                  snap.connectionState ==
                      ConnectionState.waiting;

              Widget content;

              if (loading) {
                content = _buildLoading();
              } else if (snap.hasError) {
                content = _buildError();
              } else {
                content = _buildUsers(
                  snap.data ?? [],
                );
              }

              return Column(
                children: [
                  _buildHeader(loading),

                  if (_busy)
                    const LinearProgressIndicator(
                      color: _gold,
                      backgroundColor: _panelColor,
                      minHeight: 2,
                    ),

                  Expanded(child: content),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _AdminStatCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final int value;
  final Color color;

  const _AdminStatCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _panelColor,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: color,
            size: 22,
          ),

          const SizedBox(height: 6),

          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '$value',
              style: TextStyle(
                color: color,
                fontFamily: 'monospace',
                fontSize: 27,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),

          const SizedBox(height: 4),

          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _muted,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  const _HeaderButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 40,
      height: 40,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: _gold,
          disabledForegroundColor: _muted,
          backgroundColor: _panelColor,
          padding: EdgeInsets.zero,
          minimumSize: Size.zero,
          tapTargetSize:
          MaterialTapTargetSize.shrinkWrap,
          side: const BorderSide(
            color: _borderColor,
          ),
          shape: RoundedRectangleBorder(
            borderRadius:
            BorderRadius.circular(4),
          ),
        ),
        child: Tooltip(
          message: tooltip,
          child: Icon(
            icon,
            size: 22,
          ),
        ),
      ),
    );
  }
}
