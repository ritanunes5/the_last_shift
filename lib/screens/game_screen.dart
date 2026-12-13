import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:share_plus/share_plus.dart';

import '../game/the_last_shift_game.dart';
import '../game/animatronic.dart';
import '../game/night_timer.dart';
import '../game/power_system.dart';
import '../game/night_difficulty.dart';
import '../game/admin_test_config.dart';
import '../services/game_result_service.dart';
import '../services/game_audio_service.dart';
import 'security_cameras_screen.dart';
import 'night_task_screen.dart';
import '../game/game_balance_settings.dart';

class GameScreen extends StatefulWidget {
  final String characterAsset;
  final int nightId;
  final int nightNumber;
  final AdminTestConfig? testConfig;
  final GameBalanceSettings balanceSettings;

  const GameScreen({
    super.key,
    required this.characterAsset,
    this.nightId = 1,
    this.nightNumber = 1,
    this.testConfig,
    this.balanceSettings = const GameBalanceSettings(),
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late TheLastShiftGame game;
  late final AnimationController _roomFade;
  late final NightTimer _nightTimer;
  late final PowerSystem _powerSystem;
  late final Listenable _hudUpdates;

  int _lastPowerSecond = 0;
  late final NightDifficulty _difficulty;

  final GameResultService _resultService = GameResultService();

  final GameAudioService _gameAudio = GameAudioService();
  late String _matchId;
  bool _resultSaving = false;
  bool _resultSaved = false;
  bool _resultFailed = false;

  bool _isPaused = false;
  bool _isNearExit = false;
  bool _isTransitioning = false;
  bool _isNearDesk = false;
  bool _areCamerasOpen = false;
  bool _hasWon = false;
  AnimatronicType? _caughtBy;
  bool _showJumpscare = false;

  final Set<NightTask> _completedTasks = {};
  NightTask? _activeTask;
  String? _taskNotice;
  int _taskNoticeVersion = 0;
  Timer? _taskProximityTimer;
  NightTask? _nearTask;
  bool _taskPanelMinimized = false;
  final Map<NightTask, Stopwatch> _taskTimers = {};
  final Map<NightTask, int> _taskBonuses = {};

  static const _taskSpots = <_TaskSpot>[
    _TaskSpot(
      NightTask.cleaning,
      GameRoom.partyRoom,
      Offset(0.35, 0.82),
      'Sala de festas · mesa esquerda',
    ),
    _TaskSpot(
      NightTask.cleaning2,
      GameRoom.partyRoom,
      Offset(0.61, 0.945),
      'Sala de festas · mesa central',
    ),
    _TaskSpot(
      NightTask.cleaning3,
      GameRoom.partyRoom,
      Offset(0.85, 0.82),
      'Sala de festas · mesa direita',
    ),
    _TaskSpot(
      NightTask.orders,
      GameRoom.partyRoom,
      Offset(0.81, 0.95),
      'Sala de festas · zona direita, à frente',
    ),
    _TaskSpot(
      NightTask.wires,
      GameRoom.hallway,
      Offset(0.70, 0.77),
      'Corredor · quadro elétrico',
    ),
    _TaskSpot(
      NightTask.breakers,
      GameRoom.hallway,
      Offset(0.60, 0.86),
      'Corredor · zona central, à frente',
    ),
    _TaskSpot(
      NightTask.cameras,
      GameRoom.securityOffice,
      Offset(0.40, 0.80),
      'Escritório · monitores',
    ),
    _TaskSpot(
      NightTask.terminal,
      GameRoom.securityOffice,
      Offset(0.74, 0.81),
      'Escritório · lado direito da secretária',
    ),
  ];

  int get _taskScore => _completedTasks.fold<int>(
    0,
    (total, task) =>
        total + NightTaskScreen.pointsFor(task) + (_taskBonuses[task] ?? 0),
  );
  Timer? _jumpscareTimer;

  bool get _hasEnded => _hasWon || _caughtBy != null;
  bool _appIsActive = true;

  bool get _controlsAvailable =>
      _activeTask == null &&
      !_isPaused &&
      !_isTransitioning &&
      !_areCamerasOpen &&
      !_hasEnded;

  void _playFreddyLaugh(GameRoom freddyRoom) {
    if (!mounted ||
        !_appIsActive ||
        _isPaused ||
        _hasEnded ||
        (widget.testConfig == null && widget.nightNumber != 3)) {
      return;
    }

    final distance = (freddyRoom.index - game.currentRoom.index).abs();

    final int level;
    final double volume;

    if (distance == 0) {
      level = 3;
      volume = 0.85;
    } else if (distance == 1) {
      level = 2;
      volume = 0.50;
    } else {
      level = 1;
      volume = 0.25;
    }

    if (widget.testConfig?.debugLogs == true) {
      debugPrint(
        '[TESTE FREDDY] '
        'Sala Freddy: ${freddyRoom.name} | '
        'Sala jogador: ${game.currentRoom.name} | '
        'Riso: $level | Volume: ${(volume * 100).round()}%',
      );
    }

    unawaited(_gameAudio.playFreddyLaugh(level: level, volume: volume));
  }

  TheLastShiftGame _createGame() {
    return TheLastShiftGame(
      characterAsset: widget.characterAsset,
      difficulty: _difficulty,
      testConfig: widget.testConfig,
      onPlayerCaught: _handlePlayerCaught,
      onFreddyLaugh: _playFreddyLaugh,
      onExitProximityChanged: (nearby) {
        if (!mounted || _isNearExit == nearby) return;

        setState(() {
          _isNearExit = nearby;
        });
      },
      onDeskProximityChanged: (nearby) {
        if (!mounted || _isNearDesk == nearby) return;

        setState(() {
          _isNearDesk = nearby;
        });
      },
    )..setEmergencyLights(_powerSystem.emergencyLightsOn);
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);
    _matchId = _resultService.createMatchId();

    _roomFade = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
      reverseDuration: const Duration(milliseconds: 350),
    );

    _nightTimer = NightTimer(
      unlimitedTime: widget.testConfig?.unlimitedTime ?? false,
    );

    _difficulty = widget.balanceSettings.applyTo(
      NightDifficulty.forNight(widget.nightNumber),
    );

    _powerSystem = PowerSystem(
      consumptionMultiplier: _difficulty.energyMultiplier,
    );

    _hudUpdates = Listenable.merge([_nightTimer, _powerSystem]);

    _nightTimer.addListener(_onNightTimerChanged);

    game = _createGame();

    _powerSystem.addListener(_syncEmergencyLights);

    // Atualiza o indicador quando o guarda entra ou sai de uma zona.
    _taskProximityTimer = Timer.periodic(const Duration(milliseconds: 80), (_) {
      if (!mounted || !_appIsActive || !_controlsAvailable) return;
      final nearby = _taskAtPlayer();
      if (nearby != _nearTask) {
        setState(() => _nearTask = nearby);
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        if (_appIsActive && !_isPaused && !_hasEnded) {
          unawaited(_gameAudio.setActive(true));
          _nightTimer.start();
        }
      }
    });
  }

