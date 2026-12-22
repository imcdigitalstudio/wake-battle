import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'catalog.dart';
import 'levels.dart';

/// Turned on for test phones and screenshots: no ads, all cups open.
const bool demoMode = bool.fromEnvironment('DEMO');

String dayKey(DateTime d) => '${d.year}-${d.month}-${d.day}';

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
  String get cup => _p.getString('cup') ?? cupStyles.first.id;
  int get coins => _p.getInt('coins') ?? Coins.start;
  int get wins => _p.getInt('wins') ?? 0;
  bool get tutorialDone => _p.getBool('tutorialDone') ?? false;
  String? get dailyDone => _p.getString('dailyDone');
  Set<String> get owned => (_p.getStringList('owned') ?? const []).toSet();

  CupStyle get cupData => cupStyles.firstWhere((c) => c.id == cup, orElse: () => cupStyles.first);

  bool ownsCup(CupStyle c) => demoMode || c.free || owned.contains(c.productId) || owned.contains(Products.allCups) || owned.contains(Products.everything);

  bool dailyDoneToday(DateTime now) => dailyDone == dayKey(now);

  Future<void> _set(Future<bool> f) async {
    await f;
    notifyListeners();
  }

  Future<void> finishLevel(int n) async {
    await _p.setInt('wins', wins + 1);
    if (n > best) await _p.setInt('best', n);
    await _set(_p.setInt('level', (n + 1).clamp(1, levelCount)));
  }

  Future<void> finishDaily(DateTime now) async {
    await _p.setInt('wins', wins + 1);
    await _set(_p.setString('dailyDone', dayKey(now)));
  }

  Future<void> addCoins(int n) => _set(_p.setInt('coins', (coins + n).clamp(0, 999999)));

  /// Takes [n] coins. Returns false when there are not enough.
  Future<bool> spend(int n) async {
    if (coins < n) return false;
    await _set(_p.setInt('coins', coins - n));
    return true;
  }

  Future<void> setLevel(int n) => _set(_p.setInt('level', n.clamp(1, levelCount)));
  Future<void> setSound(bool v) => _set(_p.setBool('sound', v));
  Future<void> setHaptics(bool v) => _set(_p.setBool('haptics', v));
  Future<void> useCup(String id) => _set(_p.setString('cup', id));
  Future<void> setTutorialDone() => _set(_p.setBool('tutorialDone', true));
  bool tipSeen(String name) => demoMode || (_p.getBool('tip_$name') ?? false);
  Future<void> setTipSeen(String name) => _set(_p.setBool('tip_$name', true));

  Future<void> grant(String productId) async {
    final o = owned..add(productId);
    await _p.setStringList('owned', o.toList());
    if (productId == Products.removeAds || productId == Products.everything) {
      await _p.setBool('noAds', true);
    }
    notifyListeners();
  }
}
