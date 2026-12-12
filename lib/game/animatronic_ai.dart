import 'dart:collection';
import 'dart:math' as math;
import 'package:flame/components.dart';
import 'animatronic.dart';

class AnimatronicDoor<R extends Object> {
  const AnimatronicDoor({
    required this.from,
    required this.to,
    required this.exit,
    required this.arrival,
  });

  final R from;
  final R to;
  final Vector2 exit;
  final Vector2 arrival;
}

class AnimatronicAi<R extends Object> {
  AnimatronicAi({
    required this.actor,
    required this.room,
    required this.feet,
    required this.activationDelay,
    required this.doors,
    required this.patrolPoints,
    required this.canStand,
  });

  final Animatronic actor;
  final Vector2 feet;
  final double activationDelay;

  final List<AnimatronicDoor<R>> doors;
  final Map<R, List<Vector2>> patrolPoints;
  final bool Function(R room, Vector2 feet) canStand;

  R room;
  R? _lastRoom;
  R? _roamRoom;

  double _elapsed = 0;
  double _wait = 0;
  double _chaseRemaining = 0;
  double _replanTimer = 0;

  bool _leftStage = false;

  int _patrolIndex = 0;
  int _patrolVisits = 0;

  Vector2? _pathGoal;
  List<Vector2> _path = [];

  static const int _gridResolution = 50;
  static const int _gridSide = 51;

  bool get isOnStage => !_leftStage;

  bool get isChasing => _chaseRemaining > 0;

  double get _detectionRange {
    switch (actor.type) {
      case AnimatronicType.freddy:
        return 0.30;
      case AnimatronicType.bonnie:
        return 0.36;
      case AnimatronicType.chica:
        return 0.28;
      case AnimatronicType.foxy:
        return 0.42;
    }
  }

  double get _patrolWait {
    switch (actor.type) {
      case AnimatronicType.freddy:
        return 4;
      case AnimatronicType.bonnie:
        return 2;
      case AnimatronicType.chica:
        return 3;
      case AnimatronicType.foxy:
        return 2;
    }
  }

  bool update(
      double dt, {
        required R playerRoom,
        required Vector2 playerFeet,
        required Vector2 viewport,
      }) {
    if (viewport.x <= 0 || viewport.y <= 0) {
      return false;
    }

    dt = dt.clamp(0.0, 0.1).toDouble();

    _elapsed += dt;

    if (_elapsed < activationDelay) {
      actor.stopMoving();
      return false;
    }

    if (!_leftStage) {
      final destination = Vector2(feet.x, 0.750);

      final arrived = _step(
        destination,
        dt,
        viewport,
        checkCollision: false,
      );

      if (arrived && canStand(room, destination)) {
        _leftStage = true;
        actor.stopMoving();
        _resetPath();
      }

      return false;
    }

    _chaseRemaining = math.max(
      0.0,
      _chaseRemaining - dt,
    );

    _replanTimer = math.max(
      0.0,
      _replanTimer - dt,
    );

    final sameRoom = room == playerRoom;

    final playerDistance = sameRoom
        ? _distance(feet, playerFeet, viewport)
        : double.infinity;

    if (sameRoom &&
        playerDistance <=
            viewport.y * _detectionRange &&
        _segmentClear(feet, playerFeet)) {
      _chaseRemaining = 8;
      _wait = 0;
    }

    if (sameRoom &&
        playerDistance <= viewport.y * 0.055 &&
        _segmentClear(feet, playerFeet)) {
      actor.stopMoving();
      return true;
    }

    if (isChasing) {
      _roamRoom = null;

      if (sameRoom) {
        _moveTo(playerFeet, dt, viewport);
      } else {
        _travelTo(playerRoom, dt, viewport);
      }

      return false;
    }

    if (_wait > 0) {
      _wait -= dt;
      actor.stopMoving();
      return false;
    }

    _patrol(dt, viewport);

    return false;
  }

