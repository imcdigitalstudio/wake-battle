import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'demo.dart';
import 'dish_map.dart';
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
    this.blurry = false,
    this.alternatives = const [],
  });

  /// The photo was too blurry or dark to read.
  final bool blurry;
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
      final count = n('count').round().clamp(1, 50);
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
          count: count,
        ),
      );
    }
    final blurry = j['blurry'] == true && items.isEmpty;
    final isFood = j['is_food'] != false && items.isNotEmpty;
    return MealEstimate(
      title: '${j['title'] ?? (items.isNotEmpty ? items.first.name : 'Meal')}',
      items: [for (final i in items) checkItem(i)],
      confidence: '${j['confidence'] ?? 'medium'}',
      note: '${j['note'] ?? ''}',
      isFood: isFood,
      blurry: blurry,
      alternatives: isFood ? const [] : MealAi.popular(),
    );
  }

  /// Checks one food from the online AI against Spoonly's own list.
  /// Calories must fit the protein, carbs and fat. When the food is in our
  /// list and its calories for those grams are far off (more than double or
  /// less than half), our list's numbers for the same grams are used.
  static FoodItem checkItem(FoodItem i) {
    var it = i;
    final fromMacros = it.protein * 4 + it.carbs * 4 + it.fat * 9;
    if (fromMacros > 20 && (it.kcal - fromMacros).abs() > fromMacros * 0.3) {
      it = FoodItem(
        name: it.name,
        grams: it.grams,
        kcal: fromMacros,
        protein: it.protein,
        carbs: it.carbs,
        fat: it.fat,
        portion: it.portion,
        count: it.count,
      );
    }
    final base = listMatch(it.name);
    if (base == null || it.grams <= 0 || base.kcal <= 0) return it;
    final per100 = it.kcal / it.grams * 100;
    if (per100 > base.kcal * 2 || per100 < base.kcal / 2) {
      final k = it.grams / 100;
      return FoodItem(
        name: it.name,
        grams: it.grams,
        kcal: base.kcal * k,
        protein: base.p * k,
        carbs: base.c * k,
        fat: base.f * k,
        portion: it.portion,
        count: it.count,
      );
    }
    return it;
  }

  /// A food in our list (or a dish the photo model knows) with the same
  /// name, or null. Only sure matches count: every word of our name must be
  /// in theirs, so "rice" never matches "rice pudding".
  static BaseFood? listMatch(String name) {
    String norm(String x) => x.toLowerCase().replaceAll(RegExp(r'[^a-z ]+'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    final n = norm(name);
    if (n.isEmpty) return null;
    final words = n.split(' ').toSet();
    for (final f in Foods.all) {
      final fn = norm(f.name.split(',').first);
      if (fn == n) return f;
    }
    for (final f in Foods.search(name).take(3)) {
      final fw = norm(f.name.split(',').first).split(' ');
      if (fw.length >= words.length - 1 && fw.every(words.contains)) return f;
    }
    for (final e in dishKindOf.entries) {
      if (norm(e.key) == n && e.value != 'mixed_dish') return FoodVision.dishFood(e.key);
    }
    return null;
  }
}

class AiNotReady implements Exception {}

class AiOffline implements Exception {}

/// The online AI could not answer right now (busy, monthly limit reached,
/// not set up yet, or a broken answer twice). The app falls back.
class AiDown implements Exception {}

class AiFailed implements Exception {
  AiFailed(this.message);
  final String message;
}

/// Counts a meal from a photo or words.
///
/// Photos go to Google's Gemini Flash through Spoonly's own small server
/// (the AI key stays there). When that can't answer (no internet, busy,
/// monthly limit reached) the iPhone's own free scan runs instead, so the
/// app always works. Change the server with --dart-define=AI_URL=...
class MealAi {
  MealAi({http.Client? client, String? url, bool? sample}) : _client = client ?? http.Client(), url = url ?? defaultUrl, sample = sample ?? demo;

  /// Demo builds show a sample meal instead of scanning.
  final bool sample;

  /// False when the user chose the phone scan only, in Settings.
  bool online = true;

  bool get _useServer => url.isNotEmpty && online && !sample;
  final http.Client _client;

  static const defaultUrl = String.fromEnvironment('AI_URL', defaultValue: 'https://spoonly-ai.netlify.app/api');
  final String url;
  static const appKey = String.fromEnvironment('APP_KEY');
  static const demo = bool.fromEnvironment('DEMO');

  /// True when typed meals and fixes go to the server AI.
  bool get ready => _useServer;

  /// Photos always work: on the phone, or on the server when one is set.
  bool get canPhoto => sample || _useServer || FoodVision.available;

  Future<MealEstimate> photo(Uint8List jpeg, {String hint = ''}) async {
    // Demo builds have no camera: pretend Vision saw a chicken rice bowl.
    if (sample) return fromSeen(Demo.seenBowl);
    if (!_useServer) return onPhone(jpeg);
    try {
      return await _post({'image': base64Encode(jpeg), 'mime': 'image/jpeg', if (hint.isNotEmpty) 'hint': hint});
    } on AiOffline {
      return _backup(jpeg, 'No internet, so this is the quick scan on your phone. Please check the foods.');
    } on AiDown {
      return _backup(jpeg, 'The full scan is busy, so this is the quick scan on your phone. Please check the foods.');
    }
  }

  Future<MealEstimate> _backup(Uint8List jpeg, String note) async {
    if (!FoodVision.available) throw AiOffline();
    final est = await onPhone(jpeg);
    return MealEstimate(
      title: est.title,
      items: est.items,
      confidence: est.confidence,
      isFood: est.isFood,
      alternatives: est.alternatives,
      note: est.isFood ? note : est.note,
    );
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
      note: 'Counted for one normal serving. Use S, M, L or + and − on each food if yours was different.',
      alternatives: alts,
    );
  }

  /// Common meals, shown as quick picks when the guess is wrong.
  static List<BaseFood> popular() => [
    for (final q in [
      'chicken burger',
      'pizza cheese',
      'chicken biryani',
      'white rice',
      'chicken sandwich',
      'roti',
      'chicken curry',
      'fried rice',
      'green salad',
      'pasta',
      'scrambled eggs',
      'french fries',
    ])
      ...Foods.search(q).take(1),
  ];

  Future<MealEstimate> describe(String text) async {
    return _post({'text': text});
  }

  /// Asks again with the user's correction, e.g. "it was 2 eggs, not 3".
  Future<MealEstimate> fix(Meal meal, String correction) async {
    if (!_useServer) return localFix(meal, correction);
    try {
      return await _sendFix(meal, correction);
    } on AiOffline {
      return localFix(meal, correction);
    } on AiDown {
      return localFix(meal, correction);
    }
  }

  Future<MealEstimate> _sendFix(Meal meal, String correction) {
    return _post({
      'fix': correction,
      'previous': {
        'title': meal.title,
        'items': meal.items.map((i) => {'name': i.name, 'grams': i.grams, 'portion': i.portion}).toList(),
      },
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
        f = double.parse(n[1]!) / (it.count > 1 ? it.count : base);
      } else if (RegExp(r'\b(more|bigger|large|big)\b').hasMatch(c)) {
        f = 1.5;
      } else if (RegExp(r'\b(less|smaller|small|little)\b').hasMatch(c)) {
        f = 0.7;
      } else {
        throw AiFailed('Tap the food in the list to change it.');
      }
      if (f <= 0 || f > 20) throw AiFailed('Tap the food in the list to change it.');
      // "it was 2 eggs" on 3 eggs: 2 pieces, so + and - keep working.
      final pieces = f * it.count;
      items[i] = it.count > 1 && pieces >= 1 && pieces == pieces.roundToDouble() ? it.withCount(pieces.round()) : it.scaled(f);
    }
    return MealEstimate(title: meal.title, items: items, confidence: 'high');
  }

  Future<MealEstimate> _post(Map<String, dynamic> body) async {
    if (!_useServer) throw AiNotReady();
    http.Response res;
    try {
      res = await _client
          .post(Uri.parse('$url/meal'), headers: {'content-type': 'application/json', 'x-app-key': appKey}, body: jsonEncode(body))
          .timeout(const Duration(seconds: 40));
    } catch (_) {
      throw AiOffline();
    }
    if (res.statusCode == 413) throw AiFailed('This photo is too big. Please try again.');
    if (res.statusCode != 200) throw AiDown();
    try {
      return MealEstimate.fromJson(jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>);
    } catch (_) {
      throw AiDown();
    }
  }
}
