import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'demo.dart';
import 'foods.dart';
import 'models.dart';
import 'vision.dart';

/// What the AI says about a photo or a description.
class MealEstimate {
  MealEstimate({
    required this.title,
    required this.items,
    this.confidence = 'medium',
    this.note = '',
    this.isFood = true,
    this.alternatives = const [],
  });
  final String title;

  /// Other foods the photo might be, for a one-tap swap.
  final List<BaseFood> alternatives;
  final List<FoodItem> items;
  final String confidence;
  final String note;
  final bool isFood;

  static MealEstimate fromJson(Map<String, dynamic> j) {
    final items = <FoodItem>[];
    for (final raw in (j['items'] as List? ?? const [])) {
      if (raw is! Map) continue;
      final m = raw.cast<String, dynamic>();
      double n(String k) => (m[k] is num) ? (m[k] as num).toDouble() : double.tryParse('${m[k]}') ?? 0;
      final name = '${m['name'] ?? ''}'.trim();
      if (name.isEmpty) continue;
      items.add(
        FoodItem(
          name: name,
          grams: n('grams'),
          kcal: n('kcal'),
          protein: n('protein'),
          carbs: n('carbs'),
          fat: n('fat'),
          portion: '${m['portion'] ?? ''}',
        ),
      );
    }
    return MealEstimate(
      title: '${j['title'] ?? (items.isNotEmpty ? items.first.name : 'Meal')}',
      items: items,
      confidence: '${j['confidence'] ?? 'medium'}',
      note: '${j['note'] ?? ''}',
      isFood: j['is_food'] != false && items.isNotEmpty,
    );
  }
}

class AiNotReady implements Exception {}

class AiOffline implements Exception {}

class AiFailed implements Exception {
  AiFailed(this.message);
  final String message;
}