  void _patrol(double dt, Vector2 viewport) {
    final destinationRoom = _roamRoom;

    if (destinationRoom != null &&
        destinationRoom != room) {
      _travelTo(destinationRoom, dt, viewport);
      return;
    }

    _roamRoom = null;

    final points = patrolPoints[room];

    if (points == null || points.isEmpty) {
      actor.stopMoving();
      return;
    }

    if (_patrolVisits >= 2) {
      final availableDoors = doors
          .where((door) => door.from == room)
          .toList();

      if (availableDoors.isNotEmpty) {
        final nextDoor = availableDoors.firstWhere(
              (door) => door.to != _lastRoom,
          orElse: () => availableDoors.first,
        );

        _roamRoom = nextDoor.to;

        _travelTo(nextDoor.to, dt, viewport);

        return;
      }
    }

    final target =
    points[_patrolIndex % points.length];

    if (_moveTo(target, dt, viewport)) {
      _patrolIndex++;
      _patrolVisits++;

      _wait = _patrolWait;

      actor.stopMoving();

      _resetPath();
    }
  }

  void _travelTo(
      R destination,
      double dt,
      Vector2 viewport,
      ) {
    if (destination == room) return;

    final door = _nextDoor(destination);

    if (door == null) {
      actor.stopMoving();
      return;
    }

    if (!_moveTo(door.exit, dt, viewport)) {
      return;
    }

    if (!canStand(door.to, door.arrival)) {
      actor.stopMoving();
      return;
    }

    _lastRoom = room;
    room = door.to;

    feet.setValues(
      door.arrival.x,
      door.arrival.y,
    );

    _patrolVisits = 0;

    if (_roamRoom == room) {
      _roamRoom = null;
    }

    actor.stopMoving();

    _resetPath();

    if (!isChasing) {
      _wait = 1.5;
    }
  }

  AnimatronicDoor<R>? _nextDoor(R destination) {
    final queue = Queue<R>()..add(room);

    final visited = <R>{room};

    final firstDoors = <R, AnimatronicDoor<R>>{};

    while (queue.isNotEmpty) {
      final current = queue.removeFirst();

      for (final door in doors) {
        if (door.from != current ||
            visited.contains(door.to)) {
          continue;
        }

        final firstDoor =
            firstDoors[current] ?? door;

        if (door.to == destination) {
          return firstDoor;
        }

        visited.add(door.to);

        firstDoors[door.to] = firstDoor;

        queue.add(door.to);
      }
    }

    return null;
  }

  void _resetPath() {
    _path = [];
    _pathGoal = null;
    _replanTimer = 0;
  }

  bool _moveTo(
      Vector2 target,
      double dt,
      Vector2 viewport,
      ) {
    if (_distance(feet, target, viewport) <= 1) {
      actor.stopMoving();
      return true;
    }

    final previousGoal = _pathGoal;

    final targetChanged =
        previousGoal == null ||
            previousGoal.distanceTo(target) > 0.012;

    if (previousGoal == null ||
        (_replanTimer <= 0 &&
            (targetChanged || _path.isEmpty))) {
      _path = _findPath(target);

      _pathGoal = target.clone();

      _replanTimer = 0.65;
    }

    if (_path.isEmpty) {
      actor.stopMoving();
      return false;
    }

    final waypoint = _path.first;

    final arrived = _step(
      waypoint,
      dt,
      viewport,
    );

    if (arrived) {
      _path.removeAt(0);
    }

    return _distance(
      feet,
      target,
      viewport,
    ) <=
        1;
  }

  bool _step(
      Vector2 target,
      double dt,
      Vector2 viewport, {
        bool checkCollision = true,
      }) {
    final dx =
        (target.x - feet.x) * viewport.x;

    final dy =
        (target.y - feet.y) * viewport.y / 0.68;

    final distance = math.sqrt(
      dx * dx + dy * dy,
    );

    if (distance <= 0.01) {
      feet.setValues(target.x, target.y);
      return true;
    }

    final maxStep =
        actor.movementSpeed *
            viewport.y /
            420 *
            dt;

    final fraction = math.min(
      1.0,
      maxStep / distance,
    );

    final candidate = Vector2(
      feet.x + (target.x - feet.x) * fraction,
      feet.y + (target.y - feet.y) * fraction,
    );

    if (checkCollision &&
        !_segmentClear(feet, candidate)) {
      actor.stopMoving();

      _resetPath();

      return false;
    }

    final motionX =
        (candidate.x - feet.x) * viewport.x;

    final motionY =
        (candidate.y - feet.y) *
            viewport.y /
            0.68;

    feet.setValues(
      candidate.x,
      candidate.y,
    );

    actor.setMotion(motionX, motionY);

    return fraction >= 1.0;
  }

