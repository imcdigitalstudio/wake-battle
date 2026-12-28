import 'dart:io';

import 'package:flutter/services.dart';

import 'foods.dart';

/// One thing the iPhone saw in the photo.
class Seen {
  const Seen(this.label, this.confidence);
  final String label;
  final double confidence;
}

/// Asks Apple's built-in image AI (Vision) what is in a photo.
/// Free, works with no internet, and the photo stays on the phone.
class FoodVision {
  static const _ch = MethodChannel('spoonly/vision');

  static bool get available => Platform.isIOS;

  static Future<List<Seen>> classify(Uint8List jpeg) async {
    final raw = await _ch.invokeMethod<List<dynamic>>('classify', {'image': jpeg});
    return [
      for (final r in raw ?? const [])
        if (r is Map) Seen('${r['label']}', (r['confidence'] as num?)?.toDouble() ?? 0),
    ];
  }

  /// Words Vision uses that mean "some food" but not which one.
  static const _generic = {
    'food', 'meal', 'dish', 'plate', 'dinner', 'lunch', 'breakfast', 'brunch', 'snack', 'cuisine', 'dessert', 'fruit',
    'vegetable', 'produce', 'baked goods', 'fast food', 'junk food', 'tableware', 'bowl', 'cup', 'utensil', 'fork',
    'spoon', 'knife', 'table', 'drink', 'beverage', 'ingredient', 'recipe', 'cooking', 'kitchen', 'restaurant',
  };

  /// Vision's words, and the food in our list they mean.
  static const _synonyms = {
    'hamburger': 'cheeseburger',
    'burger': 'cheeseburger',
    'cheeseburger': 'cheeseburger',
    'french fries': 'french fries',
    'fries': 'french fries',
    'chips': 'potato chips',
    'crisps': 'potato chips',
    'pizza': 'pizza cheese',
    'spaghetti': 'spaghetti bolognese',
    'pasta': 'pasta',
    'noodle': 'pad thai',
    'noodles': 'pad thai',
    'ramen': 'chicken soup',
    'soup': 'chicken soup',
    'rice': 'white rice',
    'brown rice': 'brown rice',
    'fried rice': 'fried rice',
    'risotto': 'white rice',
    'sushi': 'sushi',
    'taco': 'tacos',
    'burrito': 'burrito',
    'sandwich': 'chicken sandwich',
    'hot dog': 'cheeseburger',
    'steak': 'beef steak',
    'beef': 'beef steak',
    'meat': 'beef steak',
    'chicken': 'chicken breast',
    'poultry': 'chicken breast',
    'fried chicken': 'fried chicken',
    'salmon': 'salmon',
    'fish': 'salmon',
    'shrimp': 'shrimp',
    'seafood': 'shrimp',
    'egg': 'egg fried',
    'eggs': 'egg fried',
    'omelet': 'scrambled eggs',
    'omelette': 'scrambled eggs',
    'bread': 'toast white',
    'toast': 'toast white',
    'bagel': 'bagel',
    'croissant': 'croissant',
    'pancake': 'pancakes',
    'pancakes': 'pancakes',
    'waffle': 'pancakes',
    'cereal': 'cornflakes',
    'oatmeal': 'oatmeal',
    'porridge': 'oatmeal',
    'yogurt': 'greek yogurt whole',
    'salad': 'green salad',
    'caesar salad': 'caesar salad',
    'curry': 'butter chicken',
    'dal': 'dal',
    'lentil': 'lentils',
    'hummus': 'hummus',
    'falafel': 'falafel wrap',
    'kebab': 'shawarma',
    'shawarma': 'shawarma',
    'wrap': 'falafel wrap',
    'donut': 'donut',
    'doughnut': 'donut',
    'cookie': 'chocolate chip cookie',
    'cookies': 'chocolate chip cookie',
    'muffin': 'muffin',
    'cupcake': 'muffin',
    'cake': 'muffin',
    'ice cream': 'ice cream',
    'chocolate': 'milk chocolate',
    'popcorn': 'popcorn',
    'nut': 'almonds',
    'nuts': 'almonds',
    'almond': 'almonds',
    'peanut': 'almonds',
    'coffee': 'coffee black',
    'espresso': 'coffee black',
    'latte': 'latte',
    'cappuccino': 'latte',
    'tea': 'tea with milk',
    'juice': 'orange juice',
    'orange juice': 'orange juice',
    'smoothie': 'smoothie',
    'milk': 'milk 2',
    'soda': 'soda cola',
    'cola': 'soda cola',
    'cheese': 'cheddar cheese',
    'apple': 'apple',
    'banana': 'banana',
    'orange': 'orange',
    'citrus': 'orange',
    'strawberry': 'strawberries',
    'blueberry': 'blueberries',
    'berry': 'blueberries',
    'grape': 'grapes',
    'mango': 'mango',
    'watermelon': 'watermelon',
    'melon': 'watermelon',
    'avocado': 'avocado',
    'date': 'dates',
    'broccoli': 'broccoli',
    'carrot': 'carrots',
    'cucumber': 'cucumber',
    'tomato': 'tomato',
    'spinach': 'spinach',
    'corn': 'sweet corn',
    'potato': 'baked potato',
    'mashed potatoes': 'mashed potatoes',
    'sweet potato': 'sweet potato',
    'beans': 'black beans',
    'tofu': 'tofu',
  };

  static String _norm(String s) => s.toLowerCase().replaceAll(RegExp(r'[_\-]+'), ' ').trim();

  /// Turns what Vision saw into foods from our list, best first, no repeats.
  static List<(BaseFood, double)> foods(List<Seen> seen) {
    final out = <(BaseFood, double)>[];
    final names = <String>{};
    final sorted = [...seen]..sort((a, b) => b.confidence.compareTo(a.confidence));
    for (final s in sorted) {
      final l = _norm(s.label);
      if (_generic.contains(l)) continue;
      String? query = _synonyms[l];
      if (query == null) {
        // Try each word, longest first: "grilled_chicken" -> "chicken".
        final words = l.split(' ')..sort((a, b) => b.length.compareTo(a.length));
        for (final w in words) {
          if (_synonyms.containsKey(w)) {
            query = _synonyms[w];
            break;
          }
        }
      }
      final hits = Foods.search(query ?? l);
      if (hits.isEmpty) continue;
      final f = hits.first;
      if (names.add(f.name)) out.add((f, s.confidence));
    }
    return out;
  }
}