/// Counts a meal from a photo or words.
///
/// By default it uses the iPhone's own free image AI (Apple Vision) and the
/// built-in food list: no internet, no cost, the photo stays on the phone.
/// A bigger AI on a server can be switched on later with
/// --dart-define=AI_URL=https://your-site/api --dart-define=APP_KEY=...
class MealAi {
  MealAi({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  static const url = String.fromEnvironment('AI_URL');
  static const appKey = String.fromEnvironment('APP_KEY');
  static const demo = bool.fromEnvironment('DEMO');

  /// True when typed meals and fixes go to the server AI.
  bool get ready => url.isNotEmpty;

  /// Photos always work: on the phone, or on the server when one is set.
  bool get canPhoto => demo || url.isNotEmpty || FoodVision.available;

  Future<MealEstimate> photo(Uint8List jpeg, {String hint = ''}) async {
    // Demo builds have no camera: pretend Vision saw a chicken rice bowl.
    if (demo) return fromSeen(Demo.seenBowl);
    if (url.isEmpty) return onPhone(jpeg);
    return _post({'image': base64Encode(jpeg), 'mime': 'image/jpeg', if (hint.isNotEmpty) 'hint': hint});
  }

  /// The free way: Apple Vision names the foods, our list gives the numbers
  /// for one normal serving of each.
  Future<MealEstimate> onPhone(Uint8List jpeg) async {
    if (!FoodVision.available) throw AiNotReady();
    List<Seen> seen;
    try {
      seen = await FoodVision.classify(jpeg);
    } catch (_) {
      throw AiFailed('Could not read the photo. Please try again.');
    }
    return fromSeen(seen);
  }

  /// Picks the foods to show from what Vision saw.
  static MealEstimate fromSeen(List<Seen> seen) {
    final found = FoodVision.foods(seen);
    if (found.isEmpty) return MealEstimate(title: '', items: const [], isFood: false, alternatives: popular());
    // Scores above 1 come from the food photo model (1 + its confidence).
    double real(double x) => x > 1 ? x - 1 : x;
    final top = found.first.$2;
    final List<(BaseFood, double)> picked;
    if (top > 1) {
      // A dish name is the whole meal, so one or two of them.
      picked = found.where((f) => f.$2 > 1 && real(f.$2) >= 0.1 && real(f.$2) >= real(top) * 0.5).take(2).toList();
    } else {
      picked = found.where((f) => f.$2 >= 0.08 && f.$2 >= top * 0.35).take(3).toList();
    }
    if (picked.isEmpty) picked.add(found.first);
    final items = [for (final f in picked) f.$1.item()];
    final names = picked.map((f) => f.$1.name.split(',').first.toLowerCase()).toList();
    var title = names.length == 1 ? names.first : '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}';
    title = title[0].toUpperCase() + title.substring(1);
    final t = real(top);
    final alts = <BaseFood>[];
    final seenNames = {for (final f in picked) f.$1.name};
    for (final f in [...found.skip(picked.length).map((f) => f.$1), ...popular()]) {
      if (alts.length >= 8) break;
      if (seenNames.add(f.name)) alts.add(f);
    }
    return MealEstimate(
      title: title,
      items: items,
      confidence: t >= 0.5 ? 'high' : (t >= 0.25 ? 'medium' : 'low'),
      note: 'Counted for one normal serving. Pick Small or Large if yours was different.',
      alternatives: alts,
    );
  }

  /// Common meals, shown as quick picks when the guess is wrong.
  static List<BaseFood> popular() => [
        for (final q in ['cheeseburger', 'pizza cheese', 'chicken biryani', 'white rice', 'chicken sandwich', 'roti',
          'chicken curry', 'fried rice', 'green salad', 'pasta', 'scrambled eggs', 'french fries'])
          ...Foods.search(q).take(1),
      ];

  Future<MealEstimate> describe(String text) async {
    return _post({'text': text});
  }

  /// Asks again with the user's correction, e.g. "it was 2 eggs, not 3".
  Future<MealEstimate> fix(Meal meal, String correction) async {
    if (url.isEmpty) return localFix(meal, correction);
    return _post({
      'fix': correction,
      'previous': {'title': meal.title, 'items': meal.items.map((i) => {'name': i.name, 'grams': i.grams, 'portion': i.portion}).toList()},
    });
  }

  /// Understands simple fixes on the phone: "it was 2 eggs", "half the rice",
  /// "no avocado", "double the chicken", "it was a salad".
  static MealEstimate localFix(Meal meal, String correction) {
    final c = ' ${correction.toLowerCase()} ';
    final items = [...meal.items];
    int match() {
      for (var i = 0; i < items.length; i++) {
        final words = items[i].name.toLowerCase().split(RegExp(r'[^a-z]+')).where((w) => w.length > 2);
        for (final w in words) {
          final stem = w.endsWith('s') ? w.substring(0, w.length - 1) : w;
          if (c.contains(stem)) return i;
        }
      }
      return -1;
    }

    var i = match();
    if (i < 0) {
      // Maybe a different food: "it was a salad".
      final hits = Foods.search(correction.replaceAll(RegExp(r'\b(it|was|is|a|an|the|not|actually|just)\b', caseSensitive: false), ' '));
      if (hits.isNotEmpty && items.length <= 1) {
        final f = hits.first;
        return MealEstimate(title: f.name.split(',').first, items: [f.item()], confidence: 'medium', note: 'Changed to ${f.name}.');
      }
      throw AiFailed('Tap the food in the list to change it.');
    }
    final it = items[i];
    if (RegExp(r'\b(no|without|remove|delete|didn.?t have|did not have)\b').hasMatch(c)) {
      items.removeAt(i);
    } else {
      final base = double.tryParse(RegExp(r'^(\d+(?:\.\d+)?) x ').firstMatch(it.portion)?.group(1) ?? '') ?? 1.0;
      final n = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(c);
      double f;
      if (c.contains('half')) {
        f = 0.5;
      } else if (RegExp(r'\b(double|twice)\b').hasMatch(c)) {
        f = 2;
      } else if (RegExp(r'\b(triple|three times)\b').hasMatch(c)) {
        f = 3;
      } else if (n != null) {
        f = double.parse(n[1]!) / base;
      } else if (RegExp(r'\b(more|bigger|large|big)\b').hasMatch(c)) {
        f = 1.5;
      } else if (RegExp(r'\b(less|smaller|small|little)\b').hasMatch(c)) {
        f = 0.7;
      } else {
        throw AiFailed('Tap the food in the list to change it.');
      }
      if (f <= 0 || f > 20) throw AiFailed('Tap the food in the list to change it.');
      items[i] = it.scaled(f);
    }
    return MealEstimate(title: meal.title, items: items, confidence: 'high');
  }

  Future<MealEstimate> _post(Map<String, dynamic> body) async {
    if (url.isEmpty) throw AiNotReady();
    http.Response res;
    try {
      res = await _client
          .post(
            Uri.parse('$url/meal'),
            headers: {'content-type': 'application/json', 'x-app-key': appKey},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 40));
    } catch (_) {
      throw AiOffline();
    }
    if (res.statusCode == 429) throw AiFailed('Too many scans right now. Please try again in a minute.');
    if (res.statusCode != 200) throw AiFailed('Could not read the meal. Please try again.');
    try {
      return MealEstimate.fromJson(jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>);
    } catch (_) {
      throw AiFailed('Could not read the meal. Please try again.');
    }
  }
}
