import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/game.dart';

import 'animatronic.dart';
import 'animatronic_ai.dart';
import 'animated_guard.dart';
import 'lighting_overlay.dart';
import 'night_difficulty.dart';
import 'admin_test_config.dart';

import 'package:flutter/foundation.dart' show debugPrint;

enum GameRoom { partyRoom, hallway, securityOffice }

class TheLastShiftGame extends FlameGame {
  TheLastShiftGame({
    required this.characterAsset,
    this.difficulty = NightDifficulty.easy,
    this.testConfig,
    this.onExitProximityChanged,
    this.onDeskProximityChanged,
    this.onPlayerCaught,
    this.onFreddyLaugh,
  });

  final void Function(bool)? onExitProximityChanged;
  final void Function(bool)? onDeskProximityChanged;
  final void Function(AnimatronicType)? onPlayerCaught;
  final void Function(GameRoom)? onFreddyLaugh;

  GameRoom _currentRoom = GameRoom.partyRoom;
  GameRoom? _exitDestination;

  bool _isNearDesk = false;

  bool get isNearDesk => _isNearDesk;
  bool get isNearExit => _exitDestination != null;
  bool get isInHallway => _currentRoom == GameRoom.hallway;
  bool get isInOffice => _currentRoom == GameRoom.securityOffice;

  GameRoom get currentRoom => _currentRoom;

  String get exitLabel {
    switch (_exitDestination) {
      case GameRoom.partyRoom:
        return 'VOLTAR À SALA';
      case GameRoom.hallway:
        return _currentRoom == GameRoom.securityOffice
            ? 'VOLTAR AO CORREDOR'
            : 'ENTRAR NO CORREDOR';
      case GameRoom.securityOffice:
        return 'ENTRAR NO ESCRITÓRIO';
      case null:
        return 'ABRIR PORTA';
    }
  }

  final String characterAsset;
  final NightDifficulty difficulty;
  final AdminTestConfig? testConfig;

  SpriteComponent? background;
  AnimatedGuard? player;

  final List<Animatronic> _animatronics = [];
  final List<AnimatronicAi<GameRoom>> _enemyAi = [];

  bool _playerCaught = false;

  static const List<double> _stagePositions = [0.575, 0.650, 0.725, 0.805];

  final List<AnimatronicDoor<GameRoom>> _aiDoors = [
    AnimatronicDoor(
      from: GameRoom.partyRoom,
      to: GameRoom.hallway,
      exit: Vector2(0.090, 0.755),
      arrival: Vector2(0.240, 0.810),
    ),
    AnimatronicDoor(
      from: GameRoom.hallway,
      to: GameRoom.partyRoom,
      exit: Vector2(0.240, 0.765),
      arrival: Vector2(0.160, 0.755),
    ),
    AnimatronicDoor(
      from: GameRoom.hallway,
      to: GameRoom.securityOffice,
      exit: Vector2(0.850, 0.765),
      arrival: Vector2(0.120, 0.840),
    ),
    AnimatronicDoor(
      from: GameRoom.securityOffice,
      to: GameRoom.hallway,
      exit: Vector2(0.120, 0.810),
      arrival: Vector2(0.850, 0.810),
    ),
  ];

  final Map<GameRoom, List<Vector2>> _aiPatrols = {
    GameRoom.partyRoom: [
      Vector2(0.440, 0.760),
      Vector2(0.790, 0.870),
      Vector2(0.420, 0.940),
      Vector2(0.350, 0.800),
    ],
    GameRoom.hallway: [
      Vector2(0.250, 0.820),
      Vector2(0.500, 0.840),
      Vector2(0.830, 0.800),
    ],
    GameRoom.securityOffice: [
      Vector2(0.180, 0.860),
      Vector2(0.700, 0.850),
      Vector2(0.480, 0.880),
      Vector2(0.800, 0.800),
    ],
  };

