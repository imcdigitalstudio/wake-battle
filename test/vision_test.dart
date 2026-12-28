import 'package:flutter_test/flutter_test.dart';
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
}
