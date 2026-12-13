import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../game/animatronic.dart';
import 'menu_audio_service.dart';

class GameAudioService {
  final MenuAudioService _freddyAudio = MenuAudioService(
    ambienceEnabled: false,
  );

  final AudioPlayer _ambiencePlayer = AudioPlayer();
  final AudioPlayer _effectsPlayer = AudioPlayer();
  final AudioPlayer _jumpscarePlayer = AudioPlayer();

  static const double ambienceVolume = 0.25;
  static const double cameraVolume = 0.30;
  static const double powerFailureVolume = 0.50;
  static const double jumpscareVolume = 0.80;

  bool _isActive = false;
  bool _isDisposed = false;

  bool _hadPower = true;
  bool _camerasWereOpen = false;

  Future<void> _pending = Future<void>.value();

  bool get isMuted => _freddyAudio.isMuted;

  Future<void> _enqueue(Future<void> Function() action) {
    _pending = _pending.then((_) async {
      try {
        await action();
      } catch (error) {
        debugPrint('Erro no áudio do jogo: $error');
      }
    });

    return _pending;
  }

  Future<void> setActive(bool active) {
    if (_isDisposed) return Future<void>.value();

    if (!active) return suspend();

    _isActive = true;

    return _enqueue(() async {
      if (_isDisposed || !_isActive) return;

      await _freddyAudio.setActive(true);

      if (isMuted) return;

      await _jumpscarePlayer.stop();

      if (_ambiencePlayer.state != PlayerState.playing) {
        await _ambiencePlayer.setReleaseMode(ReleaseMode.loop);

        await _ambiencePlayer.play(
          AssetSource('audio/game_ambience.wav'),
          volume: ambienceVolume,
        );
      }
    });
  }

  Future<void> playFreddyLaugh({required int level, required double volume}) {
    if (_isDisposed || !_isActive || isMuted) {
      return Future<void>.value();
    }

    return _freddyAudio.playFreddyLaugh(level: level, volume: volume);
  }

  Future<void> _playEffect(String asset, double volume) {
    if (_isDisposed || !_isActive || isMuted) {
      return Future<void>.value();
    }

    return _enqueue(() async {
      if (_isDisposed || !_isActive || isMuted) return;

      await _effectsPlayer.stop();

      await _effectsPlayer.setReleaseMode(ReleaseMode.stop);

      await _effectsPlayer.play(AssetSource(asset), volume: volume);
    });
  }

  Future<void> playCameraStatic() {
    return _playEffect('audio/camera_static.wav', cameraVolume);
  }

  Future<void> playPowerFailure() {
    return _playEffect('audio/power_failure.wav', powerFailureVolume);
  }

  void updatePowerState({required bool hasPower, required bool camerasOpen}) {
    final powerFailed = _hadPower && !hasPower;

    final camerasOpened = !_camerasWereOpen && camerasOpen;

    _hadPower = hasPower;
    _camerasWereOpen = camerasOpen;

    if (!_isActive || _isDisposed || isMuted) return;

    if (powerFailed) {
      playPowerFailure();
    } else if (camerasOpened) {
      playCameraStatic();
    }
  }

  Future<void> playJumpscare(AnimatronicType type) {
    if (_isDisposed) return Future<void>.value();

    final shouldPlay = _isActive && !isMuted;

    _isActive = false;

    return _enqueue(() async {
      if (_isDisposed) return;

      await _freddyAudio.suspend();
      await _ambiencePlayer.stop();
      await _effectsPlayer.stop();
      await _jumpscarePlayer.stop();

      if (!shouldPlay || isMuted || _isDisposed) return;

      await _jumpscarePlayer.setReleaseMode(ReleaseMode.stop);

      await _jumpscarePlayer.play(
        AssetSource('audio/jumpscare_${type.name}.wav'),
        volume: jumpscareVolume,
      );
    });
  }

  Future<void> suspend() {
    if (_isDisposed) return Future<void>.value();

    _isActive = false;

    return _enqueue(() async {
      await _freddyAudio.suspend();
      await _ambiencePlayer.stop();
      await _effectsPlayer.stop();
      await _jumpscarePlayer.stop();
    });
  }

  Future<void> dispose() {
    if (_isDisposed) return _pending;

    _isDisposed = true;
    _isActive = false;

    return _enqueue(() async {
      await _freddyAudio.dispose();
      await _ambiencePlayer.dispose();
      await _effectsPlayer.dispose();
      await _jumpscarePlayer.dispose();
    });
  }
}