  late Sprite _partyRoomSprite;
  late Sprite _hallwaySprite;
  late Sprite _securityOfficeSprite;

  late final LightingOverlay _lighting = LightingOverlay(
    roomSize: () => size,
    guardPosition: () {
      final character = player;

      if (character == null) return null;

      return Vector2(
        character.position.x,
        character.position.y - character.size.y * 0.45,
      );
    },
  );

  bool get isFlashlightOn => _lighting.flashlightOn;
  bool get emergencyLightsOn => _lighting.emergencyLightsOn;

  void setEmergencyLights(bool enabled) {
    _lighting.setEmergencyLights(enabled);
  }

  void setFlashlight(bool enabled) {
    _lighting.setFlashlight(enabled);
  }

  void toggleFlashlight() {
    _lighting.toggleFlashlight();
  }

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

  static const List<Rect> _officeObstacles = [
    Rect.fromLTRB(0.280, 0.725, 0.695, 0.753),
    Rect.fromLTRB(0.460, 0.745, 0.555, 0.780),
    Rect.fromLTRB(0.210, 0.720, 0.273, 0.745),
    Rect.fromLTRB(0.698, 0.720, 0.770, 0.747),
    Rect.fromLTRB(0.770, 0.718, 0.836, 0.765),
    Rect.fromLTRB(0.000, 0.900, 0.067, 1.000),
    Rect.fromLTRB(0.038, 0.955, 0.138, 1.000),
    Rect.fromLTRB(0.926, 0.920, 1.000, 1.000),
    Rect.fromLTRB(0.876, 0.965, 0.950, 1.000),
  ];

  List<Rect> get _activeObstacles => _obstaclesFor(_currentRoom);

  List<Rect> _obstaclesFor(GameRoom room) {
    switch (room) {
      case GameRoom.partyRoom:
        return _obstacles;
      case GameRoom.hallway:
        return _hallwayObstacles;
      case GameRoom.securityOffice:
        return _officeObstacles;
    }
  }

  List<Rect> get obstacles => _activeObstacles
      .map(
        (r) => Rect.fromLTRB(
          r.left * size.x,
          r.top * size.y,
          r.right * size.x,
          r.bottom * size.y,
        ),
      )
      .toList();

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    _partyRoomSprite = await loadSprite('scenarios/party_room.png');
    _hallwaySprite = await loadSprite('scenarios/hallway.png');
    _securityOfficeSprite = await loadSprite('scenarios/security_office.png');

    final backgroundSprite = _partyRoomSprite;

    background = SpriteComponent(
      sprite: backgroundSprite,
      position: Vector2.zero(),
      size: size.clone(),
      priority: 0,
    );

    background!.paint.filterQuality = FilterQuality.none;
    await add(background!);

    _addForeground(backgroundSprite, 0.700, const [
      [
        Offset(808, 387),
        Offset(809, 375),
        Offset(818, 361),
        Offset(831, 353),
        Offset(846, 350),
        Offset(859, 356),
        Offset(870, 368),
        Offset(871, 386),
        Offset(865, 402),
        Offset(855, 416),
        Offset(842, 426),
        Offset(829, 422),
        Offset(818, 410),
      ],
      [
        Offset(770, 423),
        Offset(775, 410),
        Offset(787, 401),
        Offset(802, 400),
        Offset(814, 407),
        Offset(825, 421),
        Offset(831, 440),
        Offset(827, 457),
        Offset(818, 469),
        Offset(804, 476),
        Offset(790, 468),
        Offset(779, 455),
        Offset(771, 440),
      ],
      [
        Offset(834, 433),
        Offset(842, 417),
        Offset(855, 409),
        Offset(871, 407),
        Offset(889, 416),
        Offset(900, 433),
        Offset(900, 453),
        Offset(892, 470),
        Offset(878, 485),
        Offset(864, 491),
        Offset(846, 484),
        Offset(836, 467),
        Offset(832, 447),
      ],
      [
        Offset(267, 341),
        Offset(270, 324),
        Offset(283, 309),
        Offset(299, 302),
        Offset(314, 308),
        Offset(327, 320),
        Offset(331, 337),
        Offset(328, 353),
        Offset(317, 374),
        Offset(303, 380),
        Offset(288, 372),
        Offset(274, 358),
      ],
      [
        Offset(229, 359),
        Offset(233, 344),
        Offset(245, 334),
        Offset(265, 333),
        Offset(278, 345),
        Offset(286, 365),
        Offset(285, 384),
        Offset(275, 402),
        Offset(263, 410),
        Offset(249, 405),
        Offset(237, 390),
        Offset(229, 373),
      ],
      [
        Offset(294, 386),
        Offset(302, 370),
        Offset(317, 364),
        Offset(331, 368),
        Offset(343, 380),
        Offset(351, 396),
        Offset(348, 413),
        Offset(339, 427),
        Offset(323, 441),
        Offset(310, 438),
        Offset(300, 424),
        Offset(294, 406),
      ],
    ]);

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

