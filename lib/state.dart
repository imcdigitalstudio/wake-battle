import 'dart:math';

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
  int get streak => _p.getInt('streak') ?? 0;
  int get freeHints => _p.getInt('freeHints') ?? 0;

  /// The week number, counted from a Monday, so the weekly goal starts again each Monday.
  static int weekOf(DateTime d) => DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(2024, 1, 1)).inDays ~/ 7;
  int get _week => weekOf(DateTime.now());
  int get weekServed => (_p.getInt('week') ?? -1) == _week ? (_p.getInt('weekServed') ?? 0) : 0;
  bool get weekClaimed => (_p.getInt('weekClaimed') ?? -1) == _week;
  bool get weekReady => !weekClaimed && weekServed >= Coins.weeklyGoal;

  Set<String> get owned => (_p.getStringList('owned') ?? const []).toSet();

  CupStyle get cupData => cupStyles.firstWhere((c) => c.id == cup, orElse: () => cupStyles.first);

  bool ownsCup(CupStyle c) => demoMode || c.free || owned.contains(c.productId) || owned.contains(Products.allCups) || owned.contains(Products.everything);

  bool dailyDoneToday(DateTime now) => dailyDone == dayKey(now);

  Future<void> _set(Future<bool> f) async {
    await f;
    notifyListeners();
  }

  /// Saves a won level. Returns true when this win earned a free hint.
  Future<bool> finishLevel(int n) async {
    await _p.setInt('wins', wins + 1);
    final s = streak + 1;
    await _p.setInt('streak', s);
    final gift = s % Coins.streakForHint == 0;
    if (gift) await _p.setInt('freeHints', freeHints + 1);
    if (n > best) await _p.setInt('best', n);
    await _set(_p.setInt('level', (n + 1).clamp(1, levelCount)));
    return gift;
  }

  /// The win streak ends when a level is restarted or left before it is won.
  Future<void> endStreak() async {
    if (streak == 0) return;
    await _set(_p.setInt('streak', 0));
  }

  Future<void> useFreeHint() => _set(_p.setInt('freeHints', max(0, freeHints - 1)));

  Future<void> addServed(int n) async {
    await _p.setInt('weekServed', weekServed + n);
    await _set(_p.setInt('week', _week));
  }

  /// Opens the weekly prize box. Returns the coins won, or 0.
  Future<int> claimWeekly() async {
    if (!weekReady) return 0;
    await _p.setInt('weekClaimed', _week);
    await addCoins(Coins.weeklyPrize);
    return Coins.weeklyPrize;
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
