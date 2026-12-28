import 'ai.dart';
import 'foods.dart';
import 'models.dart';
import 'vision.dart';

/// Sample data for store pictures, Reels and the App Review team.
/// Used only in builds made with --dart-define=DEMO=true.
class Demo {
  /// What Apple Vision might say about a chicken rice bowl photo.
  static const seenBowl = [
    Seen('food', 0.93),
    Seen('chicken', 0.88),
    Seen('brown rice', 0.74),
    Seen('corn', 0.62),
    Seen('tomato', 0.4),
    Seen('salad', 0.3),
    Seen('beans', 0.2),
    Seen('burrito', 0.16),
  ];

  static FoodItem _f(String name, double g, double k, double p, double c, double f, String portion) =>
      FoodItem(name: name, grams: g, kcal: k, protein: p, carbs: c, fat: f, portion: portion);

  static MealEstimate bowl() => MealEstimate(
    title: 'Chicken rice bowl',
    confidence: 'high',
    note: 'Looks like about 1 cup of rice. Tap a food to change the amount.',
    items: [
      _f('Grilled chicken', 140, 231, 43, 0, 5, '1 piece'),
      _f('Brown rice', 160, 197, 4.3, 42, 1.6, '1 cup'),
      _f('Cherry tomatoes', 60, 11, 0.5, 2.3, 0.1, '4 tomatoes'),
      _f('Corn', 40, 38, 1.4, 8.4, 0.6, '1/4 cup'),
      _f('Black beans', 50, 66, 4.5, 12, 0.3, '1/4 cup'),
      _f('Salsa', 30, 11, 0.5, 2, 0.1, '2 tbsp'),
    ],
  );

  static MealEstimate photoEstimate(String hint) {
    final h = hint.toLowerCase();
    if (h.contains('pizza')) {
      return MealEstimate(title: 'Cheese pizza', confidence: 'high', items: [Foods.search('pizza cheese').first.item(portions: 2)]);
    }
    if (h.contains('breakfast') || h.contains('egg')) return breakfast();
    return bowl();
  }

  static MealEstimate breakfast() => MealEstimate(
    title: 'Eggs and toast',
    confidence: 'high',
    items: [
      Foods.search('egg fried').first.item(portions: 2),
      Foods.search('toast whole wheat').first.item(portions: 2),
      Foods.search('avocado').first.item(portions: 0.5),
      _f('Coffee with milk', 240, 30, 1.6, 2.4, 1.6, '1 cup'),
    ],
  );

  static MealEstimate textEstimate(String text) {
    final t = text.toLowerCase();
    if (t.contains('burger')) {
      return MealEstimate(
        title: 'Burger and fries',
        confidence: 'high',
        items: [Foods.search('chicken burger').first.item(), Foods.search('french fries').first.item(), Foods.search('soda cola').first.item()],
      );
    }
    if (t.contains('pizza')) {
      return MealEstimate(title: 'Cheese pizza', confidence: 'high', items: [Foods.search('pizza cheese').first.item(portions: 3)]);
    }
    if (t.contains('latte') || t.contains('muffin')) {
      return MealEstimate(
        title: 'Latte and a muffin',
        confidence: 'high',
        items: [Foods.search('latte').first.item(portions: 1.33), Foods.search('muffin blueberry').first.item()],
      );
    }
    if (t.contains('burrito')) {
      return MealEstimate(title: 'Chicken burrito', confidence: 'high', items: [Foods.search('chicken burrito').first.item(), _f('Guacamole', 60, 96, 1.2, 5, 8.8, '1/4 cup')]);
    }
    if (t.contains('salad')) {
      return MealEstimate(
        title: 'Caesar salad with chicken',
        confidence: 'medium',
        note: 'Most of the calories are in the dressing.',
        items: [Foods.search('caesar salad').first.item(), Foods.search('chicken breast').first.item()],
      );
    }
    if (t.contains('egg') || t.contains('toast')) return breakfast();
    return MealEstimate(
      title: 'Greek yogurt and berries',
      confidence: 'high',
      items: [
        Foods.search('greek yogurt nonfat').first.item(),
        Foods.search('blueberries').first.item(portions: 0.5),
        Foods.search('honey').first.item(),
        Foods.search('granola').first.item(portions: 0.5),
      ],
    );
  }

  static MealEstimate fixEstimate(Meal meal, String correction) {
    final items = [...meal.items];
    // The demo fix halves the food the user names, or the first food.
    final c = correction.toLowerCase();
    var i = items.indexWhere((x) => c.contains(x.name.toLowerCase().split(' ').last));
    if (i < 0) i = 0;
    if (items.isNotEmpty) items[i] = items[i].scaled(0.5);
    return MealEstimate(title: meal.title, items: items, confidence: 'high', note: 'Changed: $correction');
  }

  /// A believable day for the home screen picture.
  static List<Meal> today(DateTime day) {
    DateTime at(int h, int m) => DateTime(day.year, day.month, day.day, h, m);
    final b = breakfast();
    final l = MealAi.fromSeen(seenBowl);
    final s = textEstimate('yogurt');
    return [
      Meal(id: 'd1', at: at(8, 10), title: b.title, items: b.items, source: MealSource.photo, imagePath: 'asset:assets/recipes/egg_scramble.jpg'),
      Meal(id: 'd2', at: at(12, 45), title: l.title, items: l.items, source: MealSource.photo, imagePath: 'asset:assets/demo/bowl.jpg'),
      Meal(id: 'd3', at: at(16, 5), title: s.title, items: s.items, source: MealSource.text, imagePath: 'asset:assets/recipes/yogurt_bowl.jpg'),
    ];
  }

  /// Weight entries for the progress chart: about 5 kg down over 8 weeks.
  static List<WeightEntry> weights(DateTime now) {
    const lb = [198.4, 197.6, 196.9, 196.2, 195.8, 194.6, 194.1, 193.0, 192.6, 191.8, 191.1, 190.6, 189.9, 189.4, 188.6, 188.2];
    final out = <WeightEntry>[];
    for (var i = 0; i < lb.length; i++) {
      final d = now.subtract(Duration(days: (lb.length - 1 - i) * 4));
      out.add(WeightEntry(DateTime(d.year, d.month, d.day), lb[i] / Units.lbPerKg));
    }
    return out;
  }

  static Profile profile() => Profile(
    sex: Sex.female,
    age: 32,
    heightCm: 168,
    weightKg: 188.2 / Units.lbPerKg,
    goalWeightKg: 165 / Units.lbPerKg,
    activity: Activity.light,
    goal: Goal.lose,
    kgPerWeek: 0.5,
    imperial: true,
  );
}
