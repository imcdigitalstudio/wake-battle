import 'models.dart';

/// Works out daily calories and macros from the profile.
///
/// Calories at rest use the Mifflin-St Jeor formula, then an activity factor.
/// Losing or gaining weight moves calories by about 7,700 kcal per kg.
class Plan {
  static const _activity = {
    Activity.low: 1.2,
    Activity.light: 1.375,
    Activity.moderate: 1.55,
    Activity.high: 1.725,
  };

  static double restingKcal(Profile p) {
    final base = 10 * p.weightKg + 6.25 * p.heightCm - 5 * p.age;
    return p.sex == Sex.male ? base + 5 : base - 161;
  }

  static double maintenanceKcal(Profile p) => restingKcal(p) * _activity[p.activity]!;

  static Targets targets(Profile p) {
    final keep = maintenanceKcal(p);
    final change = p.goal == Goal.keep ? 0.0 : p.kgPerWeek * 7700 / 7;
    var kcal = p.goal == Goal.lose ? keep - change : keep + change;
    // Never go below a safe floor.
    final floor = p.sex == Sex.male ? 1500.0 : 1200.0;
    if (kcal < floor) kcal = floor;
    final k = (kcal / 10).round() * 10;

    // Protein: about 1.6 g per kg of goal weight when losing, 1.8 when gaining.
    final proteinPerKg = p.goal == Goal.gain ? 1.8 : (p.goal == Goal.lose ? 1.6 : 1.4);
    final refKg = p.goal == Goal.keep ? p.weightKg : p.goalWeightKg;
    var protein = (proteinPerKg * refKg).round();
    final maxProtein = (k * 0.35 / 4).round();
    if (protein > maxProtein) protein = maxProtein;
    final fat = (k * 0.28 / 9).round();
    final carbs = ((k - protein * 4 - fat * 9) / 4).round().clamp(50, 1000);
    return Targets(kcal: k, protein: protein, carbs: carbs, fat: fat);
  }

  /// Weeks to reach the goal weight at the chosen pace, or null.
  static int? weeksToGoal(Profile p) {
    if (p.goal == Goal.keep || p.kgPerWeek <= 0) return null;
    final diff = (p.weightKg - p.goalWeightKg).abs();
    if (diff < 0.2) return null;
    return (diff / p.kgPerWeek).ceil();
  }

  static DateTime? goalDate(Profile p, {DateTime? from}) {
    final w = weeksToGoal(p);
    if (w == null) return null;
    return (from ?? DateTime.now()).add(Duration(days: w * 7));
  }
}