  void _syncEmergencyLights() {
    game.setEmergencyLights(_powerSystem.emergencyLightsOn);

    _gameAudio.updatePowerState(
      hasPower: _powerSystem.hasPower,
      camerasOpen: _powerSystem.camerasOpen,
    );
  }

  void _toggleFlashlight() {
    if (!_controlsAvailable) return;

    setState(() {
      game.toggleFlashlight();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appIsActive = state == AppLifecycleState.resumed;

    if (!_appIsActive) {
      game.stopMoving();
      unawaited(_gameAudio.suspend());
      _nightTimer.pause();
      return;
    }

    if (!_isPaused && !_hasEnded) {
      unawaited(_gameAudio.setActive(true));
      _nightTimer.resume();
    }
  }

  void _onNightTimerChanged() {
    if (!mounted || _hasEnded) return;

    final elapsedSeconds = _nightTimer.elapsedSeconds;

    final deltaSeconds = elapsedSeconds - _lastPowerSecond;

    _lastPowerSecond = elapsedSeconds;

    if (deltaSeconds > 0 && widget.testConfig?.infiniteEnergy != true) {
      _powerSystem.update(deltaSeconds.toDouble());
    }

    if (!_powerSystem.hasPower && _areCamerasOpen) {
      _closeCameras();
    }

    if (!_nightTimer.isFinished) return;

    unawaited(_gameAudio.suspend());

    game.stopMoving();
    game.player?.setMotion(0, 0);
    game.pauseEngine();

    _powerSystem.setCamerasOpen(false);

    setState(() {
      _hasWon = true;
      _activeTask = null;
      _areCamerasOpen = false;
      _isPaused = false;
    });
    unawaited(_saveGameResult());
  }

  // O UUID e os dados permanecem iguais em todas as tentativas de envio.
  Future<void> _saveGameResult() async {
    if (widget.testConfig != null) {
      if (mounted) {
        setState(() {
          _resultSaved = true;
          _resultSaving = false;
          _resultFailed = false;
        });
      }

      return;
    }
    if (!mounted || !_hasEnded || _resultSaving || _resultSaved) {
      return;
    }

    final matchId = _matchId;
    final score = _taskScore;
    final tasksCompleted = _completedTasks.length;
    final survived = _hasWon;

    setState(() {
      _resultSaving = true;
      _resultFailed = false;
    });

    try {
      await _resultService
          .submitGameResult(
            matchId: matchId,
            nightId: widget.nightId,
            score: score,
            tasksCompleted: tasksCompleted,
            survived: survived,
          )
          .timeout(const Duration(seconds: 20));

      if (!mounted || matchId != _matchId) return;
      setState(() {
        _resultSaved = true;
        _resultSaving = false;
      });
    } catch (error) {
      debugPrint('Erro ao guardar resultado: $error');
      if (!mounted || matchId != _matchId) return;
      setState(() {
        _resultSaving = false;
        _resultFailed = true;
      });
    }
  }

  // Evita abandonar inadvertidamente um resultado ainda não confirmado.
  Future<bool> _canLeaveResult() async {
    if (widget.testConfig != null || !_hasEnded || _resultSaved) return true;
    if (_resultSaving) return false;

    return _showConfirmation(
      title: 'Resultado por confirmar',
      message:
          'O servidor ainda não confirmou o registo da partida. '
          'Podes tentar guardar novamente antes de sair.',
      confirmText: 'Sair sem confirmação',
    );
  }

  Future<void> _shareScore() async {
    if (widget.testConfig != null || !_hasEnded || !_resultSaved) {
      return;
    }

    final result = _hasWon
        ? 'Sobrevivi à Noite ${widget.nightNumber}!'
        : 'Tentei sobreviver à Noite ${widget.nightNumber}!';

    final message =
        'THE LAST SHIFT\n\n'
        '$result\n\n'
        'Pontuação: $_taskScore pontos\n'
        'Tarefas concluídas: '
        '${_completedTasks.length}/${NightTaskScreen.totalTasks}\n\n'
        'Consegues superar o meu recorde?';

    try {
      await SharePlus.instance.share(
        ShareParams(
          text: message,
          subject: 'O meu resultado no The Last Shift',
        ),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível partilhar a pontuação.'),
        ),
      );
    }
  }

  Widget _buildResultSummary() {
    if (widget.testConfig != null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'PARTIDA DE TESTE',
            style: TextStyle(
              color: Color(0xFFE0B34C),
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$_taskScore PTS',
            style: const TextStyle(color: Colors.white, fontSize: 25),
          ),
          const SizedBox(height: 8),
          const Text(
            'Resultado nao registado no Supabase.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70),
          ),
        ],
      );
    }
    final bonus = _taskBonuses.values.fold<int>(0, (sum, value) => sum + value);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.black45,
        border: Border.all(color: const Color(0xFF554831)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'PONTUAÇÃO FINAL',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 11,
              letterSpacing: 1.2,
            ),
          ),
          Text(
            '$_taskScore PTS',
            style: const TextStyle(
              color: Color(0xFFE0B34C),
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            'Tarefas: ${_completedTasks.length}/${NightTaskScreen.totalTasks}'
            '  ·  Bónus: +$bonus',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 8),
          if (_resultSaving) ...[
            const LinearProgressIndicator(minHeight: 3),
            const SizedBox(height: 6),
            const Text(
              'A guardar resultado...',
              style: TextStyle(color: Colors.white70, fontSize: 11),
            ),
          ] else if (_resultSaved)
            const Text(
              'Resultado guardado no Supabase',
              style: TextStyle(color: Color(0xFF91C99B), fontSize: 11),
            )
          else if (_resultFailed) ...[
            const Text(
              'Não foi possível confirmar o registo.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFFE57373), fontSize: 11),
            ),
            TextButton.icon(
              onPressed: _saveGameResult,
              icon: const Icon(Icons.sync),
              label: const Text('TENTAR GUARDAR NOVAMENTE'),
            ),
          ],
        ],
      ),
    );
  }

  // O guarda usa a posição dos pés, na escala normalizada da sala.
  NightTask? _taskAtPlayer() {
    final guard = game.player;
    if (guard == null || game.size.x <= 0 || game.size.y <= 0) {
      return null;
    }

    final feet = Offset(
      guard.position.x / game.size.x,
      guard.position.y / game.size.y,
    );
    NightTask? nearest;
    double best = 1.0;

    for (final spot in _taskSpots) {
      if (spot.room != game.currentRoom ||
          _completedTasks.contains(spot.task)) {
        continue;
      }

      // Elipse de proximidade: pequena zona em redor do ponto no chão.
      final dx = (feet.dx - spot.position.dx) / 0.055;
      final dy = (feet.dy - spot.position.dy) / 0.055;
      final distance = dx * dx + dy * dy;
      if (distance <= best) {
        best = distance;
        nearest = spot.task;
      }
    }
    return nearest;
  }

  void _openTask() {
    if (!_controlsAvailable || game.player == null) return;

    // Volta a verificar a posição real ao carregar no botão.
    final task = _taskAtPlayer();
    if (task == null) return;

    game.stopMoving();
    game.player?.setMotion(0, 0);

    setState(() {
      _activeTask = task;
      _taskTimers.putIfAbsent(task, () => Stopwatch()..start());
    });
  }

  void _closeTask() {
    if (!mounted || _activeTask == null) return;

    setState(() {
      _activeTask = null;
    });
  }

  void _completeTask() {
    final task = _activeTask;
    if (!mounted ||
        _hasEnded ||
        task == null ||
        _completedTasks.contains(task)) {
      return;
    }

    final points = NightTaskScreen.pointsFor(task);
    final timer = _taskTimers.remove(task);
    timer?.stop();
    final bonus = timer == null
        ? 0
        : NightTaskScreen.bonusFor(task, timer.elapsed);
    final version = ++_taskNoticeVersion;

    setState(() {
      _completedTasks.add(task);
      _activeTask = null;
      _nearTask = null;
      _taskBonuses[task] = bonus;
      _taskNotice = 'CONCLUÍDA +$points · BÓNUS +$bonus';
    });

    Future<void>.delayed(const Duration(seconds: 2), () {
      if (!mounted || version != _taskNoticeVersion) return;
      setState(() {
        _taskNotice = null;
      });
    });
  }

  Widget _buildTaskListPanel() {
    const gold = Color(0xFFD4B468);
    const green = Color(0xFF91C99B);
    final nearby = _taskAtPlayer();

    return Positioned(
      top: 76,
      right: 18,
      bottom: 132,
      child: Align(
        alignment: Alignment.topRight,
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: _taskPanelMinimized ? 170 : 248,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xD908070D),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: gold.withValues(alpha: .55)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: () => setState(() {
                    _taskPanelMinimized = !_taskPanelMinimized;
                  }),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.assignment_outlined,
                        color: gold,
                        size: 15,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'TAREFAS ${_completedTasks.length}/${NightTaskScreen.totalTasks}',
                          style: const TextStyle(
                            color: gold,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Icon(
                        _taskPanelMinimized ? Icons.add : Icons.remove,
                        color: gold,
                        size: 20,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                LinearProgressIndicator(
                  value: _completedTasks.length / NightTaskScreen.totalTasks,
                  color: green,
                  backgroundColor: Colors.white12,
                  minHeight: 3,
                ),
                const SizedBox(height: 4),
                Text(
                  '$_taskScore PTS',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (_taskNotice != null)
                  Text(
                    _taskNotice!,
                    style: const TextStyle(color: green, fontSize: 9),
                  ),
                if (!_taskPanelMinimized)
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          for (final spot in _taskSpots)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    _completedTasks.contains(spot.task)
                                        ? Icons.check_circle_outline
                                        : Icons.radio_button_unchecked,
                                    size: 13,
                                    color: _completedTasks.contains(spot.task)
                                        ? green
                                        : nearby == spot.task
                                        ? gold
                                        : Colors.white54,
                                  ),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          NightTaskScreen.titleFor(spot.task),
                                          style: TextStyle(
                                            fontSize: 10,
                                            color:
                                                _completedTasks.contains(
                                                  spot.task,
                                                )
                                                ? green
                                                : nearby == spot.task
                                                ? gold
                                                : Colors.white,
                                            decoration:
                                                _completedTasks.contains(
                                                  spot.task,
                                                )
                                                ? TextDecoration.lineThrough
                                                : null,
                                          ),
                                        ),
                                        Text(
                                          spot.label,
                                          style: const TextStyle(
                                            color: Colors.white54,
                                            fontSize: 9,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTaskInteractButton() {
    final task = _taskAtPlayer();
    if (task == null) return const SizedBox.shrink();
    return Positioned(
      right: 20,
      bottom: (_isNearExit || _isNearDesk) ? 76 : 18,
      child: OutlinedButton.icon(
        onPressed: _openTask,
        icon: const Icon(Icons.handyman_outlined, size: 18),
        label: const Text('INTERAGIR'),
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFFD4B468),
          backgroundColor: Colors.black87,
          side: const BorderSide(color: Color(0xFFD4B468)),
        ),
      ),
    );
  }

  void _handlePlayerCaught(AnimatronicType type) {
    if (!mounted || _hasEnded) return;

    unawaited(_gameAudio.playJumpscare(type));
    _nightTimer.pause();

    game.stopMoving();
    game.player?.setMotion(0, 0);
    game.pauseEngine();

    _powerSystem.setCamerasOpen(false);

    setState(() {
      _caughtBy = type;
      _activeTask = null;
      _showJumpscare = true;
      _areCamerasOpen = false;
      _isPaused = false;
    });
    unawaited(_saveGameResult());

    _jumpscareTimer?.cancel();

    _jumpscareTimer = Timer(const Duration(milliseconds: 1500), () {
      if (!mounted) return;

      unawaited(_gameAudio.suspend());

      setState(() {
        _showJumpscare = false;
      });
    });
  }

  void _openCameras() {
    if (!_controlsAvailable ||
        !game.isInOffice ||
        !game.isNearDesk ||
        !_powerSystem.hasPower) {
      return;
    }

    game.stopMoving();
    game.player?.setMotion(0, 0);

    _powerSystem.setCamerasOpen(true);

    setState(() {
      _areCamerasOpen = true;
    });
  }

  void _closeCameras() {
    if (!_areCamerasOpen) return;

    game.stopMoving();

    _powerSystem.setCamerasOpen(false);

    setState(() {
      _areCamerasOpen = false;
      _isNearDesk = game.isNearDesk;
    });
  }

  void _handleMovement(double x, double y) {
    if (!_controlsAvailable) {
      game.stopMoving();
      return;
    }

    game.setMovement(x, y);
  }

  void _pauseGame() {
    if (!_controlsAvailable) return;

    game.stopMoving();
    game.pauseEngine();

    setState(() {
      _isPaused = true;
    });

    unawaited(_gameAudio.suspend());
    _nightTimer.pause();
  }

  void _resumeGame() {
    if (_isTransitioning || _areCamerasOpen || _hasEnded) {
      return;
    }

    game.stopMoving();
    game.resumeEngine();

    setState(() {
      _isPaused = false;
    });

    if (_appIsActive) {
      unawaited(_gameAudio.setActive(true));
      _nightTimer.resume();
    }
  }

  Future<bool> _showConfirmation({
    required String title,
    required String message,
    required String confirmText,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFF211C28),
          title: Text(
            title,
            style: const TextStyle(
              color: Color(0xFFE0B34C),
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(message, style: const TextStyle(color: Colors.white70)),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text(
                'Cancelar',
                style: TextStyle(color: Colors.white70),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: Text(
                confirmText,
                style: const TextStyle(
                  color: Color(0xFFE57373),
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

  Future<void> _restartGame() async {
    if (_isTransitioning || _resultSaving) return;
    if (_hasEnded) {
      if (!await _canLeaveResult()) return;
    } else {
      final confirmed = await _showConfirmation(
        title: 'Reiniciar turno?',
        message: 'O progresso do turno atual será perdido.',
        confirmText: 'Reiniciar',
      );

      if (!mounted || !confirmed) return;
    }

    if (!mounted) return;

    game.stopMoving();
    game.pauseEngine();

    _jumpscareTimer?.cancel();
    _lastPowerSecond = 0;

    unawaited(_gameAudio.suspend());
    _nightTimer.reset();
    _powerSystem.reset();
    _roomFade.reset();

    setState(() {
      game = _createGame();

      _isPaused = false;
      _isNearExit = false;
      _isTransitioning = false;
      _isNearDesk = false;
      _areCamerasOpen = false;
      _hasWon = false;
      _caughtBy = null;
      _activeTask = null;
      _completedTasks.clear();
      _matchId = _resultService.createMatchId();
      _resultSaving = false;
      _resultSaved = false;
      _resultFailed = false;
      _taskTimers.clear();
      _taskBonuses.clear();
      _taskPanelMinimized = false;
      _nearTask = null;
      _taskNotice = null;
      _taskNoticeVersion++;
      _showJumpscare = false;
    });

    if (_appIsActive) {
      unawaited(_gameAudio.setActive(true));
      _nightTimer.start();
    }
  }

  Future<void> _interactWithExit() async {
    if (!_controlsAvailable || !game.isNearExit) {
      return;
    }

    game.stopMoving();
    game.pauseEngine();

    setState(() {
      _isTransitioning = true;
    });

    try {
      await _roomFade.forward(from: 0).orCancel;

      if (!mounted || _hasEnded) return;

      game.changeRoom();

      game.stopMoving();
      game.resumeEngine();

      setState(() {
        _isNearExit = game.isNearExit;
        _isNearDesk = game.isNearDesk;
      });

      await WidgetsBinding.instance.endOfFrame;

      if (!mounted || _hasEnded) return;

      await Future<void>.delayed(const Duration(milliseconds: 150));

      if (!mounted || _hasEnded) return;

      await _roomFade.reverse().orCancel;
    } on TickerCanceled {
      return;
    } finally {
      if (mounted) {
        game.stopMoving();

        if (!_hasEnded && !_isPaused) {
          game.resumeEngine();
        }

        setState(() {
          _isTransitioning = false;
        });
      }
    }
  }

  Future<void> _exitGame() async {
    if (_resultSaving) return;
    if (_hasEnded) {
      if (!await _canLeaveResult()) return;
    } else {
      final confirmed = await _showConfirmation(
        title: 'Sair do turno?',
        message: 'O progresso do turno atual será perdido.',
        confirmText: 'Sair',
      );

      if (!mounted || !confirmed) return;
    }

    if (!mounted) return;

    unawaited(_gameAudio.suspend());
    _nightTimer.pause();
    _powerSystem.setCamerasOpen(false);

    game.stopMoving();
    game.pauseEngine();

    context.go(widget.testConfig == null ? '/menu' : '/admin/test');
  }

  @override
  void dispose() {
    _taskProximityTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);

    _nightTimer.removeListener(_onNightTimerChanged);
    _powerSystem.removeListener(_syncEmergencyLights);

    _nightTimer.dispose();
    _powerSystem.dispose();

    game.stopMoving();
    game.pauseEngine();

    _jumpscareTimer?.cancel();
    _roomFade.dispose();
    unawaited(_gameAudio.dispose());

    super.dispose();
  }

  Widget _pauseMenuButton({
    required String text,
    required IconData icon,
    required VoidCallback? onPressed,
    required Color color,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 44,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 20),
        label: Text(
          text,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 0.8,
          ),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          backgroundColor: const Color(0xFF29242F),
          side: BorderSide(color: color.withValues(alpha: 0.65)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    );
  }

  Widget _buildPauseMenu() {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.82),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Container(
              width: 340,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: const Color(0xFF17131D),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFFE0B34C).withValues(alpha: 0.45),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'THE LAST SHIFT',
                    style: TextStyle(
                      color: Color(0xFFE0B34C),
                      fontSize: 12,
                      letterSpacing: 3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'JOGO EM PAUSA',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'O turno ainda não terminou...',
                    style: TextStyle(color: Colors.white54, fontSize: 13),
                  ),
                  const SizedBox(height: 20),
                  _pauseMenuButton(
                    text: 'CONTINUAR A JOGAR',
                    icon: Icons.play_arrow_rounded,
                    onPressed: _resumeGame,
                    color: const Color(0xFFE0B34C),
                  ),
                  const SizedBox(height: 10),
                  _pauseMenuButton(
                    text: 'REINICIAR TURNO',
                    icon: Icons.restart_alt_rounded,
                    onPressed: _restartGame,
                    color: Colors.white70,
                  ),
                  const SizedBox(height: 10),
                  _pauseMenuButton(
                    text: 'VOLTAR AO MENU',
                    icon: Icons.logout_rounded,
                    onPressed: _exitGame,
                    color: const Color(0xFFE57373),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Color get _energyColor {
    if (_powerSystem.energy <= 20) {
      return const Color(0xFFE57373);
    }

    if (_powerSystem.energy <= 50) {
      return const Color(0xFFE0B34C);
    }

    return const Color(0xFF91C99B);
  }

  Widget _buildClockPanel(Color clockColor) {
    return SizedBox(
      width: 86,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${widget.testConfig == null ? "NOITE" : "TESTE"} ${widget.nightNumber}',
            style: TextStyle(
              color: clockColor,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            _nightTimer.formattedTime,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 25,
              fontFamily: 'monospace',
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: _nightTimer.progress,
              minHeight: 4,
              backgroundColor: Colors.white12,
              valueColor: AlwaysStoppedAnimation<Color>(clockColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEnergyPanel() {
    return SizedBox(
      width: 100,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.battery_charging_full, size: 13, color: _energyColor),
              const SizedBox(width: 4),
              Text(
                'ENERGIA',
                style: TextStyle(
                  color: _energyColor,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            '${_powerSystem.percentage}%',
            style: TextStyle(
              color: _energyColor,
              fontSize: 25,
              fontFamily: 'monospace',
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: _powerSystem.progress,
              minHeight: 4,
              backgroundColor: Colors.white12,
              valueColor: AlwaysStoppedAnimation<Color>(_energyColor),
            ),
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              const Text(
                'USO',
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 6),
              ...List.generate(4, (index) {
                final active = index < _powerSystem.usageLevel;

                return Container(
                  width: 8,
                  height: 12,
                  margin: const EdgeInsets.only(right: 3),
                  decoration: BoxDecoration(
                    color: active ? _energyColor : Colors.white12,
                    borderRadius: BorderRadius.circular(2),
                  ),
                );
              }),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNightClock() {
    return Positioned(
      left: 20,
      top: 16,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _hudUpdates,
          builder: (context, child) {
            const clockColor = Color(0xFFE0B34C);

            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.80),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: clockColor.withValues(alpha: 0.65)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildClockPanel(clockColor),

                  const SizedBox(width: 14),

                  _buildEnergyPanel(),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildCameraStatusBar() {
    return Container(
      height: 44,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: const BoxDecoration(
        color: Color(0xFF0B100D),
        border: Border(top: BorderSide(color: Color(0xFF405247))),
      ),
      child: AnimatedBuilder(
        animation: _hudUpdates,
        builder: (context, child) {
          return FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${widget.testConfig == null ? "NOITE" : "TESTE"} ${widget.nightNumber}',
                  style: const TextStyle(
                    color: Color(0xFF91C99B),
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  _nightTimer.formattedTime,
                  style: const TextStyle(
                    color: Colors.white,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
                const SizedBox(width: 24),
                Icon(
                  Icons.battery_charging_full,
                  color: _energyColor,
                  size: 18,
                ),
                const SizedBox(width: 6),
                Text(
                  'ENERGIA ${_powerSystem.percentage}%',
                  style: TextStyle(
                    color: _energyColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(width: 24),
                const Text(
                  'USO',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 8),
                ...List.generate(4, (index) {
                  return Container(
                    width: 9,
                    height: 16,
                    margin: const EdgeInsets.only(right: 4),
                    decoration: BoxDecoration(
                      color: index < _powerSystem.usageLevel
                          ? _energyColor
                          : Colors.white12,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  );
                }),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildGameOverScreen() {
    final animatronic = _caughtBy!;

    if (_showJumpscare) {
      return Positioned.fill(
        child: ColoredBox(
          color: Colors.black,
          child: ClipRect(
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 1.0, end: 1.40),
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOutCubic,
              builder: (context, scale, child) {
                return Transform.scale(
                  scale: scale,
                  alignment: Alignment.topCenter,
                  child: child,
                );
              },
              child: SizedBox.expand(
                child: Image.asset(
                  'assets/images/animatronics/${animatronic.name}.png',
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  filterQuality: FilterQuality.none,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return _buildEndPanel(
      survived: false,
      capturedBy: animatronic.name.toUpperCase(),
    );
  }

  Widget _buildVictoryScreen() {
    return _buildEndPanel(survived: true);
  }

  // Painel final adaptado ao espaço disponível em modo horizontal.
  Widget _buildEndPanel({required bool survived, String? capturedBy}) {
    final accent = survived ? const Color(0xFFE0B34C) : const Color(0xFFE57373);

    return Positioned.fill(
      child: ColoredBox(
        color: Colors.black,
        child: SafeArea(
          minimum: const EdgeInsets.all(12),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 500;
              final panelWidth = constraints.maxWidth > 680
                  ? 680.0
                  : constraints.maxWidth;

              final details = Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    survived ? '06:00' : 'GAME OVER',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: survived ? Colors.white : accent,
                      fontSize: survived ? 42 : 29,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                      fontFamily: survived ? 'monospace' : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (survived)
                    Text(
                      'TURNO CONCLUÍDO!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: accent,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  const SizedBox(height: 6),
                  Text(
                    survived
                        ? 'Sobreviveste à noite.'
                        : 'Foste apanhado por $capturedBy.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    survived
                        ? 'Energia restante: ${_powerSystem.percentage}%'
                        : 'Hora da captura: ${_nightTimer.formattedTime}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: survived ? _energyColor : Colors.white54,
                      fontSize: 12,
                    ),
                  ),
                ],
              );

              final restartButton = _pauseMenuButton(
                text: survived ? 'JOGAR NOVAMENTE' : 'TENTAR NOVAMENTE',
                icon: Icons.restart_alt_rounded,
                onPressed: _resultSaving ? null : _restartGame,
                color: accent,
              );
              final menuButton = _pauseMenuButton(
                text: 'VOLTAR AO MENU',
                icon: Icons.logout_rounded,
                onPressed: _resultSaving ? null : _exitGame,
                color: Colors.white70,
              );

              return Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Container(
                    width: panelWidth,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF17131D),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: accent, width: 1.5),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'THE LAST SHIFT',
                          style: TextStyle(
                            color: accent,
                            fontSize: 11,
                            letterSpacing: 3,
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (wide)
                          Row(
                            children: [
                              Expanded(child: details),
                              const SizedBox(width: 14),
                              Expanded(child: _buildResultSummary()),
                            ],
                          )
                        else ...[
                          details,
                          const SizedBox(height: 10),
                          _buildResultSummary(),
                        ],
                        const SizedBox(height: 12),

                        if (widget.testConfig == null) ...[
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: _resultSaved ? _shareScore : null,
                              icon: const Icon(Icons.share_outlined),
                              label: const Text('PARTILHAR PONTUAÇÃO'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFE0B34C),
                                side: const BorderSide(
                                  color: Color(0xFFE0B34C),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],

                        if (wide)
                          Row(
                            children: [
                              Expanded(child: restartButton),
                              const SizedBox(width: 10),
                              Expanded(child: menuButton),
                            ],
                          )
                        else ...[
                          restartButton,
                          const SizedBox(height: 8),
                          menuButton,
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildFlashlightButton() {
    final isOn = game.isFlashlightOn;

    return Material(
      color: isOn
          ? const Color(0xFF514326)
          : Colors.black.withValues(alpha: 0.50),
      shape: const CircleBorder(),
      child: IconButton(
        onPressed: _toggleFlashlight,
        tooltip: isOn ? 'Desligar lanterna' : 'Ligar lanterna',
        icon: Icon(
          isOn ? Icons.flashlight_on : Icons.flashlight_off,
          color: isOn ? const Color(0xFFE0B34C) : Colors.white54,
          size: 28,
        ),
      ),
    );
  }

  Widget _buildCameraButton() {
    return Positioned(
      right: 20,
      bottom: 18,
      child: AnimatedBuilder(
        animation: _powerSystem,
        builder: (context, child) {
          final hasPower = _powerSystem.hasPower;

          final buttonColor = hasPower
              ? const Color(0xFF91C99B)
              : const Color(0xFFE57373);

          return OutlinedButton.icon(
            onPressed: hasPower ? _openCameras : null,
            icon: Icon(
              hasPower ? Icons.videocam_outlined : Icons.videocam_off_outlined,
              size: 24,
            ),
            label: Text(
              hasPower ? 'ACEDER ÀS CÂMARAS' : 'SEM ENERGIA',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: buttonColor,
              disabledForegroundColor: buttonColor,
              backgroundColor: Colors.black87,
              disabledBackgroundColor: Colors.black87,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              side: BorderSide(color: buttonColor),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop || _isTransitioning || _hasEnded) return;

        if (_activeTask != null) {
          _closeTask();
          return;
        }

        if (_areCamerasOpen) {
          _closeCameras();
          return;
        }

        if (_isPaused) {
          _resumeGame();
        } else {
          _pauseGame();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: AspectRatio(
                aspectRatio: 1672 / 941,
                child: GameWidget(key: ObjectKey(game), game: game),
              ),
            ),

            if (_controlsAvailable)
              Positioned(
                left: 20,
                bottom: 18,
                child: _VirtualJoystick(onDirectionChanged: _handleMovement),
              ),

            if (_controlsAvailable)
              Positioned(
                top: 16,
                right: 20,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildFlashlightButton(),

                    const SizedBox(width: 10),

                    Material(
                      color: Colors.black.withValues(alpha: 0.50),
                      shape: const CircleBorder(),
                      child: IconButton(
                        onPressed: _pauseGame,
                        tooltip: 'Pausar jogo',
                        icon: const Icon(
                          Icons.pause_rounded,
                          color: Color(0xFFE0B34C),
                          size: 28,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            if (_controlsAvailable && _isNearExit)
              Positioned(
                right: 20,
                bottom: 18,
                child: OutlinedButton.icon(
                  onPressed: _interactWithExit,
                  icon: const Icon(Icons.door_front_door_outlined, size: 24),
                  label: Text(
                    game.exitLabel,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFE0B34C),
                    backgroundColor: Colors.black87,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                    side: const BorderSide(color: Color(0xFFE0B34C)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),

            if (_controlsAvailable && _isNearDesk && !_isNearExit)
              _buildCameraButton(),

            if (_isPaused && !_hasEnded) _buildPauseMenu(),

            if (_areCamerasOpen && !_hasEnded)
              Positioned.fill(
                child: Column(
                  children: [
                    Expanded(
                      child: SecurityCamerasScreen(
                        game: game,
                        onClose: _closeCameras,
                      ),
                    ),
                    _buildCameraStatusBar(),
                  ],
                ),
              ),

            if (!_isPaused &&
                !_isTransitioning &&
                !_hasEnded &&
                !_areCamerasOpen)
              _buildNightClock(),

            if (_isTransitioning && !_hasEnded)
              Positioned.fill(
                child: FadeTransition(
                  opacity: _roomFade,
                  child: const ColoredBox(color: Colors.black),
                ),
              ),

            if (_hasWon) _buildVictoryScreen(),

            if (_controlsAvailable) _buildTaskListPanel(),

            if (_controlsAvailable) _buildTaskInteractButton(),

            if (_activeTask != null && !_hasEnded)
              Positioned.fill(
                child: NightTaskScreen(
                  key: ValueKey(_activeTask),
                  task: _activeTask!,
                  onComplete: _completeTask,
                  onClose: _closeTask,
                ),
              ),

            if (_caughtBy != null) _buildGameOverScreen(),
          ],
        ),
      ),
    );
  }
}

class _TaskSpot {
  const _TaskSpot(this.task, this.room, this.position, this.label);

  final NightTask task;
  final GameRoom room;
  final Offset position;
  final String label;
}

class _VirtualJoystick extends StatefulWidget {
  final Function(double, double) onDirectionChanged;

  const _VirtualJoystick({required this.onDirectionChanged});

  @override
  State<_VirtualJoystick> createState() => _VirtualJoystickState();
}

class _VirtualJoystickState extends State<_VirtualJoystick> {
  static const double radius = 30;

  static const Offset center = Offset(50, 50);

  Offset _direction = Offset.zero;

  void _updateDirection(Offset localPosition) {
    final offset = localPosition - center;
    final distance = offset.distance;

    final direction = distance > radius ? offset / distance : offset / radius;

    setState(() {
      _direction = direction;
    });

    widget.onDirectionChanged(direction.dx, direction.dy);
  }

  void _stopMoving() {
    setState(() {
      _direction = Offset.zero;
    });

    widget.onDirectionChanged(0, 0);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanStart: (details) {
        _updateDirection(details.localPosition);
      },
      onPanUpdate: (details) {
        _updateDirection(details.localPosition);
      },
      onPanEnd: (_) => _stopMoving(),
      onPanCancel: _stopMoving,
      child: SizedBox(
        width: 100,
        height: 100,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.28),
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFFE0B34C).withValues(alpha: 0.45),
                  width: 1.5,
                ),
              ),
            ),
            Transform.translate(
              offset: _direction * radius,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFFE0B34C).withValues(alpha: 0.75),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.4),
                      blurRadius: 5,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
