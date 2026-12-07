
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../game/the_last_shift_game.dart';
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
    with SingleTickerProviderStateMixin {
  late TheLastShiftGame game;
  late final AnimationController _roomFade;

  bool _isPaused = false;
  bool _isNearExit = false;
  bool _isTransitioning = false;
  bool _isNearDesk = false;
  bool _areCamerasOpen = false;

  bool get _controlsAvailable =>
      !_isPaused &&
          !_isTransitioning &&
          !_areCamerasOpen;

  static const MethodChannel _immersiveChannel =
  MethodChannel('the_last_shift/immersive');

  TheLastShiftGame _createGame() {
    return TheLastShiftGame(
      characterAsset: widget.characterAsset,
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
    );
  }

  @override
  void initState() {
    super.initState();

    _roomFade = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
      reverseDuration: const Duration(milliseconds: 350),
    );

    game = _createGame();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _setImmersiveMode(true);
      }
    });
  }

  Future<void> _setImmersiveMode(bool enabled) async {
    if (kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android) {
      return;
    }

    try {
      await _immersiveChannel.invokeMethod<void>(
        enabled ? 'enableImmersive' : 'disableImmersive',
      );
    } on PlatformException catch (e) {
      debugPrint('Erro no modo imersivo: ${e.message}');
    } on MissingPluginException catch (e) {
      debugPrint('Canal imersivo indisponível: $e');
    }
  }

  void _openCameras() {
    if (!_controlsAvailable ||
        !game.isInOffice ||
        !game.isNearDesk) {
      return;
    }

    game.stopMoving();
    game.player?.setMotion(0, 0);

    setState(() {
      _areCamerasOpen = true;
    });
  }

  void _closeCameras() {
    if (!_areCamerasOpen) return;

    game.stopMoving();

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
  }

  void _resumeGame() {
    if (_isTransitioning || _areCamerasOpen) return;

    game.stopMoving();
    game.resumeEngine();

    setState(() {
      _isPaused = false;
    });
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
    final confirmed = await _showConfirmation(
      title: 'Reiniciar turno?',
      message: 'O progresso do turno atual será perdido.',
      confirmText: 'Reiniciar',
    );

    if (!mounted || !confirmed) return;

    game.stopMoving();
    game.pauseEngine();

    setState(() {
      game = _createGame();

      _isPaused = false;
      _isNearExit = false;
      _isTransitioning = false;
      _isNearDesk = false;
      _areCamerasOpen = false;
    });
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

      if (!mounted) return;

      game.changeRoom();

      game.stopMoving();
      game.resumeEngine();

      setState(() {
        _isNearExit = game.isNearExit;
        _isNearDesk = game.isNearDesk;
      });

      await WidgetsBinding.instance.endOfFrame;

      if (!mounted) return;

      await Future<void>.delayed(
        const Duration(milliseconds: 150),
      );

      if (!mounted) return;

      await _roomFade.reverse().orCancel;
    } on TickerCanceled {
      return;
    } finally {
      if (mounted) {
        game.stopMoving();
        game.resumeEngine();

        setState(() {
          _isTransitioning = false;
        });
      }
    }
  }

  Future<void> _exitGame() async {
    final confirmed = await _showConfirmation(
      title: 'Sair do turno?',
      message: 'O progresso do turno atual será perdido.',
      confirmText: 'Sair',
    );

    if (!mounted || !confirmed) return;

    game.stopMoving();
    game.pauseEngine();

    context.go('/menu');
  }

  @override
  void dispose() {
    game.stopMoving();
    game.pauseEngine();

    _roomFade.dispose();

    _setImmersiveMode(false);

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

  Widget _buildCameraButton() {
    return Positioned(
      right: 20,
      bottom: 18,
      child: OutlinedButton.icon(
        onPressed: _openCameras,
        icon: const Icon(
          Icons.videocam_outlined,
          size: 24,
        ),
        label: const Text(
          'ACEDER ÀS CÂMARAS',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 1,
          ),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF91C99B),
          backgroundColor: Colors.black87,
          padding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 14,
          ),
          side: const BorderSide(
            color: Color(0xFF91C99B),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop || _isTransitioning) return;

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
                child: Material(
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

            if (_isPaused)
              _buildPauseMenu(),

            if (_areCamerasOpen)
              Positioned.fill(
                child: SecurityCamerasScreen(
                  onClose: _closeCameras,
                ),
              ),

            if (_isTransitioning)
              Positioned.fill(
                child: FadeTransition(
                  opacity: _roomFade,
                  child: const ColoredBox(
                    color: Colors.black,
                  ),
                ),
              ),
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
