import 'dart:math' as math;

/// One food on a plate, with its own portion and nutrition.
class FoodItem {
  FoodItem({
    required this.name,
    required this.grams,
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.portion = '',
    this.count = 1,
    this.size = 1,
  });

  final String name;

  /// How many pieces, like 6 chicken pieces or 2 chapatis. 1 for rice or curry.
  final int count;

  /// Small 0.7, Medium 1, Large 1.4: how big each piece or serving is.
  final double size;

  /// Weight of this portion in grams (or ml for drinks).
  final double grams;
  final double kcal;
  final double protein;
  final double carbs;
  final double fat;

  /// How a person would say the portion, e.g. "1 cup" or "2 slices".
  final String portion;

  /// The same food with a bigger or smaller portion.
  FoodItem scaled(double factor, {int? count, double? size}) => FoodItem(
    name: name,
    grams: grams * factor,
    kcal: kcal * factor,
    protein: protein * factor,
    carbs: carbs * factor,
    fat: fat * factor,
    portion: factor == 1 ? portion : '',
    count: count ?? this.count,
    size: size ?? this.size,
  );

  /// One piece more or less: 6 chicken pieces become 7.
  FoodItem withCount(int n) => n < 1 || n == count ? this : scaled(n / count, count: n);

  /// Small, Medium or Large: 0.7, 1 or 1.4 of a normal serving.
  FoodItem withSize(double s) => s == size ? this : scaled(s / size, size: s);

  FoodItem copyWith({String? name}) => FoodItem(
    name: name ?? this.name,
    grams: grams,
    kcal: kcal,
    protein: protein,
    carbs: carbs,
    fat: fat,
    portion: portion,
    count: count,
    size: size,
  );

  Map<String, dynamic> toJson() => {
    'n': name,
    'g': _r(grams),
    'k': _r(kcal),
    'p': _r(protein),
    'c': _r(carbs),
    'f': _r(fat),
    if (portion.isNotEmpty) 'u': portion,
    if (count != 1) 'x': count,
    if (size != 1) 'z': size,
  };

  factory FoodItem.fromJson(Map<String, dynamic> j) => FoodItem(
    name: '${j['n'] ?? 'Food'}',
    grams: _d(j['g']),
    kcal: _d(j['k']),
    protein: _d(j['p']),
    carbs: _d(j['c']),
    fat: _d(j['f']),
    portion: '${j['u'] ?? ''}',
    count: (j['x'] is num) ? (j['x'] as num).toInt().clamp(1, 99) : 1,
    size: (j['z'] is num) ? (j['z'] as num).toDouble() : 1,
  );
}

enum MealSource { photo, barcode, text, search, manual, saved }

/// A logged meal: one or more foods eaten together.
class Meal {
  Meal({
    required this.id,
    required this.at,
    required this.title,
    required this.items,
    required this.source,
    this.imagePath = '',
    this.note = '',
    this.halal = '',
  });

  final String id;
  final DateTime at;
  final String title;
  final List<FoodItem> items;
  final MealSource source;

  /// Photo saved on the phone, if the meal came from a photo.
  final String imagePath;

  /// A short tip or note from the estimate.
  final String note;

  /// Halal check result for packaged foods: '', 'ok', 'doubtful', 'no', 'mark'.
  final String halal;

  double get kcal => items.fold(0, (s, i) => s + i.kcal);
  double get protein => items.fold(0, (s, i) => s + i.protein);
  double get carbs => items.fold(0, (s, i) => s + i.carbs);
  double get fat => items.fold(0, (s, i) => s + i.fat);

  Meal copyWith({DateTime? at, String? title, List<FoodItem>? items, String? id, String? imagePath, MealSource? source}) => Meal(
    id: id ?? this.id,
    at: at ?? this.at,
    title: title ?? this.title,
    items: items ?? this.items,
    source: source ?? this.source,
    imagePath: imagePath ?? this.imagePath,
    note: note,
    halal: halal,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'at': at.toIso8601String(),
    't': title,
    'i': items.map((e) => e.toJson()).toList(),
    's': source.name,
    if (imagePath.isNotEmpty) 'img': imagePath,
    if (note.isNotEmpty) 'note': note,
    if (halal.isNotEmpty) 'h': halal,
  };

