import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:label_light/analyzer.dart';
import 'package:label_light/food_db.dart';

void main() {
  final sample = {
    'status': 1,
    'product': {
      'product_name_en': 'Gummy Worms',
      'brands': 'Test Brand, Other',
      'ingredients_text_en': 'Corn syrup, sugar, gelatin, citric acid, artificial flavor, red 40.',
      'nutriscore_grade': 'e',
      'nova_group': 4,
      'nutriments': {'energy-kcal_100g': 350, 'sugars_100g': '48', 'fat_100g': 0, 'saturated-fat_100g': 0, 'salt_100g': 0.1},
      'labels_tags': ['en:gluten-free'],
      'ingredients_analysis_tags': ['en:non-vegan', 'en:non-vegetarian'],
      'additives_tags': ['en:e330', 'en:e129'],
      'categories_tags': ['en:snacks', 'en:candies'],
    },
  };

  test('reads a product from the food database', () async {
    final db = FoodDb(client: MockClient((req) async {
      expect(req.url.host, 'world.openfoodfacts.org');
      expect(req.url.path, '/api/v2/product/012345678905.json');
      expect(req.headers['User-Agent'], startsWith('LabelLight/'));
      return http.Response(jsonEncode(sample), 200);
    }));
    final p = (await db.lookup('0123 4567 8905'))!;
    expect(p.name, 'Gummy Worms');
    expect(p.brand, 'Test Brand');
    expect(p.sugar100, 48);
    expect(p.nutriScore, 'e');
    final r = Analyzer.check(p);
    expect(r.halal, HalalVerdict.doubtful);
    expect(r.healthGrade, 'E');
    expect(r.additives, contains('E330 Citric acid'));
  });

  test('unknown barcode gives null, no internet throws', () async {
    final none = FoodDb(client: MockClient((_) async => http.Response('{"status":0}', 200)));
    expect(await none.lookup('123'), isNull);
    final off = FoodDb(client: MockClient((_) async => throw Exception('no net')));
    expect(() => off.lookup('123'), throwsA(isA<FoodDbOffline>()));
  });
}
