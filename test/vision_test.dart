import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:spoonly/dish_map.dart';
import 'package:spoonly/ai.dart';
import 'package:spoonly/vision.dart';

List<String> names(List<Seen> s) => FoodVision.foods(s).map((f) => f.$1.name).toList();

void main() {
  test('non-food words never become a food', () {
    expect(names(const [Seen('structure', 0.7), Seen('wood_processed', 0.6), Seen('textile', 0.4), Seen('people', 0.3)]), isEmpty);
  });
  test('pizza on a wooden table', () {
    final n = names(const [Seen('food', 0.9), Seen('wood_processed', 0.5), Seen('pizza', 0.42), Seen('dish', 0.6)]);
    expect(n.first, 'Pizza, cheese');
    expect(n.length, 1);
  });
  test('banana in a fruit bowl', () {
    expect(names(const [Seen('fruit', 0.8), Seen('banana', 0.52), Seen('bowl', 0.4)]).first, 'Banana');
  });
  test('only a broad word still gives a guess', () {
    expect(names(const [Seen('fruit', 0.7), Seen('tableware', 0.5)]), ['Fruit salad']);
  });
  test('low but clear foods are shown', () {
    final m = MealAi.fromSeen(const [Seen('food', 0.85), Seen('salad', 0.12), Seen('tomato', 0.07), Seen('chicken', 0.05)]);
    expect(m.title, isNotEmpty);
    expect(m.items.first.name, 'Green salad, no dressing');
  });
  test('vision labels with underscores', () {
    expect(names(const [Seen('french_fries', 0.4), Seen('hamburger', 0.35)]), ['French fries', 'Cheeseburger']);
    expect(names(const [Seen('pepper_veggie', 0.3)]), ['Bell pepper']);
  });
  test('food photo model dishes win over look-alikes', () {
    final m = MealAi.fromSeen(const [
      Seen('Hamburger', 0.55, dish: true), Seen('Pound cake', 0.08, dish: true),
      Seen('dessert', 0.5), Seen('cake', 0.3), Seen('food', 0.9),
    ]);
    expect(m.items.first.name, 'Cheeseburger');
    expect(m.alternatives.map((f) => f.name), contains('Pizza, cheese'));
  });
  test('dish names map to our foods', () {
    String first(String d) => names([Seen(d, 0.5, dish: true)]).first;
    expect(first('Chicago-style pizza'), 'Pizza, cheese');
    expect(first('Hyderabadi biryani'), 'Chicken biryani');
    expect(first('Chicken curry'), 'Chicken curry');
    expect(first('Aloo paratha'), 'Paratha');
    expect(first('Chole bhature'), startsWith('Chole'));
    expect(first('Fried rice'), 'Fried rice');
    expect(first('Chicken sandwich'), 'Chicken sandwich');
    expect(first('Greek salad'), 'Greek salad');
    expect(first('Idli'), 'Idli');
    expect(first('Cheeseburger'), 'Cheeseburger');
  });
  test('nothing found still offers common meals', () {
    final m = MealAi.fromSeen(const [Seen('structure', 0.8)]);
    expect(m.isFood, isFalse);
    expect(m.alternatives.length, greaterThan(5));
  });
  test('every dish the food model knows gets calories', () {
    final m = MealAi.fromSeen(const [Seen('Scampi', 0.6, dish: true), Seen('food', 0.9)]);
    expect(m.isFood, isTrue);
    expect(m.items.first.name, 'Scampi');
    expect(m.items.first.kcal, greaterThan(300));
    final soup = names(const [Seen('Galbi-tang', 0.4, dish: true)]);
    expect(soup, ['Galbi-tang']);
    final labels = File('assets/model/food_labels.txt').readAsLinesSync().skip(1).where((l) => l.trim().isNotEmpty && !l.startsWith('/'));
    for (final l in labels) {
      expect(dishKindOf.containsKey(l), isTrue, reason: l);
      expect(FoodVision.dishFood(l)!.kcal, greaterThan(0));
    }
  });
  test('dish codes and unsure unknown dishes are not shown', () {
    expect(names(const [Seen('/g/11b8_rxx4d', 0.8, dish: true)]), isEmpty);
    expect(names(const [Seen('Efo riro', 0.15, dish: true)]), isEmpty);
    expect(names(const [Seen('Efo riro', 0.5, dish: true)]), ['Efo riro']);
  });
}
