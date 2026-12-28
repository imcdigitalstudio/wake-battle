import 'dart:io';

import 'package:flutter/services.dart';

import 'dish_map.dart';
import 'foods.dart';

/// One thing the iPhone saw in the photo.
class Seen {
  const Seen(this.label, this.confidence, {this.dish = false});
  final String label;
  final double confidence;

  /// True when it came from the food photo model, which knows dishes.
  final bool dish;
}

/// Asks Apple's built-in image AI (Vision) what is in a photo.
/// Free, works with no internet, and the photo stays on the phone.
class FoodVision {
  static const _ch = MethodChannel('spoonly/vision');

  static bool get available => debugClassify != null || Platform.isIOS;

  /// Tests only: a stand-in for the iPhone's own photo AI.
  static Future<List<Seen>> Function(Uint8List jpeg)? debugClassify;

  static Future<List<Seen>> classify(Uint8List jpeg) async {
    if (debugClassify != null) return debugClassify!(jpeg);
    final raw = await _ch.invokeMethod<List<dynamic>>('classify', {'image': jpeg});
    return [
      for (final r in raw ?? const [])
        if (r is Map) Seen('${r['label']}', (r['confidence'] as num?)?.toDouble() ?? 0, dish: r['kind'] == 'dish'),
    ];
  }

