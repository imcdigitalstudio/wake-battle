import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'state.dart';

/// Short sound effects. No music.
class Sfx {
  Sfx(this.state);
  final GameState state;
  final _pools = <String, AudioPool>{};
  bool _ready = false;

  static const names = ['tap', 'whoosh', 'blast', 'win', 'lose', 'button'];

  Future<void> init() async {
    try {
      AudioCache.instance = AudioCache(prefix: 'assets/sounds/');
      for (final n in names) {
        _pools[n] = await AudioPool.createFromAsset(
          path: '$n.wav',
          maxPlayers: n == 'whoosh' || n == 'tap' ? 4 : 2,
          playerMode: PlayerMode.lowLatency,
        );
      }
      _ready = true;
    } catch (e) {
      debugPrint('sound off: $e');
    }
  }

  void play(String name, {double volume = 1}) {
    if (!_ready || !state.sound) return;
    try {
      _pools[name]?.start(volume: volume);
    } catch (_) {}
  }

  void buzz({bool strong = false}) {
    if (!state.haptics) return;
    strong ? HapticFeedback.heavyImpact() : HapticFeedback.lightImpact();
  }
}