    _addForeground(_hallwaySprite, 1.0, const [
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
    ], room: GameRoom.hallway);

    _addForeground(_securityOfficeSprite, 0.780, const [
      [
        Offset(824, 506),
        Offset(844, 500),
        Offset(906, 500),
        Offset(926, 506),
        Offset(938, 520),
        Offset(934, 558),
        Offset(928, 602),
        Offset(916, 612),
        Offset(914, 630),
        Offset(904, 640),
        Offset(884, 642),
        Offset(850, 646),
        Offset(850, 672),
        Offset(900, 686),
        Offset(910, 698),
        Offset(910, 710),
        Offset(898, 716),
        Offset(886, 712),
        Offset(886, 704),
        Offset(850, 694),
        Offset(850, 716),
        Offset(842, 724),
        Offset(830, 720),
        Offset(828, 694),
        Offset(790, 700),
        Offset(782, 712),
        Offset(772, 690),
        Offset(824, 674),
        Offset(824, 646),
        Offset(794, 640),
        Offset(764, 632),
        Offset(756, 626),
        Offset(756, 610),
        Offset(764, 600),
        Offset(810, 596),
        Offset(816, 552),
      ],
    ], room: GameRoom.securityOffice);

    _addForeground(_securityOfficeSprite, 1.0, const [
      [
        Offset(0, 754),
        Offset(108, 754),
        Offset(112, 760),
        Offset(112, 834),
        Offset(222, 834),
        Offset(228, 840),
        Offset(228, 928),
        Offset(0, 928),
      ],
      [
        Offset(1442, 862),
        Offset(1450, 858),
        Offset(1524, 858),
        Offset(1524, 796),
        Offset(1530, 790),
        Offset(1648, 786),
        Offset(1648, 928),
        Offset(1442, 928),
      ],
    ], room: GameRoom.securityOffice);

    final characterPath = characterAsset.replaceFirst('assets/images/', '');

    final characterSprite = await loadSprite(characterPath);

    final walkSheet = await images.load(
      characterPath.replaceFirst('.png', '_walk.png'),
    );

    player = _GuardSprite(sprite: characterSprite, walkSheet: walkSheet);

    _syncPlayer();

    await add(player!);
    await _loadAnimatronics();
    await add(_lighting);

