
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

import '../game/the_last_shift_game.dart';

class GameScreen extends StatefulWidget {
  final String characterAsset;

  const GameScreen({
    super.key,
    required this.characterAsset,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final TheLastShiftGame game;

  static const MethodChannel _immersiveChannel =
  MethodChannel('the_last_shift/immersive');

  @override
  void initState() {
    super.initState();

    game = TheLastShiftGame(
      characterAsset: widget.characterAsset,
    );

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

  @override
  void dispose() {
    _setImmersiveMode(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: AspectRatio(
                aspectRatio: 1672 / 941,
                child: GameWidget(
                  game: game,
                ),
              ),
            ),
            Positioned(
              left: 20,
              bottom: 18,
              child: _VirtualJoystick(
                onDirectionChanged: game.setMovement,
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
