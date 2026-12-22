import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'catalog.dart';
import 'levels.dart';

/// Turned on for test phones and Reels: no ads, all items open.
const bool demoMode = bool.fromEnvironment('DEMO');

/// Everything the game saves on the phone.
class GameState extends ChangeNotifier {
  GameState._(this._p);
  final SharedPreferences _p;

  static Future<GameState> load() async => GameState._(await SharedPreferences.getInstance());

  int get level => (_p.getInt('level') ?? 1).clamp(1, levelCount);
  int get best => _p.getInt('best') ?? 0;
  bool get sound => _p.getBool('sound') ?? true;
  bool get haptics => _p.getBool('haptics') ?? true;
  bool get noAds => demoMode || (_p.getBool('noAds') ?? false);
  String get skin => _p.getString('skin') ?? rocketSkins.first.id;
  String get background => _p.getString('bg') ?? backgrounds.first.id;
  int get hints => _p.getInt('hints') ?? 3;
  int get shuffles => _p.getInt('shuffles') ?? 3;
  int get removes => _p.getInt('removes') ?? 2;
  int get wins => _p.getInt('wins') ?? 0;
  bool get tutorialDone => _p.getBool('tutorialDone') ?? false;
  Set<String> get owned => (_p.getStringList('owned') ?? const []).toSet();

  RocketSkin get skinData => rocketSkins.firstWhere((s) => s.id == skin, orElse: () => rocketSkins.first);
  Background get backgroundData => backgrounds.firstWhere((b) => b.id == background, orElse: () => backgrounds.first);

  bool ownsSkin(RocketSkin s) => demoMode || s.free || owned.contains(s.productId) || owned.contains(Products.allItems) || owned.contains(Products.everything);
  bool ownsBackground(Background b) => demoMode || b.free || owned.contains(b.productId) || owned.contains(Products.allItems) || owned.contains(Products.everything);

  Future<void> _set(Future<bool> f) async {
    await f;
    notifyListeners();
  }

  Future<void> finishLevel(int n) async {
    await _p.setInt('wins', wins + 1);
    if (n > best) await _p.setInt('best', n);
    await _set(_p.setInt('level', (n + 1).clamp(1, levelCount)));
  }

  Future<void> setLevel(int n) => _set(_p.setInt('level', n.clamp(1, levelCount)));
  Future<void> setSound(bool v) => _set(_p.setBool('sound', v));
  Future<void> setHaptics(bool v) => _set(_p.setBool('haptics', v));
  Future<void> useSkin(String id) => _set(_p.setString('skin', id));
  Future<void> useBackground(String id) => _set(_p.setString('bg', id));
  Future<void> setHints(int v) => _set(_p.setInt('hints', v.clamp(0, 99)));
  Future<void> setShuffles(int v) => _set(_p.setInt('shuffles', v.clamp(0, 99)));
  Future<void> setRemoves(int v) => _set(_p.setInt('removes', v.clamp(0, 99)));
  /// Daily gift: 1 Hint and 1 Shuffle once a day, from the second day on.
  /// Returns true when today's gift was just given.
  Future<bool> takeDailyGift(DateTime now) async {
    if (demoMode) return false;
    final today = '${now.year}-${now.month}-${now.day}';
    final last = _p.getString('giftDay');
    if (last == today) return false;
    await _p.setString('giftDay', today);
    if (last == null) return false; // first day: the starter items are the gift
    await _p.setInt('hints', (hints + 1).clamp(0, 99));
    await _set(_p.setInt('shuffles', (shuffles + 1).clamp(0, 99)));
    return true;
  }

  Future<void> setTutorialDone() => _set(_p.setBool('tutorialDone', true));

  Future<void> grant(String productId) async {
    final o = owned..add(productId);
    await _p.setStringList('owned', o.toList());
    if (productId == Products.removeAds || productId == Products.everything) {
      await _p.setBool('noAds', true);
    }
    notifyListeners();
  }
}
