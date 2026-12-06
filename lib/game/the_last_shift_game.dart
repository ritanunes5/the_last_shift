
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/game.dart';

import 'animated_guard.dart';

class TheLastShiftGame extends FlameGame {
  TheLastShiftGame({
    required this.characterAsset,
    this.onExitProximityChanged,
  });

  final void Function(bool)? onExitProximityChanged;

  bool _exitNearby = false;
  bool _isInHallway = false;

  bool get isNearExit => _exitNearby;
  bool get isInHallway => _isInHallway;

  final String characterAsset;

  SpriteComponent? background;
  AnimatedGuard? player;

  late Sprite _partyRoomSprite;
  late Sprite _hallwaySprite;

  double movementX = 0;
  double movementY = 0;

  final double playerSpeed = 170;
  final Vector2 _feet = Vector2(0.42, 0.94);
  final List<_RoomForeground> _foreground = [];

  static const bool showCollisionDebug = false;

  static const List<Rect> _obstacles = [
    Rect.fromLTRB(0.018, 0.775, 0.235, 0.900),
    Rect.fromLTRB(0.235, 0.800, 0.315, 0.925),
    Rect.fromLTRB(0.000, 0.925, 0.180, 1.000),
    Rect.fromLTRB(0.480, 0.775, 0.745, 0.910),
    Rect.fromLTRB(0.890, 0.770, 1.000, 0.905),
    Rect.fromLTRB(0.263, 0.700, 0.415, 0.748),
    Rect.fromLTRB(0.845, 0.700, 0.940, 0.748),
  ];

  static const List<Rect> _hallwayObstacles = [
    Rect.fromLTRB(0.400, 0.715, 0.480, 0.755),
    Rect.fromLTRB(0.485, 0.715, 0.552, 0.755),

    Rect.fromLTRB(0.000, 0.865, 0.078, 1.000),
    Rect.fromLTRB(0.060, 0.900, 0.137, 1.000),

    Rect.fromLTRB(0.916, 0.880, 1.000, 1.000),
    Rect.fromLTRB(0.864, 0.915, 0.940, 1.000),
  ];

  List<Rect> get _activeObstacles =>
      _isInHallway ? _hallwayObstacles : _obstacles;

  List<Rect> get obstacles => _activeObstacles
      .map((r) => Rect.fromLTRB(
    r.left * size.x,
    r.top * size.y,
    r.right * size.x,
    r.bottom * size.y,
  ))
      .toList();

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    _partyRoomSprite = await loadSprite(
      'scenarios/party_room.png',
    );

    _hallwaySprite = await loadSprite(
      'scenarios/hallway.png',
    );

    final backgroundSprite = _partyRoomSprite;

    background = SpriteComponent(
      sprite: backgroundSprite,
      position: Vector2.zero(),
      size: size.clone(),
      priority: 0,
    );

    background!.paint.filterQuality = FilterQuality.none;
    await add(background!);

    _addForeground(backgroundSprite, 0.900, const [
      [
        Offset(18, 621),
        Offset(108, 604),
        Offset(120, 650),
        Offset(137, 646),
        Offset(155, 595),
        Offset(164, 595),
        Offset(181, 653),
        Offset(223, 649),
        Offset(250, 596),
        Offset(260, 596),
        Offset(281, 652),
        Offset(292, 652),
        Offset(300, 608),
        Offset(367, 604),
        Offset(376, 647),
        Offset(386, 646),
        Offset(399, 597),
        Offset(408, 597),
        Offset(430, 652),
        Offset(490, 609),
        Offset(499, 641),
        Offset(523, 634),
        Offset(526, 727),
        Offset(510, 795),
        Offset(503, 828),
        Offset(490, 828),
        Offset(487, 796),
        Offset(468, 799),
        Offset(466, 854),
        Offset(449, 854),
        Offset(446, 809),
        Offset(423, 812),
        Offset(421, 863),
        Offset(402, 863),
        Offset(401, 797),
        Offset(366, 773),
        Offset(349, 763),
        Offset(332, 817),
        Offset(314, 817),
        Offset(315, 763),
        Offset(47, 759),
        Offset(47, 735),
        Offset(29, 733),
      ],
    ]);

    _addForeground(backgroundSprite, 0.910, const [
      [
        Offset(792, 627),
        Offset(844, 610),
        Offset(855, 656),
        Offset(879, 653),
        Offset(902, 596),
        Offset(912, 596),
        Offset(937, 656),
        Offset(941, 609),
        Offset(1019, 603),
        Offset(1027, 641),
        Offset(1040, 598),
        Offset(1050, 598),
        Offset(1068, 650),
        Offset(1094, 652),
        Offset(1099, 609),
        Offset(1196, 604),
        Offset(1203, 644),
        Offset(1222, 636),
        Offset(1219, 728),
        Offset(1209, 802),
        Offset(1210, 830),
        Offset(1195, 830),
        Offset(1187, 792),
        Offset(1167, 798),
        Offset(1162, 845),
        Offset(1143, 845),
        Offset(1141, 804),
        Offset(1119, 793),
        Offset(1117, 832),
        Offset(1101, 832),
        Offset(1096, 770),
        Offset(1069, 769),
        Offset(1066, 813),
        Offset(1052, 813),
        Offset(1048, 771),
        Offset(863, 768),
        Offset(856, 811),
        Offset(842, 811),
        Offset(840, 761),
        Offset(817, 761),
        Offset(810, 807),
        Offset(797, 807),
        Offset(802, 727),
        Offset(792, 727),
      ],
    ]);

