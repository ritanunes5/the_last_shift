import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/night.dart';
import '../services/night_service.dart';

class NightSelectionScreen extends StatefulWidget {
  const NightSelectionScreen({super.key});

  @override
  State<NightSelectionScreen> createState() => _NightSelectionScreenState();
}

class _NightSelectionScreenState extends State<NightSelectionScreen> {
  static const Color _gold = Color(0xFFE0B34C);
  static const Color _green = Color(0xFF91C99B);
  static const Color _red = Color(0xFFE57373);

  final NightService _service = NightService();

  List<Night> _nights = [];

  int _highestUnlockedNight = 1;
  int _completedNights = 0;

  bool _isLoading = true;
  bool _openingCharacterSelection = false;

  String? _error;

  @override
  void initState() {
    super.initState();
    _loadNights();
  }

  Future<void> _loadNights() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final nights = await _service.fetchNights();
      final progress = await _service.fetchProgress();

      if (!mounted) return;

      setState(() {
        _nights = nights;

        _highestUnlockedNight = progress['highest_unlocked_night'] as int? ?? 1;

        _completedNights = progress['completed_nights'] as int? ?? 0;

        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      debugPrint('Erro ao carregar noites: $error');

      setState(() {
        _error = 'Não foi possível carregar as noites.';
        _isLoading = false;
      });
    }
  }

  Color _difficultyColor(Night night) {
    switch (night.number) {
      case 1:
        return _green;

      case 2:
        return _gold;

      case 3:
        return _red;

      default:
        return Colors.white70;
    }
  }

  Future<void> _selectNight(Night night) async {
    if (night.number > _highestUnlockedNight || _openingCharacterSelection) {
      return;
    }

    setState(() {
      _openingCharacterSelection = true;
    });

    try {
      await context.push<void>('/select-character', extra: night);
    } finally {
      if (mounted) {
        setState(() {
          _openingCharacterSelection = false;
        });

        await _loadNights();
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

  Widget _buildNightCard(Night night) {
    final locked = night.number > _highestUnlockedNight;

    final completed = !locked && night.number <= _completedNights;

    final color = locked ? Colors.white38 : _difficultyColor(night);

    final String status;

    if (locked) {
      status = 'BLOQUEADA';
    } else if (completed) {
      status = 'CONCLUÍDA';
    } else {
      status = 'DESBLOQUEADA';
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xEE17131D),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.75), width: 1.5),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: 150,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                locked
                    ? Icons.lock_outline_rounded
                    : completed
                    ? Icons.check_circle_outline
                    : Icons.lock_open_rounded,
                color: color,
                size: 30,
              ),

              const SizedBox(height: 8),

              Text(
                'NOITE',
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 4,
                ),
              ),

              Text(
                '${night.number}',
                style: TextStyle(
                  color: color,
                  fontSize: 54,
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.w900,
                ),
              ),

              Text(
                night.difficulty.toUpperCase(),
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),

              const SizedBox(height: 12),

              Text(
                status,
                style: TextStyle(
                  color: completed ? _green : color,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),

              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: locked || _openingCharacterSelection
                      ? null
                      : () => _selectNight(night),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: color,
                    disabledForegroundColor: Colors.white24,
                    side: BorderSide(color: color),
                    backgroundColor: Colors.black54,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  child: Text(
                    locked
                        ? 'INDISPONÍVEL'
                        : completed
                        ? 'REPETIR'
                        : 'JOGAR',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: _gold));
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, style: const TextStyle(color: _red)),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _loadNights,
              child: const Text('TENTAR NOVAMENTE'),
            ),
          ],
        ),
      );
    }

    if (_nights.isEmpty) {
      return const Center(
        child: Text(
          'Não existem noites disponíveis.',
          style: TextStyle(color: Colors.white70),
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < _nights.length; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          Expanded(child: _buildNightCard(_nights[i])),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/scenarios/party_room.png',
            fit: BoxFit.cover,
            filterQuality: FilterQuality.none,
          ),

          Container(color: Colors.black.withValues(alpha: 0.78)),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: _returnToMenu,
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: _gold,
                        ),
                        tooltip: 'Voltar ao menu',
                      ),

                      const Expanded(
                        child: Column(
                          children: [
                            Text(
                              'THE LAST SHIFT',
                              style: TextStyle(
                                color: _gold,
                                fontSize: 10,
                                letterSpacing: 4,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'SELECIONAR NOITE',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                letterSpacing: 2,
                                fontWeight: FontWeight.w900,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ),
                      ),

                      IconButton(
                        onPressed: _isLoading ? null : _loadNights,
                        icon: const Icon(Icons.refresh_rounded, color: _gold),
                        tooltip: 'Atualizar progresso',
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  const Divider(color: Color(0xFF6D5932), height: 1),

                  const SizedBox(height: 12),

                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 720),
                        child: _buildContent(),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  const Text(
                    'SOBREVIVE ATÉ ÀS 06:00 PARA DESBLOQUEAR A PRÓXIMA NOITE',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white54,
                      fontSize: 10,
                      letterSpacing: 1,
                      fontWeight: FontWeight.bold,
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
}
