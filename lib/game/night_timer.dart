import 'dart:async';

import 'package:flutter/foundation.dart';

class NightTimer extends ChangeNotifier {
  static const int secondsPerGameHour = 60;
  static const int totalGameHours = 6;

  static const int totalSeconds = secondsPerGameHour * totalGameHours;

  final bool unlimitedTime;

  NightTimer({this.unlimitedTime = false});

  final Stopwatch _stopwatch = Stopwatch();

  Timer? _timer;

  int _elapsedSeconds = 0;

  int get elapsedSeconds => _elapsedSeconds;

  bool get isRunning => _stopwatch.isRunning;

  bool get isFinished => !unlimitedTime && _elapsedSeconds >= totalSeconds;

  double get progress =>
      (_elapsedSeconds / totalSeconds).clamp(0.0, 1.0).toDouble();

  int get gameMinutes =>
      (_elapsedSeconds.clamp(0, totalSeconds).toInt() * 60) ~/
      secondsPerGameHour;

  int get currentHour => gameMinutes ~/ 60;

  int get currentMinute => gameMinutes % 60;

  String get formattedTime {
    final hours = currentHour.toString().padLeft(2, '0');

    final minutes = currentMinute.toString().padLeft(2, '0');

    return '$hours:$minutes';
  }

  void start() {
    if (isRunning || isFinished) return;

    _stopwatch.start();

    _timer?.cancel();

    _timer = Timer.periodic(
      const Duration(milliseconds: 200),
      (_) => _updateTime(),
    );
  }

  void _updateTime() {
    final actualElapsedSeconds = _stopwatch.elapsed.inSeconds;

    final newElapsedSeconds = unlimitedTime
        ? actualElapsedSeconds
        : actualElapsedSeconds.clamp(0, totalSeconds).toInt();

    if (newElapsedSeconds == _elapsedSeconds) {
      return;
    }

    _elapsedSeconds = newElapsedSeconds;

    if (isFinished) {
      _stopwatch.stop();

      _timer?.cancel();
      _timer = null;
    }

    notifyListeners();
  }

  void pause() {
    _stopwatch.stop();

    _timer?.cancel();
    _timer = null;

    _updateTime();
  }

  void resume() {
    start();
  }

  void reset() {
    _timer?.cancel();
    _timer = null;

    _stopwatch.stop();
    _stopwatch.reset();

    _elapsedSeconds = 0;

    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _stopwatch.stop();

    super.dispose();
  }
}