    _addForeground(backgroundSprite, 0.905, const [
      [
        Offset(1476, 674),
        Offset(1494, 670),
        Offset(1496, 622),
        Offset(1556, 613),
        Offset(1560, 652),
        Offset(1577, 600),
        Offset(1588, 600),
        Offset(1608, 658),
        Offset(1648, 650),
        Offset(1648, 835),
        Offset(1621, 835),
        Offset(1619, 798),
        Offset(1596, 799),
        Offset(1593, 835),
        Offset(1577, 835),
        Offset(1575, 795),
        Offset(1549, 792),
        Offset(1545, 832),
        Offset(1530, 832),
        Offset(1527, 757),
        Offset(1487, 752),
        Offset(1486, 805),
        Offset(1471, 805),
        Offset(1471, 747),
      ],
    ]);

    _addForeground(backgroundSprite, 1.0, const [
      [
        Offset(0, 731),
        Offset(96, 723),
        Offset(112, 755),
        Offset(140, 754),
        Offset(144, 726),
        Offset(235, 721),
        Offset(260, 737),
        Offset(263, 795),
        Offset(283, 799),
        Offset(291, 863),
        Offset(270, 868),
        Offset(274, 928),
        Offset(0, 928),
      ],
    ]);

    _addForeground(
      _hallwaySprite,
      1.0,
      const [
        [
          Offset(12, 760),
          Offset(15, 755),
          Offset(43, 749),
          Offset(124, 749),
          Offset(130, 755),
          Offset(130, 807),
          Offset(220, 807),
          Offset(226, 814),
          Offset(226, 928),
          Offset(12, 928),
        ],
        [
          Offset(1422, 825),
          Offset(1429, 820),
          Offset(1508, 820),
          Offset(1508, 770),
          Offset(1515, 765),
          Offset(1608, 760),
          Offset(1648, 768),
          Offset(1648, 928),
          Offset(1422, 928),
        ],
      ],
      hallway: true,
    );

    final characterPath = characterAsset.replaceFirst(
      'assets/images/',
      '',
    );

    final characterSprite = await loadSprite(
      characterPath,
    );

    final walkSheet = await images.load(
      characterPath.replaceFirst('.png', '_walk.png'),
    );

    player = _GuardSprite(
      sprite: characterSprite,
      walkSheet: walkSheet,
    );

    _syncPlayer();

    await add(player!);

