import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'catalog.dart';

/// Turned on for test phones and screenshots: no ads.
const bool demoMode = bool.fromEnvironment('DEMO');

String dayKey(DateTime d) => '${d.year}-${d.month}-${d.day}';

/// Everything the game saves on the phone.
class GameState extends ChangeNotifier {
  GameState._(this._p);
  final SharedPreferences _p;

  static Future<GameState> load() async => GameState._(await SharedPreferences.getInstance());

  int get level => _p.getInt('level') ?? 1;
  int get coins => _p.getInt('coins') ?? Coins.start;
  int get wins => _p.getInt('wins') ?? 0;
  bool get sound => _p.getBool('sound') ?? true;
  bool get haptics => _p.getBool('haptics') ?? true;
  String? get dailyDone => _p.getString('dailyDone');
  String get theme => _p.getString('theme') ?? themes.first.id;
  Set<String> get owned => (_p.getStringList('owned') ?? const []).toSet();
  Set<String> get themesOwned => (_p.getStringList('themesOwned') ?? const []).toSet();
  int stars(int lv) => _p.getInt('stars_$lv') ?? 0;

  bool get noAds => demoMode || owned.contains(Products.removeAds) || owned.contains(Products.vip);
  bool ownsTheme(FridgeTheme t) => demoMode || t.free || themesOwned.contains(t.id) || owned.contains(Products.allThemes) || owned.contains(Products.vip);
  bool dailyReady(DateTime now) => dailyDone != dayKey(now);

  Future<void> _done() async => notifyListeners();

  Future<void> addCoins(int n) async {
    await _p.setInt('coins', (coins + n).clamp(0, 999999999));
    await _done();
  }

  Future<bool> spend(int n) async {
    if (coins < n) return false;
    await _p.setInt('coins', coins - n);
    await _done();
    return true;
  }

  Future<void> finishLevel(int n, int starCount) async {
    await _p.setInt('wins', wins + 1);
    if (starCount > stars(n)) await _p.setInt('stars_$n', starCount);
    if (n >= level) await _p.setInt('level', n + 1);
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

  Future<void> useTheme(String id) async {
    await _p.setString('theme', id);
    await _done();
  }

  Future<bool> buyTheme(FridgeTheme t) async {
    if (ownsTheme(t)) return true;
    if (!await spend(t.coins)) return false;
    await _p.setStringList('themesOwned', (themesOwned..add(t.id)).toList());
    await useTheme(t.id);
    return true;
  }

  Future<void> grant(String productId) async {
    final pack = Products.coinPacks[productId];
    if (pack != null) {
      await addCoins(pack);
      return;
    }
    await _p.setStringList('owned', (owned..add(productId)).toList());
    await _done();
  }
}
