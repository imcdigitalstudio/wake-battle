import 'dart:convert';

import 'package:http/http.dart' as http;

import 'analyzer.dart';

/// Looks up a barcode in Open Food Facts, the free, open food database.
/// Data is under the Open Database License; the app says where it came from.
class FoodDb {
  FoodDb({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  static const _fields =
      'product_name,product_name_en,brands,image_front_small_url,image_front_url,ingredients_text_en,ingredients_text,'
      'nutriscore_grade,nova_group,nutriments,labels_tags,ingredients_analysis_tags,additives_tags,serving_size,categories_tags';

  /// Returns null when the product is not in the database.
  /// Throws [FoodDbOffline] when there is no internet.
  Future<Product?> lookup(String barcode) async {
    final code = barcode.replaceAll(RegExp(r'[^0-9]'), '');
    if (code.isEmpty) return null;
    final uri = Uri.https('world.openfoodfacts.org', '/api/v2/product/$code.json', {'fields': _fields});
    http.Response res;
    try {
      res = await _client
          .get(uri, headers: {'User-Agent': 'LabelLight/1.0 (iPhone food label scanner)'})
          .timeout(const Duration(seconds: 12));
    } catch (_) {
      throw FoodDbOffline();
    }
    if (res.statusCode == 404) return null;
    if (res.statusCode != 200) throw FoodDbOffline();
    final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    if (j['status'] != 1 || j['product'] == null) return null;
    return fromJson(code, j['product'] as Map<String, dynamic>);
  }

  static double? _num(Map<String, dynamic> n, String k) {
    final v = n[k];
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }

  static List<String> _list(Object? v) => v is List ? v.map((e) => '$e').toList() : const [];

  static Product fromJson(String code, Map<String, dynamic> p) {
    final n = (p['nutriments'] as Map?)?.cast<String, dynamic>() ?? {};
    final name = '${p['product_name_en'] ?? ''}'.trim().isNotEmpty
        ? '${p['product_name_en']}'.trim()
        : '${p['product_name'] ?? ''}'.trim();
    final ingr = '${p['ingredients_text_en'] ?? ''}'.trim().isNotEmpty
        ? '${p['ingredients_text_en']}'
        : '${p['ingredients_text'] ?? ''}';
    final cats = _list(p['categories_tags']);
    final brand = '${p['brands'] ?? ''}'.split(',').first.trim();
    return Product(
      name: name.isEmpty ? 'Product $code' : name,
      brand: brand,
      barcode: code,
      imageUrl: '${p['image_front_small_url'] ?? p['image_front_url'] ?? ''}',
      ingredients: ingr,
      nutriScore: '${p['nutriscore_grade'] ?? ''}',
      nova: p['nova_group'] is num ? (p['nova_group'] as num).toInt() : int.tryParse('${p['nova_group']}') ?? 0,
      kcal100: _num(n, 'energy-kcal_100g'),
      sugar100: _num(n, 'sugars_100g'),
      fat100: _num(n, 'fat_100g'),
      satFat100: _num(n, 'saturated-fat_100g'),
      salt100: _num(n, 'salt_100g'),
      servingSize: '${p['serving_size'] ?? ''}',
      labels: _list(p['labels_tags']),
      analysisTags: _list(p['ingredients_analysis_tags']),
      additiveTags: _list(p['additives_tags']),
      isDrink: cats.contains('en:beverages') || cats.contains('en:drinks'),
      source: 'barcode',
    );
  }
}

class FoodDbOffline implements Exception {}