  /// Words Vision uses that mean "some food" but not which one.
  static const _generic = {
    'food', 'meal', 'dish', 'plate', 'dinner', 'lunch', 'breakfast', 'brunch', 'snack', 'cuisine', 'dessert', 'fruit',
    'vegetable', 'produce', 'baked goods', 'fast food', 'junk food', 'tableware', 'sweet', 'confectionery', 'condiment',
    'sauce', 'liquid', 'container', 'jar', 'bottle', 'glass', 'wood', 'textile', 'structure', 'people', 'adult', 'hand', 'bowl', 'cup', 'utensil', 'fork',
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
    'hot dog': 'sausage',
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
    'waffle': 'waffles',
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
    'kebab': 'kebab',
    'shawarma': 'shawarma',
    'wrap': 'falafel wrap',
    'donut': 'donut',
    'doughnut': 'donut',
    'cookie': 'chocolate chip cookie',
    'cookies': 'chocolate chip cookie',
    'muffin': 'muffin',
    'cupcake': 'cupcake',
    'cake': 'cake chocolate',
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
    'chicken curry': 'chicken curry',
    'red curry': 'chicken curry',
    'green curry': 'chicken curry',
    'mutton curry': 'chicken curry',
    'japanese curry': 'chicken curry',
    'chicken karahi': 'chicken curry',
    'butter chicken': 'butter chicken',
    'tandoori chicken': 'tandoori chicken',
    'tandoori': 'tandoori chicken',
    'tikka': 'tandoori chicken',
    'paneer': 'paneer curry',
    'chole': 'chole',
    'chole bhature': 'chole',
    'chana': 'chole',
    'rajma': 'rajma',
    'paratha': 'paratha',
    'roti': 'roti',
    'chapati': 'roti',
    'phulka': 'roti',
    'bhatura': 'puri',
    'bhature': 'puri',
    'puri': 'puri',
    'dosa': 'dosa',
    'idli': 'idli',
    'samosa': 'samosa',
    'vada': 'vada',
    'pav bhaji': 'pav bhaji',
    'poha': 'poha',
    'upma': 'upma',
    'khichdi': 'khichdi',
    'dal makhani': 'dal',
    'dal bhat': 'dal',
    'gulab jamun': 'gulab jamun',
    'nugget': 'chicken nuggets',
    'nuggets': 'chicken nuggets',
    'chicken fingers': 'chicken nuggets',
    'chicken nugget': 'chicken nuggets',
    'noodle soup': 'noodle soup',
    'greek salad': 'greek salad',
    'potato salad': 'potato salad',
    'french toast': 'french toast',
    'steak sandwich': 'steak sandwich',
    'cheesesteak': 'steak sandwich',
    'veggie burger': 'veggie burger',
    'frozen yogurt': 'frozen yogurt',
    'rice pudding': 'rice pudding',
    'white rice': 'white rice',
    'jollof rice': 'fried rice',
    'coconut rice': 'white rice',
    'chicken rice': 'chicken biryani',
    'hainanese chicken rice': 'chicken biryani',
    'chicken sandwich': 'chicken sandwich',
    'cheese fries': 'french fries',
    'home fries': 'french fries',
    'pound cake': 'cake chocolate',
    'eggs benedict': 'egg boiled',
    'deviled egg': 'egg boiled',
    'berries': 'blueberries',
    'raspberry': 'raspberries',
    'blackberry': 'blueberries',
    'cranberry': 'blueberries',
    'cherry': 'cherries',
    'pear': 'pear',
    'peach': 'peach',
    'apricot': 'peach',
    'pineapple': 'pineapple',
    'kiwi': 'kiwi',
    'lemon': 'lemon',
    'lime': 'lemon',
    'citrus fruit': 'orange',
    'grapefruit': 'orange',
    'pomegranate': 'pomegranate',
    'papaya': 'papaya',
    'plum': 'plum',
    'coconut': 'coconut',
    'fig': 'dates',
    'cantaloupe': 'watermelon',
    'mushroom': 'mushrooms',
    'onion': 'onion',
    'garlic': 'onion',
    'pepper veggie': 'bell pepper',
    'bell pepper': 'bell pepper',
    'chili pepper': 'bell pepper',
    'lettuce': 'lettuce',
    'leafy green': 'green salad',
    'cauliflower': 'cauliflower',
    'eggplant': 'eggplant',
    'zucchini': 'zucchini',
    'squash': 'zucchini',
    'pumpkin': 'sweet potato',
    'asparagus': 'asparagus',
    'cabbage': 'cabbage',
    'celery': 'cucumber',
    'radish': 'cucumber',
    'artichoke': 'mixed vegetables',
    'green bean': 'green beans',
    'bean': 'black beans',
    'pea': 'green peas',
    'peas': 'green peas',
    'olive': 'olives',
    'lasagna': 'lasagna',
    'dumpling': 'dumplings',
    'dim sum': 'dumplings',
    'meatball': 'meatballs',
    'nachos': 'nachos',
    'fajita': 'fajitas',
    'barbecue': 'kebab',
    'sausage': 'sausage',
    'guacamole': 'guacamole',
    'crab': 'crab',
    'lobster': 'lobster',
    'oyster': 'shrimp',
    'mussel': 'shrimp',
    'quiche': 'quiche',
    'pie': 'apple pie',
    'cheesecake': 'cheesecake',
    'brownie': 'brownie',
    'macaron': 'macarons',
    'pretzel': 'pretzel',
    'biscuit': 'biscuits',
    'candy': 'candy',
    'milkshake': 'milkshake',
    'jam': 'jam',
    'honey': 'honey',
    'butter': 'butter',
    'casserole': 'mac and cheese',
    'fried egg': 'egg fried',
    'boiled egg': 'egg boiled',
    'flatbread': 'naan',
    'naan': 'naan',
    'tortilla': 'tortilla',
    'quinoa': 'quinoa',
    'chickpea': 'chickpeas',
    'granola': 'granola',
    'peanut butter': 'peanut butter',
    'poke': 'poke bowl',
    'biryani': 'chicken biryani',
    'pad thai': 'pad thai',
    'mac and cheese': 'mac and cheese',
    'lamb': 'lamb',
    'tuna': 'tuna',
    'turkey': 'chicken breast',
    'water': 'water',
  };

  /// Broad words, used only when nothing more exact was seen.
  static const _broad = {
    'fruit': 'fruit salad',
    'vegetable': 'mixed vegetables',
    'produce': 'mixed vegetables',
    'dessert': 'cake chocolate',
    'baked goods': 'muffin',
    'sweet': 'cake chocolate',
    'confectionery': 'candy',
    'fast food': 'cheeseburger',
    'junk food': 'cheeseburger',
    'breakfast': 'scrambled eggs',
    'drink': 'water',
    'beverage': 'water',
  };

