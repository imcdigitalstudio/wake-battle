import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'plan.dart';

/// Everything Spoonly keeps, saved on the phone only.
class AppStore {
  AppStore(this._p);
  final SharedPreferences _p;

  static Future<AppStore> load() async => AppStore(await SharedPreferences.getInstance());

  /// Free users get this many AI scans (photo or describe) each day.
  static const freeAiPerDay = 3;

  bool get onboarded => _p.getBool('onboarded') ?? false;
  set onboarded(bool v) => _p.setBool('onboarded', v);

  bool get proCached => _p.getBool('pro') ?? false;
  set proCached(bool v) => _p.setBool('pro', v);

  /// Show the halal check on packaged foods (off unless the user turns it on).
  /// Did the user agree to send meal photos and words to the online AI?
  /// Null until they are asked once.
  bool? get onlineAi => _p.getBool('online_ai');
  set onlineAi(bool? v) => v == null ? _p.remove('online_ai') : _p.setBool('online_ai', v);

  bool get halalCheck => _p.getBool('halal') ?? false;
  set halalCheck(bool v) => _p.setBool('halal', v);

  Profile get profile {
    final s = _p.getString('profile');
    if (s == null) return Profile();
    try {
      return Profile.fromJson(jsonDecode(s) as Map<String, dynamic>);
    } catch (_) {
      return Profile();
    }
  }

  set profile(Profile p) => _p.setString('profile', jsonEncode(p.toJson()));

  /// Targets the user set by hand, or the plan's targets.
  Targets get targets {
    final s = _p.getString('targets');
    if (s != null) {
      try {
        return Targets.fromJson(jsonDecode(s) as Map<String, dynamic>);
      } catch (_) {}
    }
    return Plan.targets(profile);
  }

  set targets(Targets t) => _p.setString('targets', jsonEncode(t.toJson()));
  void resetTargets() => _p.remove('targets');
  bool get customTargets => _p.containsKey('targets');

  // ---- Meals, one list per day ----

  List<Meal> mealsOn(DateTime day) {
    final raw = _p.getStringList('meals:${Units.dayKey(day)}') ?? const [];
    final out = <Meal>[];
    for (final s in raw) {
      try {
        out.add(Meal.fromJson(jsonDecode(s) as Map<String, dynamic>));
      } catch (_) {}
    }
    out.sort((a, b) => a.at.compareTo(b.at));
    return out;
  }

  void _saveDay(DateTime day, List<Meal> meals) {
    final key = 'meals:${Units.dayKey(day)}';
    if (meals.isEmpty) {
      _p.remove(key);
    } else {
      _p.setStringList(key, meals.map((m) => jsonEncode(m.toJson())).toList());
    }
    final days = (_p.getStringList('days') ?? <String>[]).toSet();
    meals.isEmpty ? days.remove(Units.dayKey(day)) : days.add(Units.dayKey(day));
    _p.setStringList('days', days.toList()..sort());
  }

  void saveMeal(Meal m) {
    final list = mealsOn(m.at)..removeWhere((x) => x.id == m.id);
    list.add(m);
    _saveDay(m.at, list);
  }

  void deleteMeal(Meal m) {
    final list = mealsOn(m.at)..removeWhere((x) => x.id == m.id);
    _saveDay(m.at, list);
  }

  /// Days that have at least one meal, oldest first.
  List<String> get loggedDays => _p.getStringList('days') ?? const [];

  /// Days in a row with food logged, counting today or yesterday as the end.
  int streak({DateTime? now}) {
    final days = loggedDays.toSet();
    var d = now ?? DateTime.now();
    d = DateTime(d.year, d.month, d.day);
    if (!days.contains(Units.dayKey(d))) d = d.subtract(const Duration(days: 1));
    var n = 0;
    while (days.contains(Units.dayKey(d))) {
      n++;
      d = d.subtract(const Duration(days: 1));
    }
    return n;
  }

  // ---- Saved meals ("My meals"), to log again with one tap ----

  List<Meal> get savedMeals {
    final raw = _p.getStringList('saved') ?? const [];
    final out = <Meal>[];
    for (final s in raw) {
      try {
        out.add(Meal.fromJson(jsonDecode(s) as Map<String, dynamic>));
      } catch (_) {}
    }
    return out;
  }

  void saveForLater(Meal m) {
    final list = savedMeals..removeWhere((x) => x.title.toLowerCase() == m.title.toLowerCase());
    list.insert(0, m.copyWith(imagePath: ''));
    if (list.length > 100) list.removeRange(100, list.length);
    _p.setStringList('saved', list.map((x) => jsonEncode(x.toJson())).toList());
  }

  void removeSaved(Meal m) {
    final list = savedMeals..removeWhere((x) => x.id == m.id);
    _p.setStringList('saved', list.map((x) => jsonEncode(x.toJson())).toList());
  }

  // ---- Weight ----

  List<WeightEntry> get weights {
    final raw = _p.getStringList('weights') ?? const [];
    final out = <WeightEntry>[];
    for (final s in raw) {
      try {
        out.add(WeightEntry.fromJson(jsonDecode(s) as Map<String, dynamic>));
      } catch (_) {}
    }
    out.sort((a, b) => a.day.compareTo(b.day));
    return out;
  }

  void logWeight(DateTime day, double kg) {
    final d = DateTime(day.year, day.month, day.day);
    final list = weights..removeWhere((w) => Units.dayKey(w.day) == Units.dayKey(d));
    list.add(WeightEntry(d, kg));
    list.sort((a, b) => a.day.compareTo(b.day));
    _p.setStringList('weights', list.map((w) => jsonEncode(w.toJson())).toList());
    final p = profile;
    if (Units.dayKey(list.last.day) == Units.dayKey(d)) {
      p.weightKg = kg;
      profile = p;
    }
  }

  // ---- Free AI scans ----

  String _today() => Units.dayKey(DateTime.now());

  int get aiToday => _p.getString('aiDay') == _today() ? (_p.getInt('aiCount') ?? 0) : 0;
  int get aiLeft => (freeAiPerDay - aiToday).clamp(0, freeAiPerDay);

  void countAi() {
    _p.setString('aiDay', _today());
    _p.setInt('aiCount', aiToday + 1);
  }

  void wipeAll() => _p.clear();
}
