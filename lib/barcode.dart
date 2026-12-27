import 'dart:convert';

import 'package:http/http.dart' as http;

import 'halal/analyzer.dart';
import 'halal/food_db.dart';
import 'models.dart';

/// A packaged food found by its barcode, with nutrition per 100 g.
class Packaged {
  Packaged({
    required this.product,
    required this.kcal100,
    required this.protein100,
    required this.carbs100,
    required this.fat100,
    required this.servingGrams,
    required this.servingText,
  });

  final Product product;
  final double kcal100, protein100, carbs100, fat100;

  /// One serving from the pack, in grams, when the pack says it.
  final double? servingGrams;
  final String servingText;

  bool get hasNutrition => kcal100 > 0 || protein100 > 0 || carbs100 > 0 || fat100 > 0;

  FoodItem item(double grams) {
    final k = grams / 100;
    final name = product.brand.isNotEmpty && !product.name.toLowerCase().contains(product.brand.toLowerCase())
        ? '${product.name} (${product.brand})'
        : product.name;
    return FoodItem(
      name: name,
      grams: grams,
      kcal: kcal100 * k,
      protein: protein100 * k,
      carbs: carbs100 * k,
      fat: fat100 * k,
      portion: servingGrams != null && (grams - servingGrams!).abs() < 0.5 ? '1 serving' : '${grams.round()} g',
    );
  }

  /// '' when the user has the halal check off, else ok / doubtful / no / mark.
  String halalCode() {
    if (product.ingredients.trim().isEmpty) return '';
    switch (Analyzer.check(product).halal) {
      case HalalVerdict.certified:
        return 'mark';
      case HalalVerdict.noneFound:
        return 'ok';
      case HalalVerdict.doubtful:
        return 'doubtful';
      case HalalVerdict.notHalal:
        return 'no';
      case HalalVerdict.unknown:
        return '';
    }
  }

  /// Reads "30 g", "1 cup (240 ml)" or "2 cookies (28g)" as grams.
  static double? parseServing(String s) {
    final m = RegExp(r'(\d+(?:[.,]\d+)?)\s*(g|gr|grams?|ml|mL)\b', caseSensitive: false).allMatches(s).toList();
    if (m.isEmpty) {
      final oz = RegExp(r'(\d+(?:[.,]\d+)?)\s*oz\b', caseSensitive: false).firstMatch(s);
      if (oz != null) return double.parse(oz[1]!.replaceAll(',', '.')) * 28.35;
      return null;
    }
    final v = double.parse(m.last[1]!.replaceAll(',', '.'));
    return v > 0 && v < 3000 ? v : null;
  }
}

class Barcodes {
  Barcodes({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  static const _fields =
      'product_name,product_name_en,brands,image_front_small_url,ingredients_text_en,ingredients_text,'
      'nutriscore_grade,nova_group,nutriments,labels_tags,ingredients_analysis_tags,additives_tags,serving_size,serving_quantity,categories_tags';

  /// Null when the product is not in the database. Throws [FoodDbOffline].
  Future<Packaged?> lookup(String barcode) async {
    final code = barcode.replaceAll(RegExp(r'[^0-9]'), '');
    if (code.isEmpty) return null;
    final uri = Uri.https('world.openfoodfacts.org', '/api/v2/product/$code.json', {'fields': _fields});
    http.Response res;
    try {
      res = await _client
          .get(uri, headers: {'User-Agent': 'Spoonly/1.0 (iPhone calorie counter)'})
          .timeout(const Duration(seconds: 12));
    } catch (_) {
      throw FoodDbOffline();
    }
    if (res.statusCode == 404) return null;
    if (res.statusCode != 200) throw FoodDbOffline();
    final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    if (j['status'] != 1 || j['product'] == null) return null;
    return fromJson(code, (j['product'] as Map).cast<String, dynamic>());
  }

  static double _n(Map<String, dynamic> n, String k) {
    final v = n[k];
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v) ?? 0;
    return 0;
  }

  static Packaged fromJson(String code, Map<String, dynamic> p) {
    final product = FoodDb.fromJson(code, p);
    final n = (p['nutriments'] as Map?)?.cast<String, dynamic>() ?? {};
    var kcal = _n(n, 'energy-kcal_100g');
    if (kcal == 0 && _n(n, 'energy_100g') > 0) kcal = _n(n, 'energy_100g') / 4.184;
    final sq = p['serving_quantity'];
    double? serving = sq is num ? sq.toDouble() : double.tryParse('${sq ?? ''}');
    if (serving == null || serving <= 0) serving = Packaged.parseServing('${p['serving_size'] ?? ''}');
    return Packaged(
      product: product,
      kcal100: kcal,
      protein100: _n(n, 'proteins_100g'),
      carbs100: _n(n, 'carbohydrates_100g'),
      fat100: _n(n, 'fat_100g'),
      servingGrams: serving,
      servingText: '${p['serving_size'] ?? ''}',
    );
  }
}