  static String _norm(String s) => s.toLowerCase().replaceAll(RegExp(r"[_\-,.()'’]+"), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();

  /// Turns what Vision saw into foods from our list, best first, no repeats.
  /// Only words we know count, so things like "wood" or "textile" never
  /// turn into a random food.
  static List<(BaseFood, double)> foods(List<Seen> seen) {
    final out = <(BaseFood, double)>[];
    final names = <String>{};
    // Dishes from the food model come first: it was made for meals.
    double rank(Seen s) => s.dish ? 1 + s.confidence : s.confidence;
    final sorted = [...seen]..sort((a, b) => rank(b).compareTo(rank(a)));
    bool add(String query, double conf) {
      final hits = Foods.search(query);
      if (hits.isEmpty) return false;
      final f = hits.first;
      if (names.add(f.name)) out.add((f, conf));
      return true;
    }

    for (final s in sorted) {
      final l = _norm(s.label);
      if (_generic.contains(l)) continue;
      String? query = _synonyms[l];
      if (query == null) {
        // Try each word. Dish names end with the dish ("Chicago-style pizza",
        // "Chicken curry"), so try the last word first; for Vision's words,
        // the longest first ("grilled_chicken" -> "chicken").
        final words = l.split(' ');
        if (s.dish) {
          final pairs = [for (var i = 0; i + 1 < words.length; i++) '${words[i]} ${words[i + 1]}'];
          for (final p in pairs.reversed) {
            if (_synonyms.containsKey(p)) {
              query = _synonyms[p];
              break;
            }
          }
          words.setAll(0, words.reversed.toList());
        } else {
          words.sort((a, b) => b.length.compareTo(a.length));
        }
        for (final w in words) {
          if (query != null) break;
          if (_synonyms.containsKey(w)) {
            query = _synonyms[w];
            break;
          }
        }
      }
      if (query == null && l.length >= 4) {
        // A food in our list whose name has this exact word.
        final hits = Foods.search(l);
        if (hits.isNotEmpty && RegExp('\\b${RegExp.escape(l)}\\b').hasMatch(hits.first.name.toLowerCase())) {
          query = l;
        }
      }
      if (query != null && add(query, rank(s))) continue;
      // Not in our list: every dish the food model knows still gets a
      // typical value for its kind (soup, curry, cake...). A dish we only
      // know as "a dish" needs a surer guess before it is shown.
      if (s.dish) {
        final f = dishFood(s.label);
        if (f != null && (dishKindOf[s.label] != 'mixed_dish' || s.confidence >= 0.3) && names.add(f.name)) {
          out.add((f, rank(s)));
        }
      }
    }
    if (out.isEmpty) {
      for (final s in sorted) {
        final q = _broad[_norm(s.label)];
        if (q != null) {
          add(q, rank(s));
          break;
        }
      }
    }
    return out;
  }

  /// A food for a dish name from the food photo model, with the typical
  /// numbers of its kind. Null for names we can't show (codes like /g/12ab).
  static BaseFood? dishFood(String label) {
    if (label.startsWith('/')) return null;
    final k = dishKinds[dishKindOf[label] ?? 'mixed_dish']!;
    return BaseFood(label, k.kcal, k.p, k.c, k.f, k.g, k.portion);
  }

  /// True when Vision thinks the photo shows food at all.
  static bool looksLikeFood(List<Seen> seen) =>
      seen.any((s) => _generic.contains(_norm(s.label)) && s.confidence >= 0.2 && !_nonFood.contains(_norm(s.label)));

  static const _nonFood = {'tableware', 'utensil', 'fork', 'spoon', 'knife', 'table', 'kitchen', 'restaurant', 'container',
    'jar', 'bottle', 'glass', 'wood', 'textile', 'structure', 'people', 'adult', 'hand', 'liquid', 'cup', 'bowl', 'plate'};
}
