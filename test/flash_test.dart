import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:spoonly/ai.dart';
import 'package:spoonly/models.dart';
import 'package:spoonly/vision.dart';

/// The photo scan with Gemini Flash, using made-up server answers.
void main() {
  final photo = Uint8List.fromList([1, 2, 3]);
  late List<http.Request> sent;

  MealAi ai(Object answer, {int status = 200}) {
    sent = [];
    return MealAi(
      url: 'https://test.example/api',
      client: MockClient((req) async {
        sent.add(req);
        if (answer is Exception) throw answer;
        return http.Response(jsonEncode(answer), status, headers: {'content-type': 'application/json'});
      }),
    );
  }

  Map<String, dynamic> meal(List<Map<String, dynamic>> items, {bool food = true, bool blurry = false}) =>
      {'is_food': food, 'blurry': blurry, 'title': 'Lunch', 'confidence': 'high', 'note': '', 'items': items};

  setUp(() => FoodVision.debugClassify = (_) async => const [Seen('Hamburger', 0.6, dish: true), Seen('food', 0.9)]);
  tearDown(() => FoodVision.debugClassify = null);

  test('Flash answer becomes the meal, with pieces', () async {
    final m = await ai(meal([
      {'name': 'Fried chicken', 'portion': '6 pieces', 'count': 6, 'grams': 300, 'kcal': 780, 'protein': 60, 'carbs': 27, 'fat': 48},
      {'name': 'Chapati', 'portion': '2 chapatis', 'count': 2, 'grams': 80, 'kcal': 240, 'protein': 7, 'carbs': 40, 'fat': 6},
    ])).photo(photo);
    expect(m.isFood, isTrue);
    expect(m.items.map((i) => i.name), ['Fried chicken', 'Chapati']);
    expect(m.items.first.count, 6);
    expect(m.items.last.count, 2);
    final body = jsonDecode(sent.single.body) as Map;
    expect(body['image'], base64Encode(photo));
    expect(sent.single.url.toString(), 'https://test.example/api/meal');
  });

  test('calories that do not fit the macros are fixed', () async {
    final m = await ai(meal([
      {'name': 'Chicken wrap', 'grams': 250, 'kcal': 2000, 'protein': 30, 'carbs': 45, 'fat': 15},
    ])).photo(photo);
    expect(m.items.single.kcal, 30 * 4 + 45 * 4 + 15 * 9);
  });

  test('far-off calories for a food in our list use the list', () async {
    // White rice is about 130 kcal per 100 g. 900 for 150 g is far off.
    final m = await ai(meal([
      {'name': 'White rice', 'grams': 150, 'kcal': 900, 'protein': 50, 'carbs': 120, 'fat': 24},
    ])).photo(photo);
    expect(m.items.single.kcal, closeTo(195, 15));
    expect(m.items.single.grams, 150);
  });

  test('close calories are kept as Flash said', () async {
    final m = await ai(meal([
      {'name': 'White rice', 'grams': 150, 'kcal': 210, 'protein': 4, 'carbs': 46, 'fat': 0.5},
    ])).photo(photo);
    expect(m.items.single.kcal, 210);
  });

  test('blurry photo', () async {
    final m = await ai(meal([], blurry: true)).photo(photo);
    expect(m.blurry, isTrue);
  });

  test('not food offers common meals', () async {
    final m = await ai(meal([], food: false)).photo(photo);
    expect(m.isFood, isFalse);
    expect(m.blurry, isFalse);
    expect(m.alternatives.length, greaterThan(5));
  });

  test('no internet: the free phone scan runs instead', () async {
    final m = await ai(http.ClientException('offline')).photo(photo);
    expect(m.isFood, isTrue);
    expect(m.items.first.name, 'Cheeseburger');
    expect(m.note, startsWith('No internet'));
  });

  for (final status in [429, 500, 502, 503]) {
    test('server says $status: the free phone scan runs instead', () async {
      final m = await ai({'error': 'x'}, status: status).photo(photo);
      expect(m.items.first.name, 'Cheeseburger');
      expect(m.note, contains('quick scan'));
    });
  }

  test('a broken answer also falls back', () async {
    final m = await ai({'items': 'nope'}).photo(photo);
    expect(m.items, isNotEmpty);
  });

  test('typing uses Flash, and falls back to nothing (the list) when down', () async {
    final m = await ai(meal([
      {'name': 'Scrambled eggs', 'grams': 120, 'kcal': 180, 'protein': 12, 'carbs': 2, 'fat': 14},
    ])).describe('two scrambled eggs');
    expect(m.items.single.name, 'Scrambled eggs');
    expect(jsonDecode(sent.single.body)['text'], 'two scrambled eggs');
    expect(() => ai({'e': 1}, status: 503).describe('eggs'), throwsA(isA<AiDown>()));
  });

  test('fixing a meal falls back to the phone when the server is down', () async {
    final meal0 = Meal(
      id: '1', at: DateTime(2026), title: 'Eggs', source: MealSource.photo,
      items: [FoodItem(name: 'Egg, boiled', grams: 150, kcal: 232, protein: 19, carbs: 2, fat: 16, portion: '3 eggs', count: 3)],
    );
    final m = await ai({'e': 1}, status: 503).fix(meal0, 'it was 2 eggs');
    expect(m.items.single.kcal, closeTo(232 * 2 / 3, 1));
  });

  test('pieces and sizes change the numbers and come back', () {
    final it = FoodItem(name: 'Chicken wings', grams: 180, kcal: 540, protein: 48, carbs: 0, fat: 38, count: 6);
    final seven = it.withCount(7);
    expect(seven.count, 7);
    expect(seven.kcal, closeTo(630, 0.01));
    final big = seven.withSize(1.4);
    expect(big.kcal, closeTo(882, 0.01));
    final back = big.withSize(1).withCount(6);
    expect(back.kcal, closeTo(540, 0.01));
    expect(it.withCount(0).count, 6);
    final j = FoodItem.fromJson(big.toJson());
    expect(j.count, 7);
    expect(j.size, 1.4);
  });
}
