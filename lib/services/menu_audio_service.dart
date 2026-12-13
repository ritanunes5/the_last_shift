import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MenuAudioService {
  MenuAudioService({this.ambienceEnabled = true}) {
    _mutedPreference.addListener(_onMuteChanged);
  }

  final bool ambienceEnabled;

  final AudioPlayer _ambiencePlayer = AudioPlayer();
  final AudioPlayer _effectsPlayer = AudioPlayer();

  static const double ambienceVolume = 0.35;
  static const double clickVolume = 0.50;
  static const double startVolume = 0.65;

  static const String _muteKey = 'audio_muted';

  static final ValueNotifier<bool> _mutedPreference = ValueNotifier<bool>(
    false,
  );

  static ValueListenable<bool> get mutedListenable => _mutedPreference;

  static bool get _isMuted => _mutedPreference.value;

  static Future<void> loadPreferences() async {
    try {
      final preferences = SharedPreferencesAsync();

      _mutedPreference.value = await preferences.getBool(_muteKey) ?? false;
    } catch (error) {
      debugPrint('Erro ao carregar preferencias de audio: $error');
    }
  }

  static Future<void> saveMutedPreference(bool muted) async {
    final preferences = SharedPreferencesAsync();

    await preferences.setBool(_muteKey, muted);

    _mutedPreference.value = muted;
  }

  bool _isActive = false;
  bool _ambienceStarted = false;
  bool _isPlaying = false;
  bool _isDisposed = false;

  Future<void> _pending = Future<void>.value();

  bool get isMuted => _isMuted;
  bool get isPlaying => _isPlaying;

  Future<void> _enqueue(Future<void> Function() action) {
    _pending = _pending.then((_) async {
      try {
        await action();
      } catch (error) {
        debugPrint('Erro no áudio do menu: $error');
      }
    });

    return _pending;
  }

  void _onMuteChanged() {
    if (_isDisposed) return;

    _enqueue(() async {
      if (_isDisposed) return;

      if (_isMuted) {
        await _effectsPlayer.stop();
      }

      await _syncAmbience();
    });
  }

  Future<void> setActive(bool active) {
    if (_isDisposed) return Future<void>.value();

    _isActive = active;

    return _enqueue(_syncAmbience);
  }

  Future<void> _syncAmbience() async {
    if (_isDisposed || !ambienceEnabled) return;

    if (!_isActive || _isMuted) {
      if (_isPlaying) {
        await _ambiencePlayer.pause();
        _isPlaying = false;
      }

      return;
    }

    if (_isPlaying) return;

    if (!_ambienceStarted) {
      await _ambiencePlayer.setReleaseMode(ReleaseMode.loop);

      await _ambiencePlayer.play(
        AssetSource('audio/menu_ambience.wav'),
        volume: ambienceVolume,
      );

      _ambienceStarted = true;
    } else {
      await _ambiencePlayer.resume();
    }

    _isPlaying = true;
  }

  Future<void> startAmbience() {
    return setActive(true);
  }

  Future<void> pauseAmbience() {
    return setActive(false);
  }

  Future<void> setMuted(bool muted) async {
    if (_isDisposed) return;

    try {
      await saveMutedPreference(muted);
      await _pending;
    } catch (error) {
      debugPrint('Erro ao guardar preferencias de audio: $error');
    }
  }

  Future<void> toggleMute() {
    return setMuted(!_isMuted);
  }

  Future<void> playClick() {
    return _playEffect('audio/menu_click.wav', clickVolume);
  }

  Future<void> playFreddyLaugh({required int level, required double volume}) {
    if (level < 1 || level > 3) {
      return Future<void>.value();
    }

    return _playEffect(
      'audio/freddy_laugh_$level.mp3',
      volume.clamp(0.0, 1.0).toDouble(),
    );
  }

  Future<void> playStart() {
    return _playEffect('audio/menu_start.wav', startVolume);
  }

  Future<void> _playEffect(String asset, double volume) {
    if (_isMuted || _isDisposed || !_isActive) {
      return Future<void>.value();
    }

    return _enqueue(() async {
      if (_isMuted || _isDisposed || !_isActive) {
        return;
      }

      await _effectsPlayer.stop();

      await _effectsPlayer.setReleaseMode(ReleaseMode.stop);

      await _effectsPlayer.play(AssetSource(asset), volume: volume);
    });
  }

  Future<void> suspend() {
    if (_isDisposed) return Future<void>.value();

    _isActive = false;

    return _enqueue(() async {
      if (_isDisposed) return;

      await _effectsPlayer.stop();
      await _syncAmbience();
    });
  }

  Future<void> dispose() {
    if (_isDisposed) return _pending;

    _mutedPreference.removeListener(_onMuteChanged);

    _isDisposed = true;
    _isActive = false;

    return _enqueue(() async {
      try {
        await _ambiencePlayer.dispose();
      } finally {
        await _effectsPlayer.dispose();
        _isPlaying = false;
      }
    });
  }
}
