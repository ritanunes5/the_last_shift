
import 'dart:ui' show Image;

import 'package:flame/components.dart';

enum GuardDirection {
  down,
  left,
  right,
  up,
}

class AnimatedGuard extends SpriteComponent {
  AnimatedGuard({
    required Sprite sprite,
    Image? walkSheet,
  }) : super(
    sprite: sprite,
    size: Vector2(96, 128),
    anchor: Anchor.bottomCenter,
    autoResize: false,
  ) {
    if (walkSheet != null) {
      for (final direction in GuardDirection.values) {
        _walkFrames[direction] = List.generate(
          6,
              (column) => Sprite(
            walkSheet,
            srcPosition: Vector2(
              column * 96.0,
              direction.index * 128.0,
            ),
            srcSize: Vector2(96, 128),
          ),
        );
      }
    }
  }

  final Map<GuardDirection, List<Sprite>> _walkFrames = {};

  GuardDirection direction = GuardDirection.down;

  bool isMoving = false;

  int _currentFrame = 0;

  double _elapsedTime = 0;

  static const double frameDuration = 0.12;

  void setMotion(double x, double y) {
    if (_walkFrames.isEmpty) return;

    final moving = x.abs() > 0.001 || y.abs() > 0.001;

    if (!moving) {
      if (isMoving) {
        isMoving = false;
        _currentFrame = 0;
        _elapsedTime = 0;

        sprite = _walkFrames[direction]!.first;
      }

      return;
    }

    final newDirection = x.abs() > y.abs()
        ? x < 0
        ? GuardDirection.left
        : GuardDirection.right
        : y < 0
        ? GuardDirection.up
        : GuardDirection.down;

    if (direction != newDirection || !isMoving) {
      direction = newDirection;
      _currentFrame = 0;
      _elapsedTime = 0;

      sprite = _walkFrames[direction]!.first;
    }

    isMoving = true;
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (!isMoving || _walkFrames.isEmpty) return;

    _elapsedTime += dt;

    final frames = _walkFrames[direction]!;

    while (_elapsedTime >= frameDuration) {
      _elapsedTime -= frameDuration;

      _currentFrame =
          (_currentFrame + 1) % frames.length;

      sprite = frames[_currentFrame];
    }
  }
}
