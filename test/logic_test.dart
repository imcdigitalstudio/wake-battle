import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spoonly/ai.dart';
import 'package:spoonly/barcode.dart';
import 'package:spoonly/foods.dart';
import 'package:spoonly/models.dart';
import 'package:spoonly/plan.dart';
import 'package:spoonly/screens/describe_screen.dart';
import 'package:spoonly/store.dart';
import 'package:spoonly/vision.dart';

void main() {
  test('plan: woman losing weight gets a sensible target', () {
    final p = Profile(sex: Sex.female, age: 32, heightCm: 168, weightKg: 85, goalWeightKg: 75, activity: Activity.light, goal: Goal.lose, kgPerWeek: 0.5);
    final t = Plan.targets(p);
    // Resting about 1,560, times 1.375 is about 2,150, minus 550 for 0.5 kg a week.
    expect(t.kcal, inInclusiveRange(1550, 1650));
    expect(t.protein, 120);
    expect(t.protein * 4 + t.carbs * 4 + t.fat * 9, closeTo(t.kcal, 40));
    expect(Plan.weeksToGoal(p), 20);
  });

  test('plan: never below a safe floor', () {
    final p = Profile(sex: Sex.female, age: 60, heightCm: 150, weightKg: 50, goalWeightKg: 45, activity: Activity.low, goal: Goal.lose, kgPerWeek: 0.75);
    expect(Plan.targets(p).kcal, 1200);
  });

  test('plan: gaining adds calories', () {
    final keep = Plan.targets(Profile(sex: Sex.male, goal: Goal.keep, weightKg: 70, heightCm: 178, age: 25, activity: Activity.moderate));
    final gain = Plan.targets(Profile(sex: Sex.male, goal: Goal.gain, weightKg: 70, goalWeightKg: 76, heightCm: 178, age: 25, activity: Activity.moderate, kgPerWeek: 0.25));
    expect(gain.kcal - keep.kcal, inInclusiveRange(250, 300));
  });

  test('food search finds common foods', () {
    expect(Foods.search('banana').first.name, 'Banana');
    expect(Foods.search('eggs').first.name, startsWith('Egg'));
    expect(Foods.search('rice').map((f) => f.name), contains('White rice, cooked'));
    expect(Foods.search('zzzz'), isEmpty);
    final egg = Foods.search('egg boiled').first.item(portions: 2);
    expect(egg.kcal, closeTo(155, 1));
    expect(egg.grams, 100);
  });

  test('every built-in food adds up', () {
    for (final f in Foods.all) {
      final sum = f.p * 4 + f.c * 4 + f.f * 9;
      expect((sum - f.kcal).abs(), lessThan(f.kcal * 0.2 + 15), reason: f.name);
    }
  });

  test('typed meal works without the AI', () {
    final items = DescribeScreenTestHook.guess('2 eggs, toast and a latte');
    expect(items.length, 3);
    expect(items.first.grams, closeTo(100, 1));
  });

  test('serving sizes are read from packs', () {
    expect(Packaged.parseServing('30 g'), 30);
    expect(Packaged.parseServing('1 cup (240 ml)'), 240);
    expect(Packaged.parseServing('2 cookies (28g)'), 28);
    expect(Packaged.parseServing('1 oz'), closeTo(28.35, 0.01));
    expect(Packaged.parseServing('1 bar'), isNull);
  });

  test('barcode product turns into a food with a serving', () {
    final p = Barcodes.fromJson('123', {
      'product_name': 'Oat Bar',
      'brands': 'Trail Oats',
      'serving_size': '1 bar (45 g)',
      'nutriments': {'energy-kcal_100g': 400, 'proteins_100g': 20, 'carbohydrates_100g': 50, 'fat_100g': 13},
      'ingredients_text': 'oats, pork gelatin, honey',
    });
    expect(p.servingGrams, 45);
    final it = p.item(45);
    expect(it.kcal, 180);
    expect(it.portion, '1 serving');
    expect(p.halalCode(), 'no');
  });

  test('AI answer is read safely', () {
    final e = MealEstimate.fromJson({
      'title': 'Pasta',
      'confidence': 'high',
      'items': [
        {'name': 'Pasta', 'grams': 200, 'kcal': '316', 'protein': 11.6, 'carbs': 62, 'fat': 1.8, 'portion': '1.5 cups'},
        {'name': '', 'grams': 1},
        'junk',
      ],
    });
    expect(e.items.length, 1);
    expect(e.items.first.kcal, 316);
    expect(e.isFood, isTrue);
    expect(MealEstimate.fromJson({'is_food': false, 'items': []}).isFood, isFalse);
  });

  test('meals, saved meals, streak and weight are kept', () async {
    SharedPreferences.setMockInitialValues({});
    final s = await AppStore.load();
    final now = DateTime(2026, 12, 28, 9);
    for (var i = 0; i < 3; i++) {
      final d = now.subtract(Duration(days: i));
      s.saveMeal(Meal(id: 'm$i', at: d, title: 'Oats', items: [Foods.all[4].item()], source: MealSource.search));
    }
    expect(s.mealsOn(now).length, 1);
    expect(s.streak(now: now), 3);
    s.deleteMeal(s.mealsOn(now).first);
    expect(s.streak(now: now), 2); // today empty, so count from yesterday
    s.saveForLater(Meal(id: 'x', at: now, title: 'Usual lunch', items: [Foods.all[0].item()], source: MealSource.photo, imagePath: '/tmp/a.jpg'));
    expect(s.savedMeals.single.imagePath, '');
    s.logWeight(now, 80);
    s.logWeight(now, 79.5);
    expect(s.weights.length, 1);
    expect(s.profile.weightKg, 79.5);
    expect(s.aiLeft, AppStore.freeAiPerDay);
    s.countAi();
    expect(s.aiLeft, AppStore.freeAiPerDay - 1);
  });

  test('units', () {
    expect(Units.height(180.34, true), "5' 11\"");
    expect(Units.weight(100, true, digits: 0), '220 lb');
  });

  test('free photo AI: Vision words become foods with a normal serving', () {
    final e = MealAi.fromSeen(const [
      Seen('food', 0.95),
      Seen('pizza', 0.81),
      Seen('baked_goods', 0.4),
      Seen('salad', 0.12),
      Seen('cheese', 0.09),
    ]);
    expect(e.isFood, isTrue);
    expect(e.items.length, 1);
    expect(e.items.first.name, startsWith('Pizza'));
    expect(e.confidence, 'high');
    expect(e.alternatives.map((f) => f.name), contains('Green salad, no dressing'));
    final two = MealAi.fromSeen(const [Seen('hamburger', 0.7), Seen('french_fries', 0.55)]);
    expect(two.items.length, 2);
    expect(two.title, 'Cheeseburger and french fries');
    expect(MealAi.fromSeen(const [Seen('food', 0.9), Seen('table', 0.5)]).isFood, isFalse);
  });

  test('fix in words works without the internet', () {
    final eggs = Foods.search('egg fried').first.item(portions: 3);
    final toast = Foods.search('toast white').first.item();
    final m = Meal(id: '1', at: DateTime(2026), title: 'Eggs and toast', items: [eggs, toast], source: MealSource.photo);
    final a = MealAi.localFix(m, 'it was 2 eggs, not 3');
    expect(a.items.first.grams, closeTo(92, 0.5));
    final b = MealAi.localFix(m, 'no toast');
    expect(b.items.length, 1);
    final c = MealAi.localFix(m, 'double the toast');
    expect(c.items[1].kcal, closeTo(toast.kcal * 2, 0.01));
    expect(() => MealAi.localFix(m, 'hello'), throwsA(isA<AiFailed>()));
    final one = Meal(id: '2', at: DateTime(2026), title: 'Pizza', items: [Foods.search('pizza').first.item()], source: MealSource.photo);
    expect(MealAi.localFix(one, 'it was a salad').items.first.name, contains('salad'));
  });
}