    if (showCollisionDebug) {
      await add(_CollisionDebug(this));
    }
  }

  Future<void> _loadAnimatronics() async {
    const types = [
      AnimatronicType.chica,
      AnimatronicType.bonnie,
      AnimatronicType.freddy,
      AnimatronicType.foxy,
    ];

    for (final type in types) {
      final idleSprite = await loadSprite('animatronics/${type.name}.png');

      final walkingSheet = await images.load(
        'animatronics/${type.name}_walking.png',
      );

      final animatronic = Animatronic(
        type: type,
        idleSprite: idleSprite,
        walkSheet: walkingSheet,
        speedMultiplier: difficulty.speedMultiplier,
      );

      animatronic.paint.colorFilter = const ColorFilter.mode(
        Color(0xFFC1B2CE),
        BlendMode.modulate,
      );

      _animatronics.add(animatronic);

      _enemyAi.add(
        AnimatronicAi<GameRoom>(
          actor: animatronic,
          room: GameRoom.partyRoom,
          feet: Vector2(_stagePositions[_animatronics.length - 1], 0.58),
          activationDelay:
              testConfig?.activationDelayFor(
                type,
                difficulty.activationDelayFor(type),
              ) ??
              difficulty.activationDelayFor(type),
          doors: _aiDoors,
          patrolPoints: _aiPatrols,
          canStand: (room, feet) => _canStand(feet, room),
        ),
      );

      await add(animatronic);
    }

    _syncAnimatronics();
  }

  void _syncAnimatronics() {
    if (size.x <= 0 || size.y <= 0) return;

    for (final ai in _enemyAi) {
      final animatronic = ai.actor;
      final feet = ai.feet;

      final depth = ((feet.y - 0.70) / 0.28).clamp(0.0, 1.0).toDouble();

      final guardHeight = ai.room == GameRoom.securityOffice
          ? 0.42 + 0.06 * depth
          : 0.30 + 0.07 * depth;

      final floorHeight = guardHeight * 1.30;

      final stageProgress = ((feet.y - 0.58) / 0.17).clamp(0.0, 1.0).toDouble();

      final height =
          size.y *
          (ai.isOnStage
              ? 0.25 + (floorHeight - 0.25) * stageProgress
              : floorHeight);

      animatronic.size.setValues(height * 0.85, height);

      animatronic.position.setValues(feet.x * size.x, feet.y * size.y);

      final depthPriority = (feet.y * 10000).round();

      if (animatronic.priority != depthPriority) {
        animatronic.priority = depthPriority;
      }

      animatronic.drawInRoom = ai.room == _currentRoom;
    }
  }

  void _updateAnimatronics(double dt) {
    if (_playerCaught || player == null) return;

    for (final ai in _enemyAi) {
      final previousRoom = ai.room;
      final wasOnStage = ai.isOnStage;

      final caught = ai.update(
        dt,
        playerRoom: _currentRoom,
        playerFeet: _feet,
        viewport: size,
      );

      if (!caught && ai.actor.type == AnimatronicType.freddy) {
        final leftStage = wasOnStage && !ai.isOnStage;

        final changedRoom = previousRoom != ai.room;

        if (leftStage || changedRoom) {
          onFreddyLaugh?.call(ai.room);
        }
      }

      if (testConfig?.debugLogs == true) {
        if (wasOnStage && !ai.isOnStage) {
          debugPrint('[TESTE] ${ai.actor.type.name} abandonou o palco.');
        }

        if (previousRoom != ai.room) {
          debugPrint(
            '[TESTE] ${ai.actor.type.name}: '
            '${previousRoom.name} -> ${ai.room.name}',
          );
        }
      }

      if (caught &&
          testConfig?.invulnerable != true &&
          onPlayerCaught != null) {
        _playerCaught = true;

        stopMoving();
        player?.setMotion(0, 0);

        for (final enemy in _enemyAi) {
          enemy.actor.stopMoving();
        }

        onPlayerCaught?.call(ai.actor.type);
        break;
      }
    }

    _syncAnimatronics();
  }

  void _addForeground(
    Sprite sprite,
    double depth,
    List<List<Offset>> shapes, {
    GameRoom room = GameRoom.partyRoom,
  }) {
    final layer = _RoomForeground(
      sprite,
      size.clone(),
      depth,
      shapes,
      room: room,
    );

    layer.drawInRoom = _currentRoom == room;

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

  bool _detectDeskProximity() {
    return _currentRoom == GameRoom.securityOffice &&
        _feet.x >= 0.320 &&
        _feet.x <= 0.680 &&
        _feet.y >= 0.759 &&
        _feet.y <= 0.855;
  }

  void _updateDeskProximity() {
    final nearby = _detectDeskProximity();

    if (nearby == _isNearDesk) return;

    _isNearDesk = nearby;
    onDeskProximityChanged?.call(nearby);
  }

  GameRoom? _detectExit() {
    switch (_currentRoom) {
      case GameRoom.partyRoom:
        if (_feet.x >= 0.045 &&
            _feet.x <= 0.135 &&
            _feet.y >= 0.735 &&
            _feet.y <= 0.772) {
          return GameRoom.hallway;
        }
        break;

      case GameRoom.hallway:
        if (_feet.x >= 0.180 &&
            _feet.x <= 0.300 &&
            _feet.y >= 0.740 &&
            _feet.y <= 0.790) {
          return GameRoom.partyRoom;
        }

        if (_feet.x >= 0.790 &&
            _feet.x <= 0.915 &&
            _feet.y >= 0.740 &&
            _feet.y <= 0.790) {
          return GameRoom.securityOffice;
        }
        break;

      case GameRoom.securityOffice:
        if (_feet.x >= 0.065 &&
            _feet.x <= 0.180 &&
            _feet.y <= _floorTop(_feet.x) + 0.080) {
          return GameRoom.hallway;
        }
        break;
    }

    return null;
  }

  void _updateExitProximity() {
    final destination = _detectExit();

    if (destination == _exitDestination) return;

    _exitDestination = destination;
    onExitProximityChanged?.call(destination != null);
  }

  bool changeRoom() {
    final destination = _exitDestination;

    if (destination == null || background == null || player == null) {
      return false;
    }

    stopMoving();
    player?.setMotion(0, 0);

    final previousRoom = _currentRoom;

    _currentRoom = destination;

    switch (_currentRoom) {
      case GameRoom.partyRoom:
        background!.sprite = _partyRoomSprite;
        _feet.setValues(0.160, 0.755);
        break;

      case GameRoom.hallway:
        background!.sprite = _hallwaySprite;

        if (previousRoom == GameRoom.securityOffice) {
          _feet.setValues(0.850, 0.810);
        } else {
          _feet.setValues(0.240, 0.810);
        }
        break;

      case GameRoom.securityOffice:
        background!.sprite = _securityOfficeSprite;
        _feet.setValues(0.120, 0.840);
        break;
    }

    for (final layer in _foreground) {
      layer.drawInRoom = layer.room == _currentRoom;
    }

    background!.size = size.clone();

    _syncPlayer();
    _syncAnimatronics();
    _updateExitProximity();
    _updateDeskProximity();

    return true;
  }

  double _floorTop(double x, [GameRoom? room]) {
    switch (room ?? _currentRoom) {
      case GameRoom.partyRoom:
        if (x >= 0.940) {
          return 0.770;
        }
        return 0.735;

      case GameRoom.hallway:
        return 0.735;

      case GameRoom.securityOffice:
        if (x <= 0.140) {
          return 0.765 + (0.140 - x) * 0.35;
        }

        if (x < 0.230) {
          return 0.735 + ((0.230 - x) / 0.090) * 0.030;
        }

        if (x > 0.820) {
          return 0.735 + (x - 0.820) * 0.80;
        }

        return 0.735;
    }
  }

  double _floorBottomFor(GameRoom room) {
    switch (room) {
      case GameRoom.partyRoom:
        return 0.987;
      case GameRoom.hallway:
        return 0.900;
      case GameRoom.securityOffice:
        return 0.970;
    }
  }

  Rect _footbox(Vector2 feet) => Rect.fromLTRB(
    feet.x - 0.008,
    feet.y - 0.006,
    feet.x + 0.008,
    feet.y + 0.003,
  );

  bool _canStand(Vector2 feet, [GameRoom? room]) {
    final hitbox = _footbox(feet);
    final activeRoom = room ?? _currentRoom;

    final bool inOffice = activeRoom == GameRoom.securityOffice;

    final double leftWall = inOffice ? 0.065 : 0.025;

    final double rightWall = inOffice ? 0.935 : 0.955;

    if (hitbox.left < leftWall ||
        hitbox.right > rightWall ||
        hitbox.top < _floorTop(feet.x, activeRoom) ||
        hitbox.bottom > _floorBottomFor(activeRoom)) {
      return false;
    }

    return !_obstaclesFor(activeRoom)
        .any((obstacle) => obstacle.overlaps(hitbox));
  }

  void _syncPlayer() {
    final character = player;

    if (character == null || size.x <= 0 || size.y <= 0) {
      return;
    }

    final depth = ((_feet.y - 0.70) / 0.28).clamp(0.0, 1.0).toDouble();

    final height =
        size.y *
        (_currentRoom == GameRoom.securityOffice
            ? 0.42 + 0.06 * depth
            : 0.30 + 0.07 * depth);

    character.size.setValues(height * 96 / 128, height);

    character.position.setValues(_feet.x * size.x, _feet.y * size.y);

    character.priority = (_feet.y * 10000).round();
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (_playerCaught) return;

    _updateAnimatronics(dt);

    if (_playerCaught) return;

    final character = player;

    if (character == null || size.x <= 0 || size.y <= 0) {
      return;
    }

    final length = math.sqrt(movementX * movementX + movementY * movementY);

    if (length < 0.001) {
      character.setMotion(0, 0);
      return;
    }

    final divisor = math.max(1.0, length);
    final dx = movementX / divisor;
    final dy = movementY / divisor;

    final stepTime = math.min(dt, 0.05);
    final steps = math.max(1, (stepTime * 120).ceil());

    final distance = playerSpeed * size.y / 420 * stepTime / steps;

    final previousFeet = _feet.clone();

    for (var i = 0; i < steps; i++) {
      final nextX = Vector2(_feet.x + dx * distance / size.x, _feet.y);

      if (_canStand(nextX)) {
        _feet.x = nextX.x;
      }

      final nextY = Vector2(_feet.x, _feet.y + dy * distance * 0.68 / size.y);

      if (_canStand(nextY)) {
        _feet.y = nextY.y;
      }
    }

    final actualMovementX = (_feet.x - previousFeet.x) * size.x;

    final actualMovementY = (_feet.y - previousFeet.y) * size.y / 0.68;

    character.setMotion(actualMovementX, actualMovementY);

    _syncPlayer();
    _updateExitProximity();
    _updateDeskProximity();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);

    background?.size = size.clone();

    for (final layer in _foreground) {
      layer.size = size.clone();
    }

    _syncPlayer();
    _syncAnimatronics();
  }
}

