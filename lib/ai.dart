import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'demo.dart';
import 'models.dart';

/// What the AI says about a photo or a description.
class MealEstimate {
  MealEstimate({required this.title, required this.items, this.confidence = 'medium', this.note = '', this.isFood = true});
  final String title;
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

/// Talks to the small Spoonly server, which asks the AI model.
/// The server holds the AI key, so the key is never inside the app.
///
/// Build with: --dart-define=AI_URL=https://your-site/api --dart-define=APP_KEY=...
class MealAi {
  MealAi({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  static const url = String.fromEnvironment('AI_URL');
  static const appKey = String.fromEnvironment('APP_KEY');
  static const demo = bool.fromEnvironment('DEMO');

  bool get ready => demo || url.isNotEmpty;

  Future<MealEstimate> photo(Uint8List jpeg, {String hint = ''}) async {
    if (demo) return Demo.photoEstimate(hint);
    return _post({'image': base64Encode(jpeg), 'mime': 'image/jpeg', if (hint.isNotEmpty) 'hint': hint});
  }

  Future<MealEstimate> describe(String text) async {
    if (demo) return Demo.textEstimate(text);
    return _post({'text': text});
  }

  /// Asks again with the user's correction, e.g. "it was 2 eggs, not 3".
  Future<MealEstimate> fix(Meal meal, String correction) async {
    if (demo) return Demo.fixEstimate(meal, correction);
    return _post({
      'fix': correction,
      'previous': {'title': meal.title, 'items': meal.items.map((i) => {'name': i.name, 'grams': i.grams, 'portion': i.portion}).toList()},
    });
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
