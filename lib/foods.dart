import 'models.dart';

/// A built-in food list for quick search, so common foods work with no
/// internet and give the same numbers every time.
///
/// Values are per 100 g (per 100 ml for drinks), rounded, from typical
/// USDA FoodData Central entries. [g] is one usual portion in grams.
class BaseFood {
  const BaseFood(this.name, this.kcal, this.p, this.c, this.f, this.g, this.portion, [this.tags = const []]);
  final String name;
  final double kcal, p, c, f;
  final double g;
  final String portion;
  final List<String> tags;

  FoodItem item({double portions = 1}) {
    final grams = g * portions;
    final k = grams / 100;
    return FoodItem(
      name: name,
      grams: grams,
      kcal: kcal * k,
      protein: p * k,
      carbs: c * k,
      fat: f * k,
      portion: portions == 1 ? portion : '${_fmt(portions)} x $portion',
    );
  }

  static String _fmt(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
}

class Foods {
  static const all = <BaseFood>[
    // Breakfast
    BaseFood('Egg, boiled', 155, 12.6, 1.1, 10.6, 50, '1 large egg', ['eggs']),
    BaseFood('Egg, fried', 196, 13.6, 0.8, 14.8, 46, '1 large egg', ['eggs']),
    BaseFood('Scrambled eggs', 149, 10, 1.6, 11, 120, '2 eggs', ['eggs']),
    BaseFood('Oatmeal, cooked', 71, 2.5, 12, 1.5, 234, '1 cup'),
    BaseFood('Greek yogurt, plain nonfat', 59, 10.3, 3.6, 0.4, 170, '1 cup'),
    BaseFood('Greek yogurt, plain whole', 97, 9, 3.9, 5, 170, '1 cup'),
    BaseFood('Pancakes', 227, 6.4, 28, 9.7, 77, '2 small'),
    BaseFood('Granola', 471, 10, 64, 20, 50, '1/2 cup'),
    BaseFood('Cornflakes', 357, 7.5, 84, 0.4, 30, '1 cup'),
    BaseFood('Bagel, plain', 257, 10, 50, 1.6, 105, '1 bagel'),
    BaseFood('Croissant', 406, 8.2, 46, 21, 57, '1 croissant'),
    BaseFood('Toast, white bread', 293, 9, 54, 4, 28, '1 slice', ['bread']),
    BaseFood('Toast, whole wheat', 252, 12.5, 43, 3.5, 32, '1 slice', ['bread']),
    BaseFood('Peanut butter', 588, 25, 20, 50, 32, '2 tbsp'),
    BaseFood('Butter', 717, 0.9, 0.1, 81, 14, '1 tbsp'),
    BaseFood('Honey', 304, 0.3, 82, 0, 21, '1 tbsp'),
    BaseFood('Avocado toast', 220, 5.5, 22, 12.5, 120, '1 slice'),
    // Fruit
    BaseFood('Banana', 89, 1.1, 23, 0.3, 118, '1 medium', ['fruit']),
    BaseFood('Apple', 52, 0.3, 14, 0.2, 182, '1 medium', ['fruit']),
    BaseFood('Orange', 47, 0.9, 12, 0.1, 131, '1 medium', ['fruit']),
    BaseFood('Strawberries', 32, 0.7, 7.7, 0.3, 152, '1 cup', ['fruit']),
    BaseFood('Blueberries', 57, 0.7, 14.5, 0.3, 148, '1 cup', ['fruit']),
    BaseFood('Grapes', 69, 0.7, 18, 0.2, 151, '1 cup', ['fruit']),
    BaseFood('Mango', 60, 0.8, 15, 0.4, 165, '1 cup', ['fruit']),
    BaseFood('Watermelon', 30, 0.6, 7.6, 0.2, 152, '1 cup', ['fruit']),
    BaseFood('Avocado', 160, 2, 8.5, 14.7, 100, '1/2 avocado'),
    BaseFood('Dates', 277, 1.8, 75, 0.2, 24, '1 date', ['fruit']),
    // Meat, fish and protein
    BaseFood('Chicken breast, grilled', 165, 31, 0, 3.6, 120, '1 piece', ['chicken']),
    BaseFood('Chicken thigh, roasted', 209, 26, 0, 10.9, 100, '1 thigh', ['chicken']),
    BaseFood('Fried chicken', 260, 21, 9, 15.5, 140, '1 piece', ['chicken']),
    BaseFood('Beef steak, grilled', 271, 26, 0, 18, 170, '6 oz', ['beef']),
    BaseFood('Ground beef, cooked', 250, 26, 0, 15, 85, '3 oz', ['beef']),
    BaseFood('Salmon, baked', 206, 22, 0, 12.4, 140, '1 fillet', ['fish']),
    BaseFood('Tuna, canned in water', 116, 25.5, 0, 0.8, 85, '1 can drained'),
    BaseFood('Shrimp, cooked', 99, 24, 0.2, 0.3, 85, '3 oz', ['fish']),
    BaseFood('Lamb, roasted', 258, 25.5, 0, 16.5, 100, '1 portion'),
    BaseFood('Tofu, firm', 144, 17.3, 2.8, 8.7, 126, '1/2 cup'),
    BaseFood('Lentils, cooked', 116, 9, 20, 0.4, 198, '1 cup', ['dal']),
    BaseFood('Chickpeas, cooked', 164, 8.9, 27, 2.6, 164, '1 cup'),
    BaseFood('Black beans, cooked', 132, 8.9, 24, 0.5, 172, '1 cup', ['beans']),
    BaseFood('Protein shake', 55, 10, 3, 0.7, 330, '1 shake', ['whey']),
    BaseFood('Cottage cheese', 98, 11, 3.4, 4.3, 113, '1/2 cup'),
    BaseFood('Cheddar cheese', 403, 23, 3, 33, 28, '1 slice', ['cheese']),
    BaseFood('Mozzarella', 280, 28, 3, 17, 28, '1 oz', ['cheese']),
    // Grains and sides
    BaseFood('White rice, cooked', 130, 2.7, 28, 0.3, 158, '1 cup', ['rice']),
    BaseFood('Brown rice, cooked', 123, 2.7, 26, 1, 195, '1 cup', ['rice']),
    BaseFood('Pasta, cooked', 158, 5.8, 31, 0.9, 140, '1 cup'),
    BaseFood('Quinoa, cooked', 120, 4.4, 21, 1.9, 185, '1 cup'),
    BaseFood('French fries', 312, 3.4, 41, 15, 117, 'medium fries', ['chips']),
    BaseFood('Baked potato', 93, 2.5, 21, 0.1, 173, '1 medium'),
    BaseFood('Mashed potatoes', 113, 1.9, 16, 4.2, 210, '1 cup'),
    BaseFood('Sweet potato, baked', 90, 2, 21, 0.2, 114, '1 medium'),
    BaseFood('Tortilla, flour', 306, 8, 50, 8, 45, '1 tortilla'),
    BaseFood('Roti / chapati', 297, 9.8, 46, 7.5, 40, '1 roti', ['bread']),
    BaseFood('Naan', 291, 9, 50, 5.7, 90, '1 naan', ['bread']),
    BaseFood('Pita bread', 275, 9, 56, 1.2, 60, '1 pita', ['bread']),
    // Vegetables
    BaseFood('Broccoli, steamed', 35, 2.4, 7, 0.4, 156, '1 cup', ['veg']),
    BaseFood('Green salad, no dressing', 17, 1.2, 3.3, 0.2, 100, '1 bowl', ['veg']),
    BaseFood('Caesar salad', 190, 5, 7, 16, 200, '1 bowl'),
    BaseFood('Carrots', 41, 0.9, 10, 0.2, 61, '1 medium', ['veg']),
    BaseFood('Cucumber', 15, 0.7, 3.6, 0.1, 104, '1/2 cucumber', ['veg']),
    BaseFood('Tomato', 18, 0.9, 3.9, 0.2, 123, '1 medium', ['veg']),
    BaseFood('Spinach, cooked', 23, 3, 3.8, 0.3, 180, '1 cup', ['veg']),
    BaseFood('Corn on the cob', 96, 3.4, 21, 1.5, 103, '1 ear', ['veg']),
    BaseFood('Sweet corn', 86, 3.2, 19, 1.2, 82, '1/2 cup', ['veg']),
    BaseFood('Ranch dressing', 480, 1, 6, 50, 30, '2 tbsp'),
    BaseFood('Olive oil', 884, 0, 0, 100, 14, '1 tbsp', ['oil']),
    // Meals
    BaseFood('Cheeseburger', 263, 14, 22, 13, 200, '1 burger', ['burger']),
    BaseFood('Chicken burger', 245, 14, 24, 10, 200, '1 burger', ['burger']),
    BaseFood('Pizza, cheese', 266, 11, 33, 10, 107, '1 slice'),
    BaseFood('Pizza, pepperoni', 290, 12.5, 32, 12.5, 112, '1 slice'),
    BaseFood('Chicken burrito', 200, 10, 22, 7.5, 400, '1 burrito'),
    BaseFood('Tacos, beef', 226, 9, 20, 12.5, 100, '1 taco'),
    BaseFood('Sushi roll, california', 129, 3.3, 19, 4.3, 200, '8 pieces'),
    BaseFood('Chicken biryani', 180, 8, 24, 6, 300, '1 plate', ['rice']),
    BaseFood('Butter chicken', 150, 12, 5, 9.5, 250, '1 bowl', ['curry']),
    BaseFood('Dal, cooked', 104, 5.5, 14, 3, 200, '1 bowl', ['lentils']),
    BaseFood('Fried rice', 163, 4.5, 24, 5.5, 200, '1 cup', ['rice']),
    BaseFood('Pad thai', 177, 7, 24, 6, 300, '1 plate'),
    BaseFood('Spaghetti bolognese', 140, 7, 17, 4.5, 350, '1 plate'),
    BaseFood('Mac and cheese', 164, 6.5, 19, 6.8, 200, '1 cup'),
    BaseFood('Chicken sandwich', 240, 14, 25, 9, 200, '1 sandwich'),
    BaseFood('Falafel wrap', 220, 7, 28, 9, 250, '1 wrap'),
    BaseFood('Shawarma, chicken', 200, 13, 17, 9, 300, '1 wrap'),
    BaseFood('Hummus', 166, 7.9, 14, 9.6, 30, '2 tbsp'),
    BaseFood('Chicken soup', 36, 2.5, 4, 1.2, 245, '1 bowl', ['soup']),
    BaseFood('Poke bowl', 150, 9, 18, 4.5, 400, '1 bowl'),
    // Snacks and sweets
    BaseFood('Almonds', 579, 21, 22, 50, 28, '1 handful', ['nuts']),
    BaseFood('Cashews', 553, 18, 30, 44, 28, '1 handful', ['nuts']),
    BaseFood('Potato chips', 536, 7, 53, 34, 28, '1 small bag', ['crisps']),
    BaseFood('Popcorn, plain', 387, 13, 78, 4.5, 24, '3 cups'),
    BaseFood('Dark chocolate', 598, 7.8, 46, 43, 28, '1 oz', ['chocolate']),
    BaseFood('Milk chocolate', 535, 7.7, 59, 30, 43, '1 bar', ['chocolate']),
    BaseFood('Chocolate chip cookie', 488, 5, 64, 24, 30, '2 cookies'),
    BaseFood('Donut, glazed', 421, 4.6, 51, 22, 64, '1 donut'),
    BaseFood('Ice cream, vanilla', 207, 3.5, 24, 11, 66, '1/2 cup'),
    BaseFood('Protein bar', 360, 33, 37, 11, 60, '1 bar'),
    BaseFood('Muffin, blueberry', 377, 4.4, 54, 16, 113, '1 muffin'),
    // Drinks
    BaseFood('Milk, whole', 61, 3.2, 4.8, 3.3, 244, '1 cup', ['drink']),
    BaseFood('Milk, 2%', 50, 3.3, 4.8, 2, 244, '1 cup', ['drink']),
    BaseFood('Coffee, black', 1, 0.1, 0, 0, 240, '1 cup', ['drink']),
    BaseFood('Latte', 54, 3.4, 5.3, 2, 360, '12 oz', ['drink', 'coffee']),
    BaseFood('Orange juice', 45, 0.7, 10.4, 0.2, 248, '1 cup', ['drink']),
    BaseFood('Soda, cola', 42, 0, 10.6, 0, 355, '1 can', ['drink', 'coke']),
    BaseFood('Smoothie, fruit', 60, 1, 14, 0.3, 350, '12 oz', ['drink']),
    BaseFood('Tea with milk and sugar', 37, 1, 6.5, 1, 240, '1 cup', ['drink', 'chai']),
    BaseFood('Mushrooms, cooked', 28, 2.2, 5.3, 0.5, 100, '1 cup', ['veg']),
    BaseFood('Onion', 40, 1.1, 9.3, 0.1, 110, '1 medium', ['veg']),
    BaseFood('Bell pepper', 31, 1, 6, 0.3, 120, '1 medium', ['veg']),
    BaseFood('Lettuce', 15, 1.4, 2.9, 0.2, 50, '1 cup', ['veg']),
    BaseFood('Cauliflower, cooked', 23, 1.8, 4.1, 0.5, 125, '1 cup', ['veg']),
    BaseFood('Eggplant, cooked', 35, 0.8, 8.7, 0.2, 100, '1 cup', ['veg']),
    BaseFood('Zucchini, cooked', 17, 1.2, 3.1, 0.3, 180, '1 cup', ['veg']),
    BaseFood('Asparagus, cooked', 22, 2.4, 4.1, 0.2, 90, '6 spears', ['veg']),
    BaseFood('Cabbage, raw', 25, 1.3, 5.8, 0.1, 90, '1 cup', ['veg']),
    BaseFood('Green beans, cooked', 35, 1.9, 7.9, 0.3, 125, '1 cup', ['veg']),
    BaseFood('Green peas, cooked', 84, 5.4, 15.6, 0.2, 80, '1/2 cup', ['veg']),
    BaseFood('Mixed vegetables, cooked', 60, 2.9, 12, 0.2, 180, '1 cup', ['veg']),
    BaseFood('Olives', 115, 0.8, 6, 11, 30, '8 olives', ['veg']),
    BaseFood('Pear', 57, 0.4, 15, 0.1, 180, '1 medium'),
    BaseFood('Peach', 39, 0.9, 10, 0.3, 150, '1 medium'),
    BaseFood('Pineapple', 50, 0.5, 13, 0.1, 165, '1 cup'),
    BaseFood('Cherries', 63, 1.1, 16, 0.2, 140, '1 cup'),
    BaseFood('Kiwi', 61, 1.1, 15, 0.5, 75, '1 kiwi'),
    BaseFood('Lemon', 29, 1.1, 9.3, 0.3, 60, '1 lemon'),
    BaseFood('Raspberries', 52, 1.2, 12, 0.7, 125, '1 cup'),
    BaseFood('Pomegranate', 83, 1.7, 19, 1.2, 90, '1/2 cup seeds'),
    BaseFood('Papaya', 43, 0.5, 11, 0.3, 145, '1 cup'),
    BaseFood('Plum', 46, 0.7, 11, 0.3, 66, '1 plum'),
    BaseFood('Coconut, fresh', 354, 3.3, 15, 33, 45, '1 piece'),
    BaseFood('Fruit salad', 50, 0.6, 13, 0.2, 200, '1 bowl'),
    BaseFood('Lasagna', 135, 8, 12, 6, 250, '1 piece'),
    BaseFood('Dumplings', 210, 9, 25, 8, 150, '6 pieces'),
    BaseFood('Meatballs', 200, 14, 7, 13, 120, '4 meatballs'),
    BaseFood('Nachos with cheese', 306, 8, 32, 17, 150, '1 plate'),
    BaseFood('Kebab, beef', 215, 18, 4, 14, 150, '2 skewers'),
    BaseFood('Fajitas, chicken', 150, 12, 13, 5.5, 250, '2 fajitas'),
    BaseFood('Sausage', 300, 12, 2, 27, 75, '2 links'),
    BaseFood('Guacamole', 157, 2, 8.5, 14, 60, '1/4 cup'),
    BaseFood('Crab, cooked', 97, 19, 0, 1.5, 120, '1 cup'),
    BaseFood('Lobster, cooked', 89, 19, 0, 0.9, 145, '1 lobster tail'),
    BaseFood('Quiche', 260, 9, 16, 18, 150, '1 slice'),
    BaseFood('Waffles', 291, 7.9, 33, 14, 75, '1 waffle'),
    BaseFood('Apple pie', 237, 1.9, 34, 11, 125, '1 slice'),
    BaseFood('Cheesecake', 321, 5.5, 26, 22, 125, '1 slice'),
    BaseFood('Brownie', 466, 6, 50, 29, 60, '1 brownie'),
    BaseFood('Cake, chocolate', 371, 5, 54, 16, 95, '1 slice'),
    BaseFood('Cupcake', 360, 4, 55, 15, 70, '1 cupcake'),
    BaseFood('Macarons', 400, 7, 60, 15, 40, '3 macarons'),
    BaseFood('Pretzel', 380, 10, 80, 3, 60, '1 large'),
    BaseFood('Biscuits', 480, 6, 66, 21, 30, '3 biscuits'),
    BaseFood('Candy', 390, 0, 97, 0.2, 40, '1 handful'),
    BaseFood('Milkshake, vanilla', 112, 3.9, 18, 3, 350, '1 glass', ['drink']),
    BaseFood('Jam', 278, 0.4, 69, 0.1, 20, '1 tbsp'),
    BaseFood('Chicken curry', 150, 13, 5, 9, 250, '1 bowl'),
    BaseFood('Tandoori chicken', 165, 25, 3, 6, 200, '2 pieces'),
    BaseFood('Paneer curry', 230, 10, 8, 18, 200, '1 bowl'),
    BaseFood('Chole (chickpea curry)', 150, 6, 18, 6, 200, '1 bowl'),
    BaseFood('Rajma (kidney bean curry)', 130, 6, 17, 4, 200, '1 bowl'),
    BaseFood('Paratha', 320, 6.5, 40, 15, 80, '1 paratha'),
    BaseFood('Puri / bhatura', 360, 6, 45, 17, 60, '2 pieces'),
    BaseFood('Dosa, plain', 168, 3.9, 29, 3.7, 120, '1 dosa'),
    BaseFood('Idli', 130, 4, 27, 0.4, 120, '3 idli'),
    BaseFood('Samosa', 262, 4.5, 30, 14, 100, '1 samosa'),
    BaseFood('Vada', 290, 9, 30, 15, 100, '2 vada'),
    BaseFood('Pav bhaji', 180, 4.5, 25, 7, 300, '1 plate'),
    BaseFood('Poha', 130, 2.5, 23, 3.5, 200, '1 plate'),
    BaseFood('Upma', 140, 3.5, 20, 5, 200, '1 bowl'),
    BaseFood('Khichdi', 120, 4.5, 20, 2.5, 250, '1 bowl'),
    BaseFood('Gulab jamun', 380, 5, 50, 18, 60, '2 pieces'),
    BaseFood('Chicken nuggets', 296, 15, 16, 19, 100, '6 nuggets'),
    BaseFood('Chicken noodles', 140, 8, 18, 4, 300, '1 plate'),
    BaseFood('Noodle soup', 60, 4, 7, 1.5, 400, '1 bowl'),
    BaseFood('Greek salad', 110, 3, 5, 9, 200, '1 bowl'),
    BaseFood('Potato salad', 143, 2.7, 11, 10, 150, '1 cup'),
    BaseFood('French toast', 229, 7.7, 25, 11, 130, '2 slices'),
    BaseFood('Steak sandwich', 230, 14, 22, 9, 250, '1 sandwich'),
    BaseFood('Veggie burger', 220, 9, 28, 8, 180, '1 burger'),
    BaseFood('Frozen yogurt', 159, 4, 24, 5.6, 150, '1 cup'),
    BaseFood('Rice pudding', 130, 3.6, 22, 3, 150, '1 cup'),
    BaseFood('Water', 0, 0, 0, 0, 250, '1 glass', ['drink']),
  ];

