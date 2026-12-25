import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'catalog.dart';
import 'sim.dart';

/// Turned on for test phones and screenshots: no ads.
const bool demoMode = bool.fromEnvironment('DEMO');

String dayKey(DateTime d) => '${d.year}-${d.month}-${d.day}';

/// Everything the game saves on the phone.
class GameState extends ChangeNotifier {
  GameState._(this._p);
  final SharedPreferences _p;

  static Future<GameState> load() async => GameState._(await SharedPreferences.getInstance());

  int get coins => _p.getInt('coins') ?? Coins.start;
  int get world => (_p.getInt('world') ?? 1).clamp(1, worlds.length);
  int get topWorld => (_p.getInt('topWorld') ?? 1).clamp(1, worlds.length);
  int get runs => _p.getInt('runs') ?? 0;
  bool get sound => _p.getBool('sound') ?? true;
  bool get haptics => _p.getBool('haptics') ?? true;
  bool get tutorialDone => _p.getBool('tutorialDone') ?? false;
  String? get dailyDone => _p.getString('dailyDone');
  String get ball => _p.getString('ball') ?? balls.first.id;
  Set<String> get owned => (_p.getStringList('owned') ?? const []).toSet();
  Set<String> get ballsOwned => (_p.getStringList('ballsOwned') ?? const []).toSet();
  bool get allWorldsDone => _p.getBool('allDone') ?? false;

  bool get noAds => demoMode || owned.contains(Products.removeAds) || owned.contains(Products.vip);
  bool get doubler => owned.contains(Products.doubler) || owned.contains(Products.vip);

  int level(String upgradeId) => _p.getInt('up_$upgradeId') ?? 0;
  Map<String, int> get levels => {for (final u in upgrades) u.id: level(u.id)};
  BallStats get stats => BallStats.fromLevels(levels, doubler: doubler);

  /// Best distance in a world, in metres.
  int best(int w) => _p.getInt('best_$w') ?? 0;

  bool ownsBall(BallSkin b) =>
      demoMode || b.free || ballsOwned.contains(b.id) || owned.contains(Products.allBalls) || owned.contains(Products.vip) || (b.productId != null && owned.contains(b.productId));

  bool dailyReady(DateTime now) => dailyDone != dayKey(now);

  Future<void> _done() async => notifyListeners();

  Future<void> addCoins(int n) async {
    await _p.setInt('coins', (coins + n).clamp(0, 999999999));
    await _done();
  }

  /// Takes [n] coins. Returns false when there are not enough.
  Future<bool> spend(int n) async {
    if (coins < n) return false;
    await _p.setInt('coins', coins - n);
    await _done();
    return true;
  }

  Future<bool> buyUpgrade(Upgrade u) async {
    final l = level(u.id);
    if (l >= Upgrade.maxLevel) return false;
    if (!await spend(u.price(l))) return false;
    await _p.setInt('up_${u.id}', l + 1);
    await _done();
    return true;
  }

  /// A free level, for a watched video.
  Future<void> freeUpgrade(Upgrade u) async {
    final l = level(u.id);
    if (l >= Upgrade.maxLevel) return;
    await _p.setInt('up_${u.id}', l + 1);
    await _done();
  }

  /// Saves a finished run. Returns true when it was a new best.
  Future<bool> saveRun(int w, int metres, bool finished) async {
    await _p.setInt('runs', runs + 1);
    final newBest = metres > best(w);
    if (newBest) await _p.setInt('best_$w', metres);
    if (finished) {
      if (w >= worlds.length) {
        await _p.setBool('allDone', true);
      } else {
        await _p.setInt('world', w + 1);
        if (w + 1 > topWorld) await _p.setInt('topWorld', w + 1);
      }
    }
    await _done();
    return newBest;
  }

  Future<void> setWorld(int w) async {
    await _p.setInt('world', w.clamp(1, topWorld));
    await _done();
  }

  Future<void> claimDaily(DateTime now, int amount) async {
    await _p.setString('dailyDone', dayKey(now));
    await addCoins(amount);
  }

  Future<void> setSound(bool v) async {
    await _p.setBool('sound', v);
    await _done();
  }

  Future<void> setHaptics(bool v) async {
    await _p.setBool('haptics', v);
    await _done();
  }

  Future<void> setTutorialDone() async {
    await _p.setBool('tutorialDone', true);
    await _done();
  }

  Future<void> useBall(String id) async {
    await _p.setString('ball', id);
    await _done();
  }

  Future<bool> buyBallWithCoins(BallSkin b) async {
    if (ownsBall(b)) return true;
    if (!await spend(b.coins)) return false;
    await _p.setStringList('ballsOwned', (ballsOwned..add(b.id)).toList());
    await useBall(b.id);
    return true;
  }

  /// A store purchase came in.
  Future<void> grant(String productId) async {
    final pack = Products.coinPacks[productId];
    if (pack != null) {
      await addCoins(pack);
      return;
    }
    await _p.setStringList('owned', (owned..add(productId)).toList());
    for (final b in balls) {
      if (b.productId == productId) await useBall(b.id);
    }
    await _done();
  }
}