    if (showCollisionDebug) {
      await add(_CollisionDebug(this));
    }
  }

  void _addForeground(
      Sprite sprite,
      double depth,
      List<List<Offset>> shapes, {
        bool hallway = false,
      }) {
    final layer = _RoomForeground(
      sprite,
      size.clone(),
      depth,
      shapes,
      isHallwayLayer: hallway,
    );

    layer.drawInRoom = _isInHallway == hallway;

    _foreground.add(layer);
    add(layer);
  }

  void setMovement(double x, double y) {
    movementX = x;
    movementY = y;
  }

  void startMovingLeft() => setMovement(-1, 0);

  void startMovingRight() => setMovement(1, 0);

  void stopMoving() => setMovement(0, 0);

  void _updateExitProximity() {
    final bool nearby;

    if (_isInHallway) {
      nearby =
          _feet.x >= 0.180 &&
              _feet.x <= 0.300 &&
              _feet.y >= 0.740 &&
              _feet.y <= 0.790;
    } else {
      nearby =
          _feet.x >= 0.045 &&
              _feet.x <= 0.135 &&
              _feet.y >= 0.735 &&
              _feet.y <= 0.772;
    }

    if (nearby == _exitNearby) return;

    _exitNearby = nearby;

    onExitProximityChanged?.call(nearby);
  }

  bool changeRoom() {
    if (!_exitNearby ||
        background == null ||
        player == null) {
      return false;
    }

    stopMoving();
    player?.setMotion(0, 0);

    _isInHallway = !_isInHallway;

    if (_isInHallway) {
      background!.sprite = _hallwaySprite;

      _feet.setValues(0.240, 0.810);
    } else {
      background!.sprite = _partyRoomSprite;

      _feet.setValues(0.160, 0.755);
    }

    for (final layer in _foreground) {
      layer.drawInRoom =
          layer.isHallwayLayer == _isInHallway;
    }

    background!.size = size.clone();

    _syncPlayer();
    _updateExitProximity();

    return true;
  }

  double _floorTop(double x) {
    if (_isInHallway) {
      return 0.735;
    }

    if (x >= 0.940) {
      return 0.770;
    }

    return 0.735;
  }

  Rect _footbox(Vector2 feet) => Rect.fromLTRB(
    feet.x - 0.008,
    feet.y - 0.006,
    feet.x + 0.008,
    feet.y + 0.003,
  );

  bool _canStand(Vector2 feet) {
    final hitbox = _footbox(feet);

    final floorBottom =
    _isInHallway ? 0.900 : 0.987;

    if (hitbox.left < 0.025 ||
        hitbox.right > 0.955 ||
        hitbox.top < _floorTop(feet.x) ||
        hitbox.bottom > floorBottom) {
      return false;
    }

    return !_activeObstacles.any(
          (obstacle) => obstacle.overlaps(hitbox),
    );
  }

  void _syncPlayer() {
    final character = player;

    if (character == null || size.x <= 0 || size.y <= 0) {
      return;
    }

    final depth = ((_feet.y - 0.70) / 0.28)
        .clamp(0.0, 1.0)
        .toDouble();

    final height = size.y * (0.30 + 0.07 * depth);

    character.size.setValues(
      height * 96 / 128,
      height,
    );

    character.position.setValues(
      _feet.x * size.x,
      _feet.y * size.y,
    );

    character.priority = (_feet.y * 10000).round();
  }

  @override
  void update(double dt) {
    super.update(dt);

    final character = player;

    if (character == null || size.x <= 0 || size.y <= 0) {
      return;
    }

    final length = math.sqrt(
      movementX * movementX + movementY * movementY,
    );

    if (length < 0.001) {
      character.setMotion(0, 0);
      return;
    }

    final divisor = math.max(1.0, length);

    final dx = movementX / divisor;
    final dy = movementY / divisor;

    final stepTime = math.min(dt, 0.05);

    final steps = math.max(
      1,
      (stepTime * 120).ceil(),
    );

    final distance =
        playerSpeed * size.y / 420 * stepTime / steps;

    final previousFeet = _feet.clone();

    for (var i = 0; i < steps; i++) {
      final nextX = Vector2(
        _feet.x + dx * distance / size.x,
        _feet.y,
      );

      if (_canStand(nextX)) {
        _feet.x = nextX.x;
      }

      final nextY = Vector2(
        _feet.x,
        _feet.y + dy * distance * 0.68 / size.y,
      );

      if (_canStand(nextY)) {
        _feet.y = nextY.y;
      }
    }

    final actualMovementX =
        (_feet.x - previousFeet.x) * size.x;

    final actualMovementY =
        (_feet.y - previousFeet.y) * size.y / 0.68;

    character.setMotion(
      actualMovementX,
      actualMovementY,
    );

    _syncPlayer();
    _updateExitProximity();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);

    background?.size = size.clone();

    for (final layer in _foreground) {
      layer.size = size.clone();
    }

    _syncPlayer();
  }
}

class _RoomForeground extends SpriteComponent {
  _RoomForeground(
      Sprite sprite,
      Vector2 roomSize,
      double depth,
      this.shapes, {
        this.isHallwayLayer = false,
      }) : super(
    sprite: sprite,
    size: roomSize,
    priority: (depth * 10000).round(),
  ) {
    paint.filterQuality = FilterQuality.none;
  }

  final List<List<Offset>> shapes;
  final bool isHallwayLayer;

  bool drawInRoom = true;

  @override
  void render(Canvas canvas) {
    if (!drawInRoom) return;

    final path = Path();

    for (final shape in shapes) {
      path.addPolygon(
        shape
            .map(
              (p) => Offset(
            p.dx * size.x / 1648,
            p.dy * size.y / 928,
          ),
        )
            .toList(),
        true,
      );
    }

    canvas.save();

    canvas.clipPath(
      path,
      doAntiAlias: false,
    );

    super.render(canvas);

    canvas.restore();
  }
}

class _GuardSprite extends AnimatedGuard {
  _GuardSprite({
    required super.sprite,
    super.walkSheet,
  }) {
    paint.filterQuality = FilterQuality.none;

    paint.colorFilter = const ColorFilter.mode(
      Color(0xFFC1B2CE),
      BlendMode.modulate,
    );
  }

  final Paint _shadow = Paint()
    ..color = const Color(0x99000000);

  @override
  void render(Canvas canvas) {
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(
          size.x / 2,
          size.y - 1,
        ),
        width: size.x * 0.62,
        height: size.y * 0.065,
      ),
      _shadow,
    );

    super.render(canvas);
  }
}

class _CollisionDebug extends Component {
  _CollisionDebug(this.game)
      : super(priority: 20000);

  final TheLastShiftGame game;

  @override
  void render(Canvas canvas) {
    final obstaclePaint = Paint()
      ..color = const Color(0x66FF3030);

    for (final obstacle in game.obstacles) {
      canvas.drawRect(
        obstacle,
        obstaclePaint,
      );
    }

    final feet = game._footbox(game._feet);

    final rect = Rect.fromLTRB(
      feet.left * game.size.x,
      feet.top * game.size.y,
      feet.right * game.size.x,
      feet.bottom * game.size.y,
    );

    canvas.drawRect(
      rect,
      Paint()..color = const Color(0xFF40FF80),
    );
  }
}
