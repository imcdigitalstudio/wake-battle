import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'state.dart';

/// Short sound effects. No music.
class Sfx {
  Sfx(this.state);
  final GameState state;
  final _players = <String, List<AudioPlayer>>{};
  final _next = <String, int>{};
  bool _ready = false;

  static const names = ['pick', 'drop', 'pop', 'combo', 'win', 'nope', 'button', 'coin', 'tick', 'lose', 'place', 'place_can', 'place_glass', 'place_soft', 'place_fruit'];

  Future<void> init() async {
    try {
      AudioCache.instance = AudioCache(prefix: 'assets/sounds/');
      await AudioPlayer.global.setAudioContext(AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build());
      for (final n in names) {
        final count = n == 'pick' || n == 'drop' || n.startsWith('place') ? 4 : 2;
        final list = <AudioPlayer>[];
        for (var i = 0; i < count; i++) {
          final p = AudioPlayer();
          // No position updates: they would keep the screen redrawing.
          p.positionUpdater = null;
          await p.setPlayerMode(PlayerMode.lowLatency);
          await p.setReleaseMode(ReleaseMode.stop);
          await p.setSource(AssetSource('$n.wav'));
          list.add(p);
        }
        _players[n] = list;
        _next[n] = 0;
      }
      _ready = true;
    } catch (e) {
      debugPrint('sound off: $e');
    }
  }

  void play(String name, {double volume = 1}) {
    if (!_ready || !state.sound) return;
    final list = _players[name];
    if (list == null || list.isEmpty) return;
    final i = _next[name]!;
    _next[name] = (i + 1) % list.length;
    final p = list[i];
    () async {
      try {
        await p.stop();
        await p.setVolume(volume);
        await p.resume();
      } catch (_) {}
    }();
  }

  void buzz({bool strong = false}) {
    if (!state.haptics) return;
    strong ? HapticFeedback.heavyImpact() : HapticFeedback.lightImpact();
  }
}
