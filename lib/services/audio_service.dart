import 'dart:async';

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';

import 'storage_service.dart';

/// Manages cozy cafe BGM and sound effects with graceful offline/test fallback.
class AudioService extends ChangeNotifier {
  AudioService(this._storage)
      : _sfxEnabled = _storage.sfxEnabled,
        _bgmEnabled = _storage.bgmEnabled;

  final StorageService _storage;
  bool _sfxEnabled;
  bool _bgmEnabled;
  bool _initialized = false;
  bool _bgmPlaying = false;

  bool get sfxEnabled => _sfxEnabled;
  bool get bgmEnabled => _bgmEnabled;

  static const _sfxFiles = [
    'drop.wav',
    'merge_1.wav',
    'merge_2.wav',
    'merge_3.wav',
    'merge_4.wav',
    'fever.wav',
    'click.wav',
    'powerup.wav',
    'gameover.wav',
  ];

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      await FlameAudio.audioCache.loadAll(_sfxFiles);
      if (_bgmEnabled) {
        await startBgm();
      }
    } catch (e) {
      debugPrint('AudioService init skipped/error: $e');
    }
  }

  Future<void> startBgm() async {
    if (!_bgmEnabled || _bgmPlaying) return;
    try {
      FlameAudio.bgm.initialize();
      await FlameAudio.bgm.play('bgm_cafe.wav', volume: 0.28);
      _bgmPlaying = true;
    } catch (e) {
      debugPrint('AudioService BGM error: $e');
    }
  }

  Future<void> stopBgm() async {
    if (!_bgmPlaying) return;
    try {
      await FlameAudio.bgm.stop();
    } catch (_) {}
    _bgmPlaying = false;
  }

  Future<void> setSfxEnabled(bool enabled) async {
    _sfxEnabled = enabled;
    await _storage.setSfxEnabled(enabled);
    notifyListeners();
  }

  Future<void> setBgmEnabled(bool enabled) async {
    _bgmEnabled = enabled;
    await _storage.setBgmEnabled(enabled);
    if (enabled) {
      await startBgm();
    } else {
      await stopBgm();
    }
    notifyListeners();
  }

  void playDrop() => _playSfx('drop.wav', volume: 0.55);

  /// Plays an ascending chime pitch as combo increases (1..4+).
  void playMerge(int comboCount) {
    final idx = comboCount.clamp(1, 4);
    _playSfx('merge_$idx.wav', volume: 0.72);
  }

  void playFever() => _playSfx('fever.wav', volume: 0.80);

  void playClick() => _playSfx('click.wav', volume: 0.45);

  void playPowerUp() => _playSfx('powerup.wav', volume: 0.70);

  void playGameOver() => _playSfx('gameover.wav', volume: 0.65);

  void _playSfx(String file, {double volume = 0.6}) {
    if (!_sfxEnabled) return;
    unawaited(
      FlameAudio.play(file, volume: volume).catchError((Object e) {
        debugPrint('SFX playback skipped ($file): $e');
        return AudioPlayer();
      }),
    );
  }

  @override
  void dispose() {
    unawaited(stopBgm());
    super.dispose();
  }
}