  double _distance(
      Vector2 a,
      Vector2 b,
      Vector2 viewport,
      ) {
    final dx = (a.x - b.x) * viewport.x;

    final dy =
        (a.y - b.y) * viewport.y / 0.68;

    return math.sqrt(dx * dx + dy * dy);
  }

  bool _segmentClear(Vector2 a, Vector2 b) {
    final dx = b.x - a.x;
    final dy = b.y - a.y;

    final length = math.sqrt(
      dx * dx + dy * dy,
    );

    final steps = math.max(
      1,
      (length / 0.001).ceil(),
    );

    for (var i = 1; i <= steps; i++) {
      final fraction = i / steps;

      final point = Vector2(
        a.x + dx * fraction,
        a.y + dy * fraction,
      );

      if (!canStand(room, point)) {
        return false;
      }
    }

    return true;
  }

  Vector2 _gridPoint(int id) {
    return Vector2(
      (id % _gridSide) / _gridResolution,
      (id ~/ _gridSide) / _gridResolution,
    );
  }

  int? _nearestGridNode(Vector2 point) {
    final centerX =
    (point.x * _gridResolution).round();

    final centerY =
    (point.y * _gridResolution).round();

    int? bestId;

    double bestDistance = double.infinity;

    for (var y = math.max(0, centerY - 3);
    y <= math.min(
      _gridResolution,
      centerY + 3,
    );
    y++) {
      for (var x = math.max(0, centerX - 3);
      x <= math.min(
        _gridResolution,
        centerX + 3,
      );
      x++) {
        final id = y * _gridSide + x;

        final candidate = _gridPoint(id);

        if (!canStand(room, candidate)) {
          continue;
        }

        if (!_segmentClear(point, candidate)) {
          continue;
        }

        final distance =
        point.distanceTo(candidate);

        if (distance < bestDistance) {
          bestDistance = distance;
          bestId = id;
        }
      }
    }

    return bestId;
  }

  List<Vector2> _findPath(Vector2 target) {
    if (!canStand(room, target)) {
      return [];
    }

    if (_segmentClear(feet, target)) {
      return [target.clone()];
    }

    final start = _nearestGridNode(feet);
    final end = _nearestGridNode(target);

    if (start == null || end == null) {
      return [];
    }

    final parents = List<int>.filled(
      _gridSide * _gridSide,
      -1,
    );

    final queue = Queue<int>()..add(start);

    parents[start] = start;

    const neighbors = [
      [-1, 0],
      [1, 0],
      [0, -1],
      [0, 1],
      [-1, -1],
      [-1, 1],
      [1, -1],
      [1, 1],
    ];

    while (queue.isNotEmpty) {
      final current = queue.removeFirst();

      if (current == end) {
        break;
      }

      final x = current % _gridSide;
      final y = current ~/ _gridSide;

      final currentPoint = _gridPoint(current);

      for (final offset in neighbors) {
        final nx = x + offset[0];
        final ny = y + offset[1];

        if (nx < 0 ||
            ny < 0 ||
            nx >= _gridSide ||
            ny >= _gridSide) {
          continue;
        }

        final next = ny * _gridSide + nx;

        if (parents[next] != -1) {
          continue;
        }

        final nextPoint = _gridPoint(next);

        if (!canStand(room, nextPoint)) {
          continue;
        }

        if (!_segmentClear(
          currentPoint,
          nextPoint,
        )) {
          continue;
        }

        parents[next] = current;

        queue.add(next);
      }
    }

    if (parents[end] == -1) {
      return [];
    }

    final reversedPath = <Vector2>[];

    var node = end;

    while (node != start) {
      reversedPath.add(_gridPoint(node));
      node = parents[node];
    }

    reversedPath.add(_gridPoint(start));

    final result =
    reversedPath.reversed.toList();

    result.add(target.clone());

    final simplified = <Vector2>[];

    var origin = feet.clone();
    var index = 0;

    while (index < result.length) {
      var furthest = index;

      for (var i = result.length - 1;
      i > index;
      i--) {
        if (_segmentClear(origin, result[i])) {
          furthest = i;
          break;
        }
      }

      final waypoint = result[furthest];

      simplified.add(waypoint);

      origin = waypoint;

      index = furthest + 1;
    }

    return simplified;
  }
}