class _RoomForeground extends SpriteComponent {
  _RoomForeground(
    Sprite sprite,
    Vector2 roomSize,
    double depth,
    this.shapes, {
    this.room = GameRoom.partyRoom,
  }) : super(
         sprite: sprite,
         size: roomSize,
         priority: (depth * 10000).round(),
       ) {
    paint.filterQuality = FilterQuality.none;
  }

  final List<List<Offset>> shapes;
  final GameRoom room;

  bool drawInRoom = true;

  @override
  void render(Canvas canvas) {
    if (!drawInRoom) return;

    final path = Path();

    for (final shape in shapes) {
      path.addPolygon(
        shape
            .map((p) => Offset(p.dx * size.x / 1648, p.dy * size.y / 928))
            .toList(),
        true,
      );
    }

    canvas.save();

    canvas.clipPath(path, doAntiAlias: false);

    super.render(canvas);

    canvas.restore();
  }
}

class _GuardSprite extends AnimatedGuard {
  _GuardSprite({required super.sprite, super.walkSheet}) {
    paint.filterQuality = FilterQuality.none;

    paint.colorFilter = const ColorFilter.mode(
      Color(0xFFC1B2CE),
      BlendMode.modulate,
    );
  }

  final Paint _shadow = Paint()..color = const Color(0x99000000);