  /// Simple search: every word must match the name or a tag.
  /// Whole words count most, so "fries" finds French fries, not fried chicken.
  static List<BaseFood> search(String q) {
    final words = q.toLowerCase().split(RegExp(r'[^a-z0-9]+')).where((w) => w.length > 1).toList();
    if (words.isEmpty) return const [];
    final scored = <(BaseFood, int)>[];
    for (final f in all) {
      final hay = '${f.name} ${f.tags.join(' ')}'.toLowerCase();
      final hayWords = hay.split(RegExp(r'[^a-z0-9]+')).toSet();
      final short = f.name.toLowerCase().split(',').first.trim();
      var score = 0;
      var ok = true;
      for (final w in words) {
        final stem = w.endsWith('s') && w.length > 3 ? w.substring(0, w.length - 1) : w;
        if (hayWords.contains(w) || hayWords.contains(stem) || hayWords.contains('${stem}s') || hayWords.contains('${stem}es')) {
          score += 5;
        } else if (hay.contains(w) || hay.contains(stem)) {
          score += 1;
        } else {
          ok = false;
          break;
        }
        if (short.startsWith(stem)) score += 2;
      }
      if (!ok) continue;
      final qn = words.join(' ');
      if (short == qn || short == '${qn}s' || '${short}s' == qn) score += 10;
      // Shorter names are the plainer match: "Avocado" before "Avocado toast".
      score = score * 100 - short.length;
      scored.add((f, score));
    }
    scored.sort((a, b) => b.$2.compareTo(a.$2));
    return scored.map((e) => e.$1).toList();
  }
}
