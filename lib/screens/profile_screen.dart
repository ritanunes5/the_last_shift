import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../services/game_service.dart';
import '../models/leaderboard_entry.dart';

const Color _gold = Color(0xFFE0B34C);
const Color _cream = Color(0xFFE4D9C5);
const Color _muted = Color(0xFF9C8EA3);
const Color _green = Color(0xFF91C99B);
const Color _red = Color(0xFFE57373);
const Color _background = Color(0xFF100D15);
const Color _panelColor = Color(0xFF1B1622);
const Color _borderColor = Color(0xFF514657);

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() =>
      _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _service = GameService();

  late Future<List<dynamic>> _future;

  @override
  void initState() {
    super.initState();

    final id = context.read<AuthProvider>().profile?.id;

    _future = _loadProfile(id);
  }

  Future<List<dynamic>> _loadProfile(String? id) async {
    if (id == null) {
      throw StateError('Perfil indisponível.');
    }

    return Future.wait<dynamic>([
      _service.fetchMyProgress(id),
      _service.fetchMyScores(id),
      _service.fetchMyStatistics(id),
      _service.fetchLeaderboard(),
    ]);
  }

  void _refreshProfile() {
    final id = context.read<AuthProvider>().profile?.id;

    setState(() {
      _future = _loadProfile(id);
    });
  }

  void _returnToMenu() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/menu');
    }
  }

  Widget _buildHeader() {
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
            tooltip: 'Voltar ao menu',
            onPressed: _returnToMenu,
          ),

          const SizedBox(width: 14),

          const Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Text(
                  'FAZBEAR ENTERTAINMENT',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _muted,
                    fontSize: 9,
                    letterSpacing: 2,
                    fontFamily: 'monospace',
                  ),
                ),

                SizedBox(height: 4),

                Text(
                  'DOSSIER DO FUNCIONÁRIO',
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
            tooltip: 'Atualizar perfil',
            onPressed: _refreshProfile,
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        top: 4,
        bottom: 10,
      ),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 15,
            color: _gold,
          ),

          const SizedBox(width: 8),

          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: _gold,
                fontFamily: 'monospace',
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
          ),

          const SizedBox(width: 8),

          const Expanded(
            child: Divider(
              color: _borderColor,
              thickness: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmployeeCard({
    required String username,
    required String role,
  }) {
    final isAdmin = role.toLowerCase() == 'admin';

    return _ProfilePanel(
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          const Text(
            'REGISTO DE IDENTIFICAÇÃO',
            style: TextStyle(
              color: _muted,
              fontFamily: 'monospace',
              fontSize: 9,
              letterSpacing: 1.5,
            ),
          ),

          const SizedBox(height: 14),

          Row(
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: const Color(0xFF30271C),
                  borderRadius:
                  BorderRadius.circular(5),
                  border: Border.all(
                    color: _gold.withValues(
                      alpha: 0.65,
                    ),
                  ),
                ),
                child: Icon(
                  isAdmin
                      ? Icons.admin_panel_settings_outlined
                      : Icons.badge_outlined,
                  color: _gold,
                  size: 37,
                ),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Text(
                      username,
                      maxLines: 1,
                      overflow:
                      TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _cream,
                        fontSize: 23,
                        fontFamily: 'monospace',
                        fontWeight:
                        FontWeight.w900,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      isAdmin
                          ? 'ADMINISTRADOR'
                          : 'GUARDA-NOTURNO',
                      style: const TextStyle(
                        color: _gold,
                        fontSize: 11,
                        fontWeight:
                        FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      'Perfil: $role',
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 11,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          const Divider(color: _borderColor),

          const SizedBox(height: 6),

          const Row(
            children: [
              Icon(
                Icons.nightlight_round,
                color: _muted,
                size: 17,
              ),

              SizedBox(width: 8),

              Expanded(
                child: Text(
                  'TURNO NOTURNO · 00:00 — 06:00',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 10,
                    fontFamily: 'monospace',
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatistics(
      Map<String, int> stats,
      ) {
    final cards = [
      _StatCard(
        icon: Icons.emoji_events_outlined,
        title: 'Melhor pontuação',
        value: '${stats['best_score'] ?? 0}',
        color: _gold,
      ),

      _StatCard(
        icon: Icons.sports_esports_outlined,
        title: 'Turnos realizados',
        value: '${stats['total_games'] ?? 0}',
        color: _cream,
      ),

      _StatCard(
        icon: Icons.task_alt_rounded,
        title: 'Tarefas concluídas',
        value: '${stats['total_tasks'] ?? 0}',
        color: _green,
      ),

      _StatCard(
        icon: Icons.shield_outlined,
        title: 'Noites sobrevividas',
        value: '${stats['nights_survived'] ?? 0}',
        color: _green,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 10.0;

        final columns =
        constraints.maxWidth < 250 ? 1 : 2;

        final cardWidth =
            (constraints.maxWidth -
                (columns - 1) * spacing) /
                columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final card in cards)
              SizedBox(
                width: cardWidth,
                child: card,
              ),
          ],
        );
      },
    );
  }

  Widget _buildRanking(int position) {
    final hasRanking = position >= 0;

    return _ProfilePanel(
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFF30271C),
              borderRadius:
              BorderRadius.circular(4),
            ),
            child: const Icon(
              Icons.emoji_events_outlined,
              color: _gold,
              size: 28,
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                const Text(
                  'CLASSIFICAÇÃO GLOBAL',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 10,
                    fontFamily: 'monospace',
                    letterSpacing: 1,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  hasRanking
                      ? '${position + 1}.º LUGAR'
                      : 'SEM CLASSIFICAÇÃO',
                  style: TextStyle(
                    color: hasRanking
                        ? _gold
                        : _cream,
                    fontSize: 18,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgress(
      Map<String, dynamic>? progress,
      ) {
    final highestNight =
        progress?['highest_unlocked_night'] ?? 1;

    final completedNights =
        progress?['completed_nights'] ?? 0;

    final nightLabel =
    highestNight.toString().padLeft(2, '0');

    return _ProfilePanel(
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          const Text(
            'NOITE MAIS ALTA DESBLOQUEADA',
            style: TextStyle(
              color: _muted,
              fontSize: 10,
              fontFamily: 'monospace',
              letterSpacing: 1,
            ),
          ),

          const SizedBox(height: 8),

          Row(
            children: [
              const Icon(
                Icons.dark_mode_outlined,
                color: _gold,
                size: 28,
              ),

              const SizedBox(width: 10),

              Expanded(
                child: Text(
                  'NOITE $nightLabel',
                  style: const TextStyle(
                    color: _gold,
                    fontSize: 26,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          const Divider(color: _borderColor),

          const SizedBox(height: 7),

          Row(
            children: [
              const Expanded(
                child: Text(
                  'Noites concluídas',
                  style: TextStyle(
                    color: _cream,
                    fontSize: 12,
                  ),
                ),
              ),

              Text(
                '$completedNights',
                style: const TextStyle(
                  color: _green,
                  fontSize: 20,
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHistory(
      List<Map<String, dynamic>> scores,
      ) {
    if (scores.isEmpty) {
      return const _ProfilePanel(
        child: Padding(
          padding: EdgeInsets.symmetric(
            vertical: 12,
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.folder_open_outlined,
                  color: _muted,
                  size: 32,
                ),

                SizedBox(height: 10),

                Text(
                  'SEM TURNOS REGISTADOS',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _cream,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),

                SizedBox(height: 6),

                Text(
                  'Os resultados dos teus turnos '
                      'serão apresentados aqui.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _muted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        for (final score in scores)
          Padding(
            padding: const EdgeInsets.only(
              bottom: 8,
            ),
            child: _ScoreCard(score: score),
          ),
      ],
    );
  }

  Widget _buildLoading() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 30,
            height: 30,
            child: CircularProgressIndicator(
              color: _gold,
              strokeWidth: 2,
            ),
          ),

          SizedBox(height: 16),

          Text(
            'A CONSULTAR REGISTOS...',
            style: TextStyle(
              color: _muted,
              fontSize: 12,
              fontFamily: 'monospace',
              letterSpacing: 1.5,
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
                fontSize: 15,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Não foi possível carregar o perfil.',
              style: TextStyle(
                color: _muted,
                fontSize: 12,
              ),
            ),

            const SizedBox(height: 16),

            OutlinedButton.icon(
              onPressed: _refreshProfile,
              icon: const Icon(
                Icons.refresh_rounded,
              ),
              label: const Text(
                'TENTAR NOVAMENTE',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: _gold,
                side: const BorderSide(
                  color: _gold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileContent({
    required String username,
    required String role,
    required Map<String, dynamic>? progress,
    required List<Map<String, dynamic>> scores,
    required Map<String, int> stats,
    required int position,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wideLayout =
            constraints.maxWidth >= 650;

        final leftColumn = Column(
          crossAxisAlignment:
          CrossAxisAlignment.stretch,
          children: [
            _buildEmployeeCard(
              username: username,
              role: role,
            ),

            const SizedBox(height: 18),

            _buildSectionTitle(
              'ESTATÍSTICAS OPERACIONAIS',
            ),

            _buildStatistics(stats),
          ],
        );

        final rightColumn = Column(
          crossAxisAlignment:
          CrossAxisAlignment.stretch,
          children: [
            _buildSectionTitle(
              'CLASSIFICAÇÃO',
            ),

            _buildRanking(position),

            const SizedBox(height: 16),

            _buildSectionTitle(
              'PROGRESSO DOS TURNOS',
            ),

            _buildProgress(progress),

            const SizedBox(height: 16),

            _buildSectionTitle(
              'HISTÓRICO DE TURNOS',
            ),

            _buildHistory(scores),
          ],
        );

        return SingleChildScrollView(
          padding: EdgeInsets.all(
            wideLayout ? 20 : 16,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 1100,
              ),
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.stretch,
                children: [
                  if (wideLayout)
                    Row(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: leftColumn,
                        ),

                        const SizedBox(width: 18),

                        Expanded(
                          child: rightColumn,
                        ),
                      ],
                    )
                  else ...[
                    leftColumn,

                    const SizedBox(height: 18),

                    rightColumn,
                  ],

                  const SizedBox(height: 20),

                  const Divider(
                    color: _borderColor,
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'DOCUMENTO INTERNO · ACESSO RESTRITO',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _muted,
                      fontFamily: 'monospace',
                      fontSize: 9,
                      letterSpacing: 1.5,
                    ),
                  ),

                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile =
        context.watch<AuthProvider>().profile;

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
          child: Column(
            children: [
              _buildHeader(),

              Expanded(
                child: FutureBuilder<List<dynamic>>(
                  future: _future,
                  builder: (context, snap) {
                    if (snap.connectionState ==
                        ConnectionState.waiting) {
                      return _buildLoading();
                    }

                    if (snap.hasError ||
                        !snap.hasData) {
                      return _buildError();
                    }

                    final progress =
                    snap.data![0]
                    as Map<String, dynamic>?;

                    final scores =
                    snap.data![1]
                    as List<Map<String, dynamic>>;

                    final stats =
                    snap.data![2]
                    as Map<String, int>;

                    final leaderboard =
                    snap.data![3]
                    as List<LeaderboardEntry>;

                    final myId = profile?.id;

                    final position =
                    leaderboard.indexWhere(
                          (entry) =>
                      entry.playerId == myId,
                    );

                    return _buildProfileContent(
                      username:
                      profile?.username ??
                          'Funcionário',
                      role: profile?.role ??
                          'Indisponível',
                      progress: progress,
                      scores: scores,
                      stats: stats,
                      position: position,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfilePanel extends StatelessWidget {
  final Widget child;

  const _ProfilePanel({
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _panelColor,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: _borderColor,
        ),
      ),
      child: child,
    );
  }
}

class _HeaderButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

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

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return _ProfilePanel(
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: color,
            size: 25,
          ),

          const SizedBox(height: 7),

          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 29,
                fontFamily: 'monospace',
                fontWeight: FontWeight.w900,
              ),
            ),
          ),

          const SizedBox(height: 5),

          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _muted,
              fontSize: 11,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreCard extends StatelessWidget {
  final Map<String, dynamic> score;

  const _ScoreCard({
    required this.score,
  });

  @override
  Widget build(BuildContext context) {
    final survived = score['survived'] == true;

    final statusColor =
    survived ? _green : _red;

    return _ProfilePanel(
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: statusColor.withValues(
                alpha: 0.10,
              ),
              borderRadius:
              BorderRadius.circular(4),
              border: Border.all(
                color: statusColor.withValues(
                  alpha: 0.35,
                ),
              ),
            ),
            child: Icon(
              survived
                  ? Icons.check_circle_outline
                  : Icons.cancel_outlined,
              color: statusColor,
              size: 22,
            ),
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Text(
                  '${score['score']} PONTOS',
                  style: const TextStyle(
                    color: _cream,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                    fontSize: 14,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  'Tarefas: '
                      '${score['tasks_completed']}',
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          Flexible(
            child: Container(
              padding:
              const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: statusColor.withValues(
                  alpha: 0.10,
                ),
                borderRadius:
                BorderRadius.circular(3),
                border: Border.all(
                  color: statusColor.withValues(
                    alpha: 0.4,
                  ),
                ),
              ),
              child: Text(
                survived
                    ? 'SOBREVIVEU'
                    : 'APANHADO',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: statusColor,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'monospace',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}