  @override
  void render(Canvas canvas) {
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.x / 2, size.y - 1),
        width: size.x * 0.62,
        height: size.x * 0.065,
      ),
      _shadow,
    );

    super.render(canvas);
  }
}

class _CollisionDebug extends Component {
  _CollisionDebug(this.game) : super(priority: 20000);

  final TheLastShiftGame game;

  @override
  void render(Canvas canvas) {
    final obstaclePaint = Paint()..color = const Color(0x66FF3030);

    for (final obstacle in game.obstacles) {
      canvas.drawRect(obstacle, obstaclePaint);
    }

    final feet = game._footbox(game._feet);

    final rect = Rect.fromLTRB(
      feet.left * game.size.x,
      feet.top * game.size.y,
      feet.right * game.size.x,
      feet.bottom * game.size.y,
    );

    canvas.drawRect(rect, Paint()..color = const Color(0xFF40FF80));
  }
}

extension SecurityCameraRendering on TheLastShiftGame {
  void renderSecurityCamera(Canvas canvas, Size viewport, GameRoom room) {
    final game = this;
    final sceneSize = game.size;

    if (game.background == null ||
        sceneSize.x <= 0 ||
        sceneSize.y <= 0 ||
        viewport.width <= 0 ||
        viewport.height <= 0) {
      return;
    }

    final Sprite roomSprite;

    switch (room) {
      case GameRoom.partyRoom:
        roomSprite = game._partyRoomSprite;
        break;

      case GameRoom.hallway:
        roomSprite = game._hallwaySprite;
        break;

      case GameRoom.securityOffice:
        roomSprite = game._securityOfficeSprite;
        break;
    }

    canvas.save();

    canvas.clipRect(Rect.fromLTWH(0, 0, viewport.width, viewport.height));

    canvas.scale(viewport.width / sceneSize.x, viewport.height / sceneSize.y);

    final roomPaint = Paint()..filterQuality = FilterQuality.none;

    roomSprite.render(
      canvas,
      position: Vector2.zero(),
      size: sceneSize,
      overridePaint: roomPaint,
    );

    final components = <PositionComponent>[
      ...game._enemyAi.where((ai) => ai.room == room).map((ai) => ai.actor),
      ...game._foreground.where((layer) => layer.room == room),
    ];

    components.sort((a, b) => a.priority.compareTo(b.priority));

    for (final component in components) {
      if (component is Animatronic) {
        canvas.save();

        canvas.translate(
          component.position.x - component.size.x / 2,
          component.position.y - component.size.y,
        );

        component.renderForCamera(canvas);

        canvas.restore();
      } else if (component is _RoomForeground) {
        final path = Path();

        for (final shape in component.shapes) {
          path.addPolygon(
            shape
                .map(
                  (point) => Offset(
                    point.dx * sceneSize.x / 1648,
                    point.dy * sceneSize.y / 928,
                  ),
                )
                .toList(),
            true,
          );
        }

        canvas.save();

        canvas.clipPath(path, doAntiAlias: false);

        component.sprite?.render(
          canvas,
          position: Vector2.zero(),
          size: sceneSize,
          overridePaint: component.paint,
        );

        canvas.restore();
      }
    }

    canvas.drawRect(
      Rect.fromLTWH(0, 0, sceneSize.x, sceneSize.y),
      Paint()
        ..color = game.emergencyLightsOn
            ? const Color(0x66000000)
            : const Color(0xB0000000),
    );

    canvas.restore();
  }
}
