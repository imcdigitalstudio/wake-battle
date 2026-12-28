import 'package:shared_preferences/shared_preferences.dart';

import 'counters.dart';
import 'moves.dart';
import 'theme.dart';

/// Everything the app remembers on the phone.
class Store {
  Store(this._p);

  final SharedPreferences _p;

  static Future<Store> open() async =>
      Store(await SharedPreferences.getInstance());

  int get hour => _p.getInt('hour') ?? 6;
  int get minute => _p.getInt('minute') ?? 0;
  Move get move => Move.values.firstWhere(
    (m) => m.name == _p.getString('move'),
    orElse: () => Move.armsUp,
  );
  int get target => _p.getInt('target') ?? move.defaultTarget;
  bool get enabled => _p.getBool('enabled') ?? false;
  int get streak => _p.getInt('streak') ?? 0;
  int? get lastWinDay => _p.getInt('lastWinDay');
  int get bestStreak => _p.getInt('bestStreak') ?? streak;
  bool get onboarded => _p.getBool('onboarded') ?? false;
  bool get pro => _p.getBool('pro') ?? false;
  bool get askedRating => _p.getBool('askedRating') ?? false;
  Future<void> setAskedRating() => _p.setBool('askedRating', true);

  /// Day numbers of the mornings the person won.
  Set<int> get winDays =>
      (_p.getStringList('winDays') ?? const []).map(int.parse).toSet();

  AppStyle get appStyle =>
      _p.getString('style') == 'pink' ? AppStyle.pink : AppStyle.blue;
  Future<void> setAppStyle(AppStyle s) => _p.setString('style', s.name);

  Future<void> setOnboarded() => _p.setBool('onboarded', true);
  Future<void> setPro(bool v) => _p.setBool('pro', v);

  /// The streak to show today: it drops to 0 if a day was missed.
  int streakToday(DateTime now) {
    final last = lastWinDay;
    if (last == null) return 0;
    final today = dayNumber(now);
    return (last == today || last == today - 1) ? streak : 0;
  }

  Future<void> saveAlarm({
    required int hour,
    required int minute,
    required Move move,
    required int target,
    required bool enabled,
  }) async {
    await _p.setInt('hour', hour);
    await _p.setInt('minute', minute);
    await _p.setString('move', move.name);
    await _p.setInt('target', target);
    await _p.setBool('enabled', enabled);
  }

  /// Call when the person finished their move this morning.
  Future<int> recordWin(DateTime now) async {
    final today = dayNumber(now);
    final s = nextStreak(streak: streak, lastWinDay: lastWinDay, today: today);
    await _p.setInt('streak', s);
    await _p.setInt('lastWinDay', today);
    if (s > bestStreak) await _p.setInt('bestStreak', s);
    final days = winDays..add(today);
    final keep = days.where((d) => d > today - 60).map((d) => '$d').toList();
    await _p.setStringList('winDays', keep);
    return s;
  }
}
