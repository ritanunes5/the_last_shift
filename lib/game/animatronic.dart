import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart';

enum AnimatronicType {
  freddy,
  bonnie,
  chica,
  foxy,
}

enum AnimatronicDirection {
  front,
  left,
  right,
  back,
}

class Animatronic extends SpriteComponent {
  Animatronic({
    required this.type,
    required Sprite idleSprite,
    required ui.Image walkSheet,
  })  : _idleSprite = idleSprite,
        super(
        sprite: idleSprite,
        anchor: Anchor.bottomCenter,
        size: Vector2.all(1),
      ) {
    paint.filterQuality = ui.FilterQuality.none;

    _loadFrames(walkSheet);
  }

  final AnimatronicType type;
  final Sprite _idleSprite;

  final Map<AnimatronicDirection, List<Sprite>>
  _frames = {};

  AnimatronicDirection _direction =
      AnimatronicDirection.front;

  bool _walking = false;
  bool drawInRoom = true;

  int _frameIndex = 0;
  double _elapsed = 0;

  AnimatronicDirection get direction => _direction;

  bool get isWalking => _walking;

  double get movementSpeed {
    switch (type) {
      case AnimatronicType.freddy:
        return 35;

      case AnimatronicType.bonnie:
        return 50;

      case AnimatronicType.chica:
        return 40;

      case AnimatronicType.foxy:
        return 85;
    }
  }

  double get frameDuration {
    switch (type) {
      case AnimatronicType.freddy:
        return 0.20;

      case AnimatronicType.bonnie:
        return 0.16;

      case AnimatronicType.chica:
        return 0.18;

      case AnimatronicType.foxy:
        return 0.11;
    }
  }

  void _loadFrames(ui.Image sheet) {
    final List<int> xBounds;
    final List<int> yBounds;

    if (sheet.width == 2048 &&
        sheet.height == 1636) {
      xBounds = type == AnimatronicType.bonnie
          ? [0, 355, 683, 1024, 1365, 1689, 2048]
          : [0, 341, 683, 1024, 1365, 1707, 2048];

      yBounds = type == AnimatronicType.chica
          ? [0, 410, 818, 1227, 1636]
          : [0, 409, 818, 1227, 1636];
    } else {
      xBounds = List.generate(
        7,
            (i) => (sheet.width * i / 6).round(),
      );

      yBounds = List.generate(
        5,
            (i) => (sheet.height * i / 4).round(),
      );
    }

    for (var row = 0; row < 4; row++) {
      final sprites = <Sprite>[];

      for (var column = 0; column < 6; column++) {
        final x = xBounds[column];
        final y = yBounds[row];

        final width =
            xBounds[column + 1] - x;

        final height =
            yBounds[row + 1] - y;

        sprites.add(
          Sprite(
            sheet,
            srcPosition: Vector2(
              x.toDouble(),
              y.toDouble(),
            ),
            srcSize: Vector2(
              width.toDouble(),
              height.toDouble(),
            ),
          ),
        );
      }

      _frames[
      AnimatronicDirection.values[row]
      ] = sprites;
    }
  }

  void setMotion(double dx, double dy) {
    final moving =
        dx.abs() > 0.001 || dy.abs() > 0.001;

    if (!moving) {
      stopMoving();
      return;
    }

    final AnimatronicDirection newDirection;

    if (dx.abs() >= dy.abs()) {
      newDirection = dx > 0
          ? AnimatronicDirection.right
          : AnimatronicDirection.left;
    } else {
      newDirection = dy > 0
          ? AnimatronicDirection.front
          : AnimatronicDirection.back;
    }

    if (!_walking || newDirection != _direction) {
      _frameIndex = 0;
      _elapsed = 0;
    }

    _direction = newDirection;
    _walking = true;

    sprite = _frames[_direction]![_frameIndex];
  }

  void stopMoving() {
    _walking = false;
    _elapsed = 0;
    _frameIndex = 0;

    sprite = _direction == AnimatronicDirection.front
        ? _idleSprite
        : _frames[_direction]!.first;
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (!_walking || !drawInRoom) return;

    _elapsed += dt;

    final frames = _frames[_direction]!;

    while (_elapsed >= frameDuration) {
      _elapsed -= frameDuration;

      _frameIndex =
          (_frameIndex + 1) % frames.length;
    }

    sprite = frames[_frameIndex];
  }

  @override
  void render(ui.Canvas canvas) {
    if (!drawInRoom) return;

    final currentSprite = sprite;

    if (currentSprite == null ||
        size.x <= 0 ||
        size.y <= 0) {
      return;
    }

    final source = currentSprite.srcSize;

    if (source.x <= 0 || source.y <= 0) {
      return;
    }

    final scale = math.min(
      size.x / source.x,
      size.y / source.y,
    );

    final width = source.x * scale;
    final height = source.y * scale;

    canvas.save();

    canvas.translate(
      (size.x - width) / 2,
      size.y - height,
    );

    canvas.scale(
      width / size.x,
      height / size.y,
    );

    super.render(canvas);

    canvas.restore();
  }
}