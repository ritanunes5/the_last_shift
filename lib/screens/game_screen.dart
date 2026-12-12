import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../game/the_last_shift_game.dart';
import '../game/animatronic.dart';
import '../game/night_timer.dart';
import '../game/power_system.dart';
import 'security_cameras_screen.dart';

class GameScreen extends StatefulWidget {
  final String characterAsset;

  const GameScreen({
    super.key,
    required this.characterAsset,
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

  bool _isPaused = false;
  bool _isNearExit = false;
  bool _isTransitioning = false;
  bool _isNearDesk = false;
  bool _areCamerasOpen = false;
  bool _hasWon = false;
  AnimatronicType? _caughtBy;
  bool _showJumpscare = false;
  Timer? _jumpscareTimer;

  bool get _hasEnded => _hasWon || _caughtBy != null;
  bool _appIsActive = true;

  bool get _controlsAvailable =>
      !_isPaused &&
          !_isTransitioning &&
          !_areCamerasOpen &&
          !_hasEnded;

  TheLastShiftGame _createGame() {
    return TheLastShiftGame(
      characterAsset: widget.characterAsset,
      onPlayerCaught: _handlePlayerCaught,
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

    _roomFade = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
      reverseDuration: const Duration(milliseconds: 350),
    );

    _nightTimer = NightTimer();
    _powerSystem = PowerSystem();

    _hudUpdates = Listenable.merge([
      _nightTimer,
      _powerSystem,
    ]);

    _nightTimer.addListener(_onNightTimerChanged);

    game = _createGame();

    _powerSystem.addListener(_syncEmergencyLights);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        if (_appIsActive && !_isPaused && !_hasEnded) {
          _nightTimer.start();
        }
      }
    });
  }

  void _syncEmergencyLights() {
    game.setEmergencyLights(
      _powerSystem.emergencyLightsOn,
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
      _nightTimer.pause();
      return;
    }

    if (!_isPaused && !_hasEnded) {
      _nightTimer.resume();
    }
  }

  void _onNightTimerChanged() {
    if (!mounted || _hasEnded) return;

    final elapsedSeconds = _nightTimer.elapsedSeconds;

    final deltaSeconds =
        elapsedSeconds - _lastPowerSecond;

    _lastPowerSecond = elapsedSeconds;

    if (deltaSeconds > 0) {
      _powerSystem.update(deltaSeconds.toDouble());
    }

    if (!_powerSystem.hasPower && _areCamerasOpen) {
      _closeCameras();
    }

    if (!_nightTimer.isFinished) return;

    game.stopMoving();
    game.player?.setMotion(0, 0);
    game.pauseEngine();

    _powerSystem.setCamerasOpen(false);

    setState(() {
      _hasWon = true;
      _areCamerasOpen = false;
      _isPaused = false;
    });
  }

  void _handlePlayerCaught(AnimatronicType type) {
    if (!mounted || _hasEnded) return;

    _nightTimer.pause();

    game.stopMoving();
    game.player?.setMotion(0, 0);
    game.pauseEngine();

    _powerSystem.setCamerasOpen(false);

    setState(() {
      _caughtBy = type;
      _showJumpscare = true;
      _areCamerasOpen = false;
      _isPaused = false;
    });

    _jumpscareTimer?.cancel();

    _jumpscareTimer = Timer(
      const Duration(milliseconds: 1500),
      () {
        if (!mounted) return;

        setState(() {
          _showJumpscare = false;
        });
      },
    );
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

    _nightTimer.pause();
  }

  void _resumeGame() {
    if (_isTransitioning ||
        _areCamerasOpen ||
        _hasEnded) {
      return;
    }

    game.stopMoving();
    game.resumeEngine();

    setState(() {
      _isPaused = false;
    });

    if (_appIsActive) {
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
          content: Text(
            message,
            style: const TextStyle(
              color: Colors.white70,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text(
                'Cancelar',
                style: TextStyle(
                  color: Colors.white70,
                ),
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
    if (_isTransitioning) return;

    if (!_hasEnded) {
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
      _showJumpscare = false;
    });

    if (_appIsActive) {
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

      await Future<void>.delayed(
        const Duration(milliseconds: 150),
      );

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
    if (!_hasEnded) {
      final confirmed = await _showConfirmation(
        title: 'Sair do turno?',
        message: 'O progresso do turno atual será perdido.',
        confirmText: 'Sair',
      );

      if (!mounted || !confirmed) return;
    }

    if (!mounted) return;

    _nightTimer.pause();
    _powerSystem.setCamerasOpen(false);

    game.stopMoving();
    game.pauseEngine();

    context.go('/menu');
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    _nightTimer.removeListener(_onNightTimerChanged);
    _powerSystem.removeListener(_syncEmergencyLights);

    _nightTimer.dispose();
    _powerSystem.dispose();

    game.stopMoving();
    game.pauseEngine();

    _jumpscareTimer?.cancel();
    _roomFade.dispose();

    super.dispose();
  }

  Widget _pauseMenuButton({
    required String text,
    required IconData icon,
    required VoidCallback onPressed,
    required Color color,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 44,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(
          icon,
          size: 20,
        ),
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
          side: BorderSide(
            color: color.withValues(alpha: 0.65),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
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
                  color: const Color(0xFFE0B34C)
                      .withValues(alpha: 0.45),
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
                    style: TextStyle(
                      color: Colors.white54,
                      fontSize: 13,
                    ),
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
            'NOITE 1',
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
              valueColor:
              AlwaysStoppedAnimation<Color>(
                clockColor,
              ),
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
              Icon(
                Icons.battery_charging_full,
                size: 13,
                color: _energyColor,
              ),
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
              valueColor:
              AlwaysStoppedAnimation<Color>(
                _energyColor,
              ),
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
              ...List.generate(
                4,
                    (index) {
                  final active =
                      index < _powerSystem.usageLevel;

                  return Container(
                    width: 8,
                    height: 12,
                    margin: const EdgeInsets.only(
                      right: 3,
                    ),
                    decoration: BoxDecoration(
                      color: active
                          ? _energyColor
                          : Colors.white12,
                      borderRadius:
                      BorderRadius.circular(2),
                    ),
                  );
                },
              ),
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
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: Colors.black.withValues(
                  alpha: 0.80,
                ),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: clockColor.withValues(
                    alpha: 0.65,
                  ),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment:
                CrossAxisAlignment.start,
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
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFF0B100D),
        border: Border(
          top: BorderSide(
            color: Color(0xFF405247),
          ),
        ),
      ),
      child: AnimatedBuilder(
        animation: _hudUpdates,
        builder: (context, child) {
          return FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'NOITE 1',
                  style: TextStyle(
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
                ...List.generate(
                  4,
                      (index) {
                    return Container(
                      width: 9,
                      height: 16,
                      margin: const EdgeInsets.only(
                        right: 4,
                      ),
                      decoration: BoxDecoration(
                        color:
                        index < _powerSystem.usageLevel
                            ? _energyColor
                            : Colors.white12,
                        borderRadius:
                        BorderRadius.circular(2),
                      ),
                    );
                  },
                ),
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
              tween: Tween<double>(
                begin: 1.0,
                end: 1.40,
              ),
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

    return Positioned.fill(
      child: ColoredBox(
        color: Colors.black,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Container(
              width: 350,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF17131D),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFF9E3535),
                  width: 1.5,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'THE LAST SHIFT',
                    style: TextStyle(
                      color: Color(0xFFB54A4A),
                      fontSize: 12,
                      letterSpacing: 4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'GAME OVER',
                    style: TextStyle(
                      color: Color(0xFFE57373),
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 3,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Foste apanhado por ${animatronic.name.toUpperCase()}.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Hora da captura: ${_nightTimer.formattedTime}',
                    style: const TextStyle(
                      color: Colors.white54,
                      fontFamily: 'monospace',
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 22),
                  _pauseMenuButton(
                    text: 'TENTAR NOVAMENTE',
                    icon: Icons.restart_alt_rounded,
                    onPressed: _restartGame,
                    color: const Color(0xFFE57373),
                  ),
                  const SizedBox(height: 10),
                  _pauseMenuButton(
                    text: 'VOLTAR AO MENU',
                    icon: Icons.logout_rounded,
                    onPressed: _exitGame,
                    color: Colors.white70,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVictoryScreen() {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.96),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Container(
              width: 350,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF17131D),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFFE0B34C),
                  width: 1.5,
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
                      letterSpacing: 4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '06:00',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 54,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'monospace',
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'TURNO CONCLUÍDO!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFFE0B34C),
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Sobreviveste à noite.',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Energia restante: '
                        '${_powerSystem.percentage}%',
                    style: TextStyle(
                      color: _energyColor,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Mas a pizzaria ainda guarda segredos...',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white54,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _pauseMenuButton(
                    text: 'JOGAR NOVAMENTE',
                    icon: Icons.restart_alt_rounded,
                    onPressed: _restartGame,
                    color: const Color(0xFFE0B34C),
                  ),
                  const SizedBox(height: 10),
                  _pauseMenuButton(
                    text: 'VOLTAR AO MENU',
                    icon: Icons.logout_rounded,
                    onPressed: _exitGame,
                    color: Colors.white70,
                  ),
                ],
              ),
            ),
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
        tooltip: isOn
            ? 'Desligar lanterna'
            : 'Ligar lanterna',
        icon: Icon(
          isOn
              ? Icons.flashlight_on
              : Icons.flashlight_off,
          color: isOn
              ? const Color(0xFFE0B34C)
              : Colors.white54,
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
              hasPower
                  ? Icons.videocam_outlined
                  : Icons.videocam_off_outlined,
              size: 24,
            ),
            label: Text(
              hasPower
                  ? 'ACEDER ÀS CÂMARAS'
                  : 'SEM ENERGIA',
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
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 14,
              ),
              side: BorderSide(
                color: buttonColor,
              ),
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
                child: GameWidget(
                  key: ObjectKey(game),
                  game: game,
                ),
              ),
            ),

            if (_controlsAvailable)
              Positioned(
                left: 20,
                bottom: 18,
                child: _VirtualJoystick(
                  onDirectionChanged: _handleMovement,
                ),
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
                      color: Colors.black.withValues(
                        alpha: 0.50,
                      ),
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
                  icon: const Icon(
                    Icons.door_front_door_outlined,
                    size: 24,
                  ),
                  label: Text(
                    game.exitLabel,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor:
                    const Color(0xFFE0B34C),
                    backgroundColor: Colors.black87,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                    side: const BorderSide(
                      color: Color(0xFFE0B34C),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius:
                      BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),

            if (_controlsAvailable &&
                _isNearDesk &&
                !_isNearExit)
              _buildCameraButton(),

            if (_isPaused && !_hasEnded)
              _buildPauseMenu(),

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
                  child: const ColoredBox(
                    color: Colors.black,
                  ),
                ),
              ),

            if (_hasWon)
              _buildVictoryScreen(),

            if (_caughtBy != null)
              _buildGameOverScreen(),
          ],
        ),
      ),
    );
  }
}

class _VirtualJoystick extends StatefulWidget {
  final Function(double, double) onDirectionChanged;

  const _VirtualJoystick({
    required this.onDirectionChanged,
  });

  @override
  State<_VirtualJoystick> createState() =>
      _VirtualJoystickState();
}

class _VirtualJoystickState
    extends State<_VirtualJoystick> {
  static const double radius = 30;

  static const Offset center = Offset(50, 50);

  Offset _direction = Offset.zero;

  void _updateDirection(Offset localPosition) {
    final offset = localPosition - center;
    final distance = offset.distance;

    final direction = distance > radius
        ? offset / distance
        : offset / radius;

    setState(() {
      _direction = direction;
    });

    widget.onDirectionChanged(
      direction.dx,
      direction.dy,
    );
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
                color: Colors.black.withValues(
                  alpha: 0.28,
                ),
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFFE0B34C)
                      .withValues(alpha: 0.45),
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
                  color: const Color(0xFFE0B34C)
                      .withValues(alpha: 0.75),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: 0.4,
                      ),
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