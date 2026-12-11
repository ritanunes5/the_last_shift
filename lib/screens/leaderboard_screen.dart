import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/leaderboard_entry.dart';
import '../providers/auth_provider.dart';
import '../services/game_service.dart';

const Color _gold = Color(0xFFE0B34C);
const Color _cream = Color(0xFFE4D9C5);
const Color _muted = Color(0xFF9C8EA3);
const Color _silver = Color(0xFFBFC5CE);
const Color _bronze = Color(0xFFBD8257);
const Color _red = Color(0xFFE57373);
const Color _background = Color(0xFF100D15);
const Color _panelColor = Color(0xFF1B1622);
const Color _borderColor = Color(0xFF514657);

Color _rankColor(int rank) {
  switch (rank) {
    case 1:
      return _gold;
    case 2:
      return _silver;
    case 3:
      return _bronze;
    default:
      return _cream;
  }
}

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() =>
      _LeaderboardScreenState();
}

class _LeaderboardScreenState
    extends State<LeaderboardScreen> {
  final _service = GameService();

  late Future<List<LeaderboardEntry>> _future;

  @override
  void initState() {
    super.initState();

    _future = _service.fetchLeaderboard();
  }

  Future<void> _refresh() async {
    if (!mounted) return;

    final future = _service.fetchLeaderboard();

    setState(() {
      _future = future;
    });

    try {
      await future;
    } catch (_) {
      // O FutureBuilder apresenta o erro.
    }
  }

  void _returnToMenu() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/menu');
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
                  'CLASSIFICAÇÃO GLOBAL',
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
            tooltip: 'Atualizar ranking',
            onPressed: loading ? null : _refresh,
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
            flex: 3,
            child: Text(
              title,
              style: const TextStyle(
                color: _gold,
                fontFamily: 'monospace',
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
          ),

          const SizedBox(width: 8),

          const Expanded(
            child: Divider(
              color: _borderColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPodium(
      List<LeaderboardEntry> entries,
      String? myId,
      ) {
    final first = entries
        .where((entry) => entry.rank == 1)
        .toList();

    final second = entries
        .where((entry) => entry.rank == 2)
        .toList();

    final third = entries
        .where((entry) => entry.rank == 3)
        .toList();

    return _RankingPanel(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 380;

          return Row(
            crossAxisAlignment:
            CrossAxisAlignment.end,
            children: [
              Expanded(
                child: _PodiumPlace(
                  rank: 2,
                  entries: second,
                  myId: myId,
                  height: compact ? 68 : 88,
                ),
              ),

              SizedBox(width: compact ? 6 : 12),

              Expanded(
                child: _PodiumPlace(
                  rank: 1,
                  entries: first,
                  myId: myId,
                  height: compact ? 88 : 110,
                ),
              ),

              SizedBox(width: compact ? 6 : 12),

              Expanded(
                child: _PodiumPlace(
                  rank: 3,
                  entries: third,
                  myId: myId,
                  height: compact ? 55 : 70,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMyRanking(
      LeaderboardEntry? entry,
      String username,
      ) {
    final hasRanking = entry != null;

    final color = hasRanking
        ? _rankColor(entry.rank)
        : _muted;

    return _RankingPanel(
      highlighted: true,
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          const Text(
            'REGISTO INDIVIDUAL',
            style: TextStyle(
              color: _muted,
              fontSize: 9,
              fontFamily: 'monospace',
              letterSpacing: 1.5,
            ),
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFF30271C),
                  borderRadius:
                  BorderRadius.circular(4),
                  border: Border.all(
                    color: _gold.withValues(
                      alpha: 0.6,
                    ),
                  ),
                ),
                child: const Icon(
                  Icons.badge_outlined,
                  color: _gold,
                  size: 28,
                ),
              ),

              const SizedBox(width: 12),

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
                        fontSize: 17,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 4),

                    const Text(
                      'O TEU DESEMPENHO',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 9,
                        fontFamily: 'monospace',
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          const Divider(color: _borderColor),

          const SizedBox(height: 8),

          Text(
            hasRanking
                ? '${entry.rank}.º LUGAR'
                : 'SEM CLASSIFICAÇÃO',
            style: TextStyle(
              color: color,
              fontSize: 20,
              fontFamily: 'monospace',
              fontWeight: FontWeight.w900,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'MELHOR PONTUAÇÃO',
            style: TextStyle(
              color: _muted,
              fontSize: 10,
              fontFamily: 'monospace',
              letterSpacing: 1,
            ),
          ),

          const SizedBox(height: 4),

          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              hasRanking
                  ? '${entry.bestScore} PTS'
                  : '— PTS',
              style: const TextStyle(
                color: _gold,
                fontSize: 24,
                fontWeight: FontWeight.w900,
                fontFamily: 'monospace',
              ),
            ),
          ),

          if (!hasRanking) ...[
            const SizedBox(height: 10),

            const Text(
              'Conclui um turno com pontuação '
                  'registada para entrares no ranking.',
              style: TextStyle(
                color: _muted,
                fontSize: 11,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return const _RankingPanel(
      child: Padding(
        padding: EdgeInsets.symmetric(
          vertical: 16,
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.assignment_outlined,
                color: _muted,
                size: 38,
              ),

              SizedBox(height: 12),

              Text(
                'SEM PONTUAÇÕES REGISTADAS',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _cream,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'monospace',
                  letterSpacing: 1,
                ),
              ),

              SizedBox(height: 8),

              Text(
                'Sobrevive ao turno e conquista '
                    'o teu lugar.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _muted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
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
            'A CONSULTAR CLASSIFICAÇÕES...',
            textAlign: TextAlign.center,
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
                fontSize: 15,
                fontFamily: 'monospace',
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Não foi possível carregar o ranking.\n'
                  'Verifica a ligação à Internet.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _muted,
                fontSize: 12,
              ),
            ),

            const SizedBox(height: 16),

            OutlinedButton.icon(
              onPressed: _refresh,
              icon: const Icon(Icons.refresh_rounded),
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

  Widget _buildRankingContent({
    required List<LeaderboardEntry> entries,
    required String? myId,
    required String username,
  }) {
    final rankedEntries =
    List<LeaderboardEntry>.of(entries)
      ..sort((a, b) => a.rank.compareTo(b.rank));

    LeaderboardEntry? myEntry;

    for (final entry in rankedEntries) {
      if (entry.playerId == myId) {
        myEntry = entry;
        break;
      }
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final wideLayout =
            constraints.maxWidth >= 650;

        final padding =
        wideLayout ? 20.0 : 16.0;

        final podium = Column(
          crossAxisAlignment:
          CrossAxisAlignment.stretch,
          children: [
            _buildSectionTitle(
              'MELHORES FUNCIONÁRIOS',
            ),

            _buildPodium(
              rankedEntries,
              myId,
            ),
          ],
        );

        final myRanking = Column(
          crossAxisAlignment:
          CrossAxisAlignment.stretch,
          children: [
            _buildSectionTitle(
              'A TUA CLASSIFICAÇÃO',
            ),

            _buildMyRanking(
              myEntry,
              username,
            ),
          ],
        );

        return RefreshIndicator(
          onRefresh: _refresh,
          color: _gold,
          backgroundColor: _panelColor,
          child: CustomScrollView(
            physics:
            const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  padding,
                  padding,
                  padding,
                  0,
                ),
                sliver: SliverToBoxAdapter(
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
                              flex: 3,
                              child: podium,
                            ),

                            const SizedBox(width: 18),

                            Expanded(
                              flex: 2,
                              child: myRanking,
                            ),
                          ],
                        )
                      else ...[
                        podium,

                        const SizedBox(height: 18),

                        myRanking,
                      ],

                      const SizedBox(height: 20),

                      _buildSectionTitle(
                        'QUADRO DE DESEMPENHO',
                      ),

                      if (rankedEntries.isNotEmpty)
                        Padding(
                          padding:
                          const EdgeInsets.only(
                            bottom: 12,
                          ),
                          child: Text(
                            '${rankedEntries.length} '
                                'FUNCIONÁRIO(S) CLASSIFICADO(S)',
                            style: const TextStyle(
                              color: _muted,
                              fontSize: 10,
                              fontFamily: 'monospace',
                              letterSpacing: 1,
                            ),
                          ),
                        ),

                      if (rankedEntries.isEmpty)
                        _buildEmptyState(),
                    ],
                  ),
                ),
              ),

              if (rankedEntries.isNotEmpty)
                SliverPadding(
                  padding: EdgeInsets.symmetric(
                    horizontal: padding,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                          (context, index) {
                        final entry =
                        rankedEntries[index];

                        return Padding(
                          padding:
                          const EdgeInsets.only(
                            bottom: 8,
                          ),
                          child: _LeaderboardRow(
                            entry: entry,
                            isMe:
                            entry.playerId == myId,
                          ),
                        );
                      },
                      childCount: rankedEntries.length,
                    ),
                  ),
                ),

              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(padding),
                  child: const Column(
                    children: [
                      Divider(
                        color: _borderColor,
                      ),

                      SizedBox(height: 8),

                      Text(
                        'DOCUMENTO INTERNO · '
                            'DESEMPENHO OPERACIONAL',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _muted,
                          fontSize: 9,
                          fontFamily: 'monospace',
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile =
        context.watch<AuthProvider>().profile;

    final myId = profile?.id;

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
          child: FutureBuilder<List<LeaderboardEntry>>(
            future: _future,
            builder: (context, snap) {
              final loading =
                  snap.connectionState ==
                      ConnectionState.waiting;

              Widget content;

              if (loading && !snap.hasData) {
                content = _buildLoading();
              } else if (snap.hasError) {
                content = _buildError();
              } else {
                content = _buildRankingContent(
                  entries: snap.data ?? [],
                  myId: myId,
                  username:
                  profile?.username ??
                      'Funcionário',
                );
              }

              return Column(
                children: [
                  _buildHeader(loading),

                  Expanded(
                    child: content,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PodiumPlace extends StatelessWidget {
  final int rank;
  final List<LeaderboardEntry> entries;
  final String? myId;
  final double height;

  const _PodiumPlace({
    required this.rank,
    required this.entries,
    required this.myId,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    final entry =
    entries.isNotEmpty ? entries.first : null;

    final isMe =
        entry != null && entry.playerId == myId;

    final color = _rankColor(rank);

    final String medal;

    switch (rank) {
      case 1:
        medal = 'OURO';
        break;
      case 2:
        medal = 'PRATA';
        break;
      default:
        medal = 'BRONZE';
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: rank == 1 ? 46 : 38,
          height: rank == 1 ? 46 : 38,
          decoration: BoxDecoration(
            color: color.withValues(
              alpha: 0.10,
            ),
            shape: BoxShape.circle,
            border: Border.all(
              color: color.withValues(
                alpha: 0.6,
              ),
            ),
          ),
          child: Icon(
            rank == 1
                ? Icons.emoji_events_rounded
                : Icons.military_tech_rounded,
            color: color,
            size: rank == 1 ? 28 : 23,
          ),
        ),

        const SizedBox(height: 8),

        Text(
          entry == null
              ? 'Por classificar'
              : isMe
              ? '${entry.username} (tu)'
              : entry.username,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: entry == null
                ? _muted
                : _cream,
            fontSize: 10,
            fontFamily: 'monospace',
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 4),

        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            entry == null
                ? '— PTS'
                : '${entry.bestScore} PTS',
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontFamily: 'monospace',
              fontWeight: FontWeight.bold,
            ),
          ),
        ),

        if (entries.length > 1)
          Text(
            '+${entries.length - 1} em empate',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _muted,
              fontSize: 9,
            ),
          ),

        const SizedBox(height: 8),

        Container(
          height: height,
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                color.withValues(alpha: 0.20),
                const Color(0xFF17131B),
              ],
            ),
            borderRadius:
            BorderRadius.circular(4),
            border: Border.all(
              color: color.withValues(
                alpha: 0.75,
              ),
            ),
            boxShadow: [
              if (rank == 1 && entry != null)
                BoxShadow(
                  color: _gold.withValues(
                    alpha: 0.15,
                  ),
                  blurRadius: 16,
                ),
            ],
          ),
          child: Column(
            mainAxisAlignment:
            MainAxisAlignment.center,
            children: [
              Text(
                '$rank.º',
                style: TextStyle(
                  color: color,
                  fontFamily: 'monospace',
                  fontSize: rank == 1 ? 30 : 23,
                  fontWeight: FontWeight.w900,
                ),
              ),

              const SizedBox(height: 3),

              Text(
                medal,
                style: TextStyle(
                  color: color,
                  fontSize: 9,
                  fontFamily: 'monospace',
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  final LeaderboardEntry entry;
  final bool isMe;

  const _LeaderboardRow({
    required this.entry,
    required this.isMe,
  });

  @override
  Widget build(BuildContext context) {
    final rankColor = _rankColor(entry.rank);

    return _RankingPanel(
      highlighted: isMe,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: rankColor.withValues(
                alpha: 0.10,
              ),
              borderRadius:
              BorderRadius.circular(4),
              border: Border.all(
                color: rankColor.withValues(
                  alpha: 0.45,
                ),
              ),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${entry.rank}.º',
                style: TextStyle(
                  color: rankColor,
                  fontSize: 17,
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

          const SizedBox(width: 12),

          if (entry.rank >= 1 && entry.rank <= 3) ...[
            Icon(
              entry.rank == 1
                  ? Icons.emoji_events_rounded
                  : Icons.military_tech_rounded,
              color: rankColor,
              size: 22,
            ),

            const SizedBox(width: 8),
          ],

          Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Text(
                  entry.username,
                  maxLines: 1,
                  overflow:
                  TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isMe ? _gold : _cream,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  isMe
                      ? 'O TEU REGISTO'
                      : 'FUNCIONÁRIO CLASSIFICADO',
                  style: TextStyle(
                    color: isMe ? _gold : _muted,
                    fontSize: 9,
                    fontFamily: 'monospace',
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${entry.bestScore} PTS',
                style: TextStyle(
                  color: isMe ? _gold : rankColor,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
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

class _RankingPanel extends StatelessWidget {
  final Widget child;
  final bool highlighted;

  const _RankingPanel({
    required this.child,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: highlighted
            ? const Color(0xFF27201F)
            : _panelColor,
        borderRadius:
        BorderRadius.circular(5),
        border: Border.all(
          color: highlighted
              ? _gold.withValues(alpha: 0.75)
              : _borderColor,
        ),
      ),
      child: child,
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