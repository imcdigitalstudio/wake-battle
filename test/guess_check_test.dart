import 'package:flutter_test/flutter_test.dart';
import 'package:spoonly/ai.dart';
import 'package:spoonly/demo.dart';
import 'package:spoonly/screens/describe_screen.dart';

void main() {
  test('typed meals in the Reels give sensible foods', () {
    for (final t in [
      '3 slices of pepperoni pizza',
      'Burger, fries and a coke',
      'Large latte and a blueberry muffin',
      'Caesar salad with grilled chicken',
      '2 fried eggs, 2 toast, half an avocado, coffee',
      'Greek yogurt with berries',
    ]) {
      final items = DescribeScreenTestHook.guess(t);
      final k = items.fold<double>(0, (s, i) => s + i.kcal);
      final p = items.fold<double>(0, (s, i) => s + i.protein);
      // ignore: avoid_print
      print('$t => ${items.map((i) => '${i.name} ${i.kcal.round()}').join(' | ')} = ${k.round()} kcal, ${p.round()} g protein');
      expect(items, isNotEmpty);
    }
    final b = MealAi.fromSeen(Demo.seenBowl);
    // ignore: avoid_print
    print('bowl => ${b.title}: ${b.items.map((i) => '${i.name} ${i.kcal.round()}').join(' | ')} = ${b.items.fold<double>(0, (s, i) => s + i.kcal).round()}; alts ${b.alternatives.map((a) => a.name)}');
  });
}