  factory Meal.fromJson(Map<String, dynamic> j) => Meal(
    id: '${j['id']}',
    at: DateTime.parse('${j['at']}'),
    title: '${j['t'] ?? 'Meal'}',
    items: ((j['i'] as List?) ?? const []).map((e) => FoodItem.fromJson((e as Map).cast<String, dynamic>())).toList(),
    source: MealSource.values.firstWhere((s) => s.name == j['s'], orElse: () => MealSource.manual),
    imagePath: '${j['img'] ?? ''}',
    note: '${j['note'] ?? ''}',
    halal: '${j['h'] ?? ''}',
  );
}

enum Sex { male, female }

enum Goal { lose, keep, gain }

enum Activity { low, light, moderate, high }

/// What the user told us in the first screens.
class Profile {
  Profile({
    this.sex = Sex.female,
    this.age = 30,
    this.heightCm = 168,
    this.weightKg = 75,
    this.goalWeightKg = 68,
    this.activity = Activity.light,
    this.goal = Goal.lose,
    this.kgPerWeek = 0.5,
    this.imperial = true,
  });

  Sex sex;
  int age;
  double heightCm;
  double weightKg;
  double goalWeightKg;
  Activity activity;
  Goal goal;

  /// How fast to lose or gain, in kg per week.
  double kgPerWeek;

  /// Show pounds and feet (USA) instead of kg and cm.
  bool imperial;

  Map<String, dynamic> toJson() => {
    'sex': sex.name,
    'age': age,
    'h': heightCm,
    'w': weightKg,
    'gw': goalWeightKg,
    'a': activity.name,
    'g': goal.name,
    'pace': kgPerWeek,
    'imp': imperial,
  };

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
    sex: Sex.values.firstWhere((e) => e.name == j['sex'], orElse: () => Sex.female),
    age: (j['age'] as num?)?.toInt() ?? 30,
    heightCm: _d(j['h'], 168),
    weightKg: _d(j['w'], 75),
    goalWeightKg: _d(j['gw'], 68),
    activity: Activity.values.firstWhere((e) => e.name == j['a'], orElse: () => Activity.light),
    goal: Goal.values.firstWhere((e) => e.name == j['g'], orElse: () => Goal.lose),
    kgPerWeek: _d(j['pace'], 0.5),
    imperial: j['imp'] != false,
  );
}

/// Daily targets.
class Targets {
  const Targets({required this.kcal, required this.protein, required this.carbs, required this.fat});
  final int kcal;
  final int protein;
  final int carbs;
  final int fat;

  Map<String, dynamic> toJson() => {'k': kcal, 'p': protein, 'c': carbs, 'f': fat};
  factory Targets.fromJson(Map<String, dynamic> j) =>
      Targets(kcal: (j['k'] as num).toInt(), protein: (j['p'] as num).toInt(), carbs: (j['c'] as num).toInt(), fat: (j['f'] as num).toInt());
}

class WeightEntry {
  WeightEntry(this.day, this.kg);
  final DateTime day;
  final double kg;
  Map<String, dynamic> toJson() => {'d': day.toIso8601String(), 'kg': kg};
  factory WeightEntry.fromJson(Map<String, dynamic> j) => WeightEntry(DateTime.parse('${j['d']}'), _d(j['kg']));
}

double _d(Object? v, [double fallback = 0]) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v) ?? fallback;
  return fallback;
}

double _r(double v) => (v * 10).roundToDouble() / 10;

/// Units for showing weight and height.
class Units {
  static const lbPerKg = 2.20462;

  static String weight(double kg, bool imperial, {int digits = 1}) =>
      imperial ? '${(kg * lbPerKg).toStringAsFixed(digits)} lb' : '${kg.toStringAsFixed(digits)} kg';

  static double toDisplayWeight(double kg, bool imperial) => imperial ? kg * lbPerKg : kg;
  static double fromDisplayWeight(double v, bool imperial) => imperial ? v / lbPerKg : v;

  static String height(double cm, bool imperial) {
    if (!imperial) return '${cm.round()} cm';
    final totalIn = (cm / 2.54).round();
    return "${totalIn ~/ 12}' ${totalIn % 12}\"";
  }

  static String dayKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static int clampInt(num v, int lo, int hi) => math.max(lo, math.min(hi, v.round()));
}
