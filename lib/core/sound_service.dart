import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Handles low-latency procedural WAV sound effects & tactile haptics.
/// Features an ascending C-Major pentatonic combo chime for rapid block exits.
class SoundService {
  SoundService._();
  static final SoundService instance = SoundService._();

  bool soundEnabled = true;
  bool hapticsEnabled = true;

  int _comboStep = 0;
  DateTime _lastExitTime = DateTime.fromMillisecondsSinceEpoch(0);

  // Pool of lightweight players so overlapping rapid chimes never cut off.
  final List<AudioPlayer> _pool = [];
  int _poolIndex = 0;
  static const int _poolSize = 6;

  void _ensurePool() {
    if (_pool.isNotEmpty) return;
    for (int i = 0; i < _poolSize; i++) {
      final p = AudioPlayer();
      p.setReleaseMode(ReleaseMode.stop);
      _pool.add(p);
    }
  }

  Future<void> _playAsset(String fileName, {double volume = 0.75}) async {
    if (!soundEnabled) return;
    try {
      _ensurePool();
      final player = _pool[_poolIndex % _poolSize];
      _poolIndex++;
      await player.stop();
      await player.setVolume(volume);
      await player.play(AssetSource('sfx/$fileName'));
    } catch (e) {
      debugPrint('SFX play ignored ($fileName): $e');
    }
  }

  void playPickup() {
    _playAsset('pickup.wav', volume: 0.55);
    if (hapticsEnabled) HapticFeedback.selectionClick();
  }

  void playSnap() {
    _playAsset('snap.wav', volume: 0.65);
    if (hapticsEnabled) HapticFeedback.lightImpact();
  }

  /// Crisp Tetris-style mechanical click played on each discrete grid cell step.
  void playGridTick() {
    _playAsset('snap.wav', volume: 0.36);
    if (hapticsEnabled) HapticFeedback.selectionClick();
  }

  void playBump() {
    _playAsset('bump.wav', volume: 0.45);
    if (hapticsEnabled) HapticFeedback.selectionClick();
  }

  void playUiTap() {
    _playAsset('ui_tap.wav', volume: 0.5);
    if (hapticsEnabled) HapticFeedback.selectionClick();
  }

  void playIceCrack() {
    _playAsset('ice_crack.wav', volume: 0.75);
    if (hapticsEnabled) HapticFeedback.mediumImpact();
  }

  /// Plays an ascending pentatonic prism chime and returns the current combo count (1..6).
  int playExitCombo() {
    final now = DateTime.now();
    if (now.difference(_lastExitTime).inMilliseconds <= 3600) {
      _comboStep = (_comboStep + 1).clamp(0, 5);
    } else {
      _comboStep = 0;
    }
    _lastExitTime = now;

    _playAsset('exit_$_comboStep.wav', volume: 0.85);
    if (hapticsEnabled) HapticFeedback.mediumImpact();
    return _comboStep + 1;
  }

  void resetCombo() {
    _comboStep = 0;
    _lastExitTime = DateTime.fromMillisecondsSinceEpoch(0);
  }

  void playWin() {
    _playAsset('win.wav', volume: 0.85);
    if (hapticsEnabled) HapticFeedback.heavyImpact();
  }
}
