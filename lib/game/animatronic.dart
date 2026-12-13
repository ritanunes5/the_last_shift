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
    this.speedMultiplier = 1.0,
  }) : _idleSprite = idleSprite,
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
  final double speedMultiplier;

  final Map<AnimatronicDirection, List<Sprite>> _frames = {};

  AnimatronicDirection _direction = AnimatronicDirection.front;

  bool _walking = false;
  bool _hasMoved = false;
  bool drawInRoom = true;

  int _frameIndex = 0;
  double _elapsed = 0;
  double _walkTime = 0;

  AnimatronicDirection get direction => _direction;
  bool get isWalking => _walking;

  double get movementSpeed {
    switch (type) {
      case AnimatronicType.freddy:
        return 35 * speedMultiplier;

      case AnimatronicType.bonnie:
        return 50 * speedMultiplier;

      case AnimatronicType.chica:
        return 40 * speedMultiplier;

      case AnimatronicType.foxy:
        return 85 * speedMultiplier;
    }
  }

  double get frameDuration {
    switch (type) {
      case AnimatronicType.freddy:
        return 0.20 / speedMultiplier;

      case AnimatronicType.bonnie:
        return 0.18 / speedMultiplier;

      case AnimatronicType.chica:
        return 0.18 / speedMultiplier;

      case AnimatronicType.foxy:
        return 0.11 / speedMultiplier;
    }
  }

  void _loadFrames(ui.Image sheet) {
    final List<int> xBounds;
    final List<int> yBounds;

    if (sheet.width == 2048 && sheet.height == 1636) {
      xBounds = type == AnimatronicType.bonnie
          ? [63, 385, 707, 1029, 1351, 1673, 1995]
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
        sprites.add(
          Sprite(
            sheet,
            srcPosition: Vector2(
              xBounds[column].toDouble(),
              yBounds[row].toDouble(),
            ),
            srcSize: Vector2(
              (xBounds[column + 1] -
                  xBounds[column]).toDouble(),
              (yBounds[row + 1] -
                  yBounds[row]).toDouble(),
            ),
          ),
        );
      }

      final direction = AnimatronicDirection.values[row];

      if (type == AnimatronicType.bonnie) {
        final List<int> sequence;

        switch (direction) {
          case AnimatronicDirection.front:
            sequence = [0, 2, 0, 4];
            break;
          case AnimatronicDirection.left:
          case AnimatronicDirection.right:
            sequence = [0, 1];
            break;
          case AnimatronicDirection.back:
            sequence = [0, 2, 0, 4];
            break;
        }

        _frames[direction] = sequence
            .map((index) => sprites[index])
            .toList();
      } else {
        _frames[direction] = sprites;
      }
    }
  }

  void setMotion(double dx, double dy) {
    if (dx.abs() <= 0.001 && dy.abs() <= 0.001) {
      stopMoving();
      return;
    }

    final wasHorizontal =
        _direction == AnimatronicDirection.left ||
            _direction == AnimatronicDirection.right;

    final bool horizontal;

    if (!_walking) {
      horizontal = dx.abs() >= dy.abs();
    } else if (wasHorizontal) {
      horizontal = dy.abs() <= dx.abs() * 1.15;
    } else {
      horizontal = dx.abs() > dy.abs() * 1.15;
    }

    final newDirection = horizontal
        ? (dx > 0
        ? AnimatronicDirection.right
        : AnimatronicDirection.left)
        : (dy > 0
        ? AnimatronicDirection.front
        : AnimatronicDirection.back);

    if (newDirection != _direction) {
      if (type == AnimatronicType.bonnie) {
        _frameIndex %= _frames[newDirection]!.length;
      } else {
        _frameIndex = 0;
        _elapsed = 0;
      }
    }

    _direction = newDirection;
    _walking = true;
    _hasMoved = true;

    sprite = _frames[_direction]![_frameIndex];
  }

  void stopMoving() {
    if (!_walking) return;

    _walking = false;
    _elapsed = 0;
    _walkTime = 0;
    _frameIndex = 0;

    sprite = _hasMoved
        ? _frames[_direction]!.first
        : _idleSprite;
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (!_walking) return;

    _walkTime += dt;
    _elapsed += dt;

    final frames = _frames[_direction]!;

    while (_elapsed >= frameDuration) {
      _elapsed -= frameDuration;
      _frameIndex = (_frameIndex + 1) % frames.length;
    }

    sprite = frames[_frameIndex];
  }

  ui.Rect? get _drawBounds {
    final currentSprite = sprite;

    if (currentSprite == null ||
        size.x <= 0 ||
        size.y <= 0) {
      return null;
    }

    final source = currentSprite.srcSize;

    if (source.x <= 0 || source.y <= 0) {
      return null;
    }

    final scale = math.min(
      size.x / source.x,
      size.y / source.y,
    );

    final width = source.x * scale;
    final height = source.y * scale;

    double bob = 0;

    if (type == AnimatronicType.bonnie && _walking) {
      final phase =
          _walkTime * math.pi / frameDuration;

      bob = math.sin(phase).abs() * height * 0.009;
    }

    return ui.Rect.fromLTWH(
      (size.x - width) / 2,
      size.y - height - bob,
      width,
      height,
    );
  }

  @override
  void render(ui.Canvas canvas) {
    if (!drawInRoom) return;

    final bounds = _drawBounds;

    if (bounds == null) return;

    canvas.save();

    canvas.translate(bounds.left, bounds.top);

    canvas.scale(
      bounds.width / size.x,
      bounds.height / size.y,
    );

    super.render(canvas);

    canvas.restore();
  }

  void renderForCamera(ui.Canvas canvas) {
    final currentSprite = sprite;
    final bounds = _drawBounds;

    if (currentSprite == null || bounds == null) {
      return;
    }

    currentSprite.render(
      canvas,
      position: Vector2(bounds.left, bounds.top),
      size: Vector2(bounds.width, bounds.height),
      overridePaint: paint,
    );
  }
}