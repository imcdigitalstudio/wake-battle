import 'models.dart';

/// A simple healthy recipe, with nutrition for one serving.
/// Numbers are estimates from the ingredients, rounded.
class Recipe {
  const Recipe({
    required this.id,
    required this.name,
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.minutes,
    required this.serves,
    required this.tags,
    required this.ingredients,
    required this.steps,
    this.free = false,
  });

  final String id;
  final String name;
  final int kcal, protein, carbs, fat;
  final int minutes;
  final int serves;
  final List<String> tags;
  final List<String> ingredients;
  final List<String> steps;

  /// Free users can open these. The rest need Pro.
  final bool free;

  /// Photo in assets/recipes/ named after the id, when there is one.
  String get photo => 'assets/recipes/$id.jpg';

  FoodItem item() => FoodItem(
    name: name,
    grams: 0,
    kcal: kcal.toDouble(),
    protein: protein.toDouble(),
    carbs: carbs.toDouble(),
    fat: fat.toDouble(),
    portion: '1 serving',
  );
}

class Recipes {
  static const tags = ['All', 'High protein', 'Under 400', 'Breakfast', 'Lunch', 'Dinner', 'Snack', 'Vegetarian'];

  static const all = <Recipe>[
    Recipe(
      id: 'yogurt_bowl',
      name: 'Greek yogurt berry bowl',
      kcal: 320, protein: 24, carbs: 42, fat: 6, minutes: 5, serves: 1, free: true,
      tags: ['Breakfast', 'Snack', 'Under 400', 'Vegetarian', 'High protein'],
      ingredients: ['1 cup plain nonfat Greek yogurt', '1/2 cup blueberries', '1/2 cup sliced strawberries', '2 tbsp granola', '1 tsp honey'],
      steps: ['Spoon the yogurt into a bowl.', 'Top with the berries and granola.', 'Drizzle with honey and eat right away.'],
    ),
    Recipe(
      id: 'egg_scramble',
      name: 'Egg and veggie scramble with toast',
      kcal: 390, protein: 26, carbs: 28, fat: 19, minutes: 10, serves: 1, free: true,
      tags: ['Breakfast', 'Under 400', 'Vegetarian', 'High protein'],
      ingredients: ['3 eggs', '1/2 cup spinach', '1/4 cup chopped tomato', '1/4 cup chopped bell pepper', '1 tsp olive oil', '1 slice whole wheat toast', 'Salt and pepper'],
      steps: ['Heat the oil in a pan on medium heat.', 'Cook the pepper and tomato for 2 minutes, then add the spinach.', 'Beat the eggs with salt and pepper, pour in and stir gently until just set.', 'Serve with the toast.'],
    ),
    Recipe(
      id: 'protein_oats',
      name: 'Overnight protein oats',
      kcal: 410, protein: 28, carbs: 52, fat: 10, minutes: 5, serves: 1, free: true,
      tags: ['Breakfast', 'High protein', 'Vegetarian'],
      ingredients: ['1/2 cup rolled oats', '1/2 cup milk', '1/2 cup plain Greek yogurt', '1 scoop vanilla protein powder (about 1/2 serving)', '1/2 banana, sliced', '1 tsp chia seeds', 'Pinch of cinnamon'],
      steps: ['Mix the oats, milk, yogurt, protein powder, chia and cinnamon in a jar.', 'Close the jar and keep it in the fridge overnight.', 'In the morning, top with the banana.'],
    ),
    Recipe(
      id: 'shawarma_bowl',
      name: 'Chicken shawarma bowl',
      kcal: 520, protein: 45, carbs: 48, fat: 16, minutes: 25, serves: 2,
      tags: ['Lunch', 'Dinner', 'High protein'],
      ingredients: ['12 oz chicken breast, sliced', '1 tsp each cumin, paprika and garlic powder', '1/2 tsp turmeric', '2 tsp olive oil', '1 1/2 cups cooked rice', '1 cucumber, chopped', '1 tomato, chopped', '1/2 cup plain yogurt with lemon and garlic', 'Fresh parsley'],
      steps: ['Mix the chicken with the spices, half the oil and a pinch of salt.', 'Cook in a hot pan with the rest of the oil for 6 to 8 minutes, until cooked through.', 'Fill two bowls with rice, cucumber and tomato.', 'Add the chicken, a spoon of the yogurt sauce and parsley.'],
    ),
    Recipe(
      id: 'salmon_rice',
      name: 'Lemon garlic salmon with rice',
      kcal: 550, protein: 38, carbs: 50, fat: 22, minutes: 25, serves: 2,
      tags: ['Dinner', 'High protein'],
      ingredients: ['2 salmon fillets (5 oz each)', '2 cloves garlic, chopped', '1 lemon', '1 tsp olive oil', '1 1/2 cups cooked rice', '2 cups broccoli', 'Salt and pepper'],
      steps: ['Heat the oven to 400°F (200°C).', 'Put the salmon on a tray, top with garlic, oil, salt, pepper and lemon slices.', 'Bake for 12 to 15 minutes. Steam the broccoli while it bakes.', 'Serve with the rice and a squeeze of lemon.'],
    ),
    Recipe(
      id: 'chicken_broccoli',
      name: 'Chicken and broccoli stir-fry',
      kcal: 410, protein: 41, carbs: 42, fat: 9, minutes: 20, serves: 2,
      tags: ['Dinner', 'High protein'],
      ingredients: ['10 oz chicken breast, thinly sliced', '3 cups broccoli florets', '1 red bell pepper, sliced', '2 tbsp low-sodium soy sauce', '1 tbsp honey', '1 tsp cornstarch', '2 cloves garlic', '1 tsp ginger', '2 tsp oil', '1 cup cooked rice'],
      steps: ['Mix the soy sauce, honey, cornstarch and 3 tbsp water.', 'Cook the chicken in a hot pan with half the oil for 5 minutes, until no longer pink, then take it out.', 'Cook the broccoli, pepper, garlic and ginger in the rest of the oil for 4 minutes.', 'Add the chicken and sauce, stir until glossy, and serve with the rice.'],
    ),
    Recipe(
      id: 'chickpea_curry',
      name: 'Chickpea and spinach curry',
      kcal: 430, protein: 18, carbs: 58, fat: 13, minutes: 30, serves: 3,
      tags: ['Dinner', 'Vegetarian'],
      ingredients: ['1 can chickpeas, drained', '1 onion, chopped', '2 cloves garlic', '1 tsp ginger', '2 tsp curry powder', '1 can chopped tomatoes', '1/2 cup light coconut milk', '3 cups spinach', '1 tbsp oil', '1 1/2 cups cooked rice'],
      steps: ['Cook the onion in the oil until soft, then add garlic, ginger and curry powder.', 'Add the tomatoes and chickpeas and simmer for 15 minutes.', 'Stir in the coconut milk and spinach until the spinach wilts.', 'Serve with the rice.'],
    ),
    Recipe(
      id: 'tikka_skewers',
      name: 'Chicken tikka skewers',
      kcal: 350, protein: 42, carbs: 10, fat: 15, minutes: 30, serves: 2,
      tags: ['Dinner', 'Lunch', 'High protein', 'Under 400'],
      ingredients: ['12 oz chicken breast, in cubes', '1/2 cup plain yogurt', '2 tsp tikka or garam masala spice', '1 tsp chili powder', '1 lemon', '1 tbsp oil', '1 red onion and 1 pepper, in pieces'],
      steps: ['Mix the yogurt, spices, lemon juice and a pinch of salt. Coat the chicken.', 'Leave for 15 minutes or more.', 'Thread the chicken, onion and pepper onto skewers.', 'Grill or cook in a hot pan for 10 to 12 minutes, turning.'],
    ),
    Recipe(
      id: 'tuna_salad',
      name: 'Tuna avocado salad',
      kcal: 380, protein: 32, carbs: 12, fat: 23, minutes: 10, serves: 1,
      tags: ['Lunch', 'High protein', 'Under 400'],
      ingredients: ['1 can tuna in water, drained', '1/2 avocado', '1 cup mixed greens', '1/2 cup cherry tomatoes', '1/4 cucumber', '1 tsp olive oil', 'Lemon juice, salt and pepper'],
      steps: ['Mash half the avocado with lemon, salt and pepper.', 'Mix it with the tuna.', 'Serve on the greens with tomatoes, cucumber and the oil.'],
    ),
    Recipe(
      id: 'burrito_bowl',
      name: 'Chicken burrito bowl',
      kcal: 530, protein: 42, carbs: 58, fat: 14, minutes: 25, serves: 2,
      tags: ['Lunch', 'Dinner', 'High protein'],
      ingredients: ['10 oz chicken breast', '1 tsp each cumin and chili powder', '1 cup cooked rice', '1 cup black beans', '1/2 cup corn', '1/2 cup salsa', '1/4 avocado', 'Lime and cilantro'],
      steps: ['Season the chicken with the spices and salt, then cook for 6 to 8 minutes a side.', 'Slice the chicken.', 'Fill two bowls with rice, beans, corn and salsa.', 'Top with the chicken, avocado, lime and cilantro.'],
    ),
    Recipe(
      id: 'lentil_soup',
      name: 'Red lentil soup',
      kcal: 320, protein: 18, carbs: 48, fat: 6, minutes: 35, serves: 4,
      tags: ['Lunch', 'Dinner', 'Under 400', 'Vegetarian'],
      ingredients: ['1 1/2 cups red lentils', '1 onion', '2 carrots', '2 cloves garlic', '1 tsp cumin', '1 tbsp olive oil', '6 cups vegetable stock', '1 lemon'],
      steps: ['Cook the chopped onion and carrots in the oil for 5 minutes.', 'Add garlic, cumin, lentils and stock.', 'Simmer for 20 minutes until soft, then blend if you like.', 'Finish with lemon juice and salt.'],
    ),
    Recipe(
      id: 'shrimp_pasta',
      name: 'Garlic shrimp pasta',
      kcal: 510, protein: 34, carbs: 62, fat: 13, minutes: 20, serves: 2,
      tags: ['Dinner', 'High protein'],
      ingredients: ['5 oz pasta (dry)', '8 oz shrimp', '3 cloves garlic', '1 tbsp olive oil', '1 cup cherry tomatoes', '2 cups spinach', 'Chili flakes, lemon, parsley'],
      steps: ['Cook the pasta and keep 1/2 cup of the water.', 'Cook the garlic in the oil for 1 minute, add the shrimp for 3 minutes.', 'Add the tomatoes and spinach, then the pasta and a splash of the water.', 'Finish with lemon, chili flakes and parsley.'],
    ),
    Recipe(
      id: 'pb_smoothie',
      name: 'Banana peanut butter smoothie',
      kcal: 390, protein: 25, carbs: 48, fat: 11, minutes: 5, serves: 1,
      tags: ['Breakfast', 'Snack', 'High protein', 'Under 400', 'Vegetarian'],
      ingredients: ['1 banana (frozen is best)', '1 cup milk', '1/2 scoop protein powder', '1 tbsp peanut butter', '1/4 cup oats', 'Ice'],
      steps: ['Put everything in a blender.', 'Blend until smooth and drink right away.'],
    ),
    Recipe(
      id: 'falafel_wrap',
      name: 'Baked falafel wrap',
      kcal: 470, protein: 17, carbs: 62, fat: 17, minutes: 30, serves: 2,
      tags: ['Lunch', 'Vegetarian'],
      ingredients: ['1 can chickpeas, drained', '1/2 onion', '1 clove garlic', 'Handful of parsley', '1 tsp cumin', '2 tbsp flour', '1 tbsp olive oil', '2 whole wheat wraps', '2 tbsp hummus', 'Lettuce, tomato, cucumber'],
      steps: ['Heat the oven to 400°F (200°C).', 'Blend the chickpeas, onion, garlic, parsley, cumin and flour, and shape into 8 small patties.', 'Brush with oil and bake for 20 minutes, turning once.', 'Fill the wraps with hummus, salad and the falafel.'],
    ),
    Recipe(
      id: 'cottage_pancakes',
      name: 'Cottage cheese pancakes',
      kcal: 330, protein: 26, carbs: 34, fat: 10, minutes: 15, serves: 1,
      tags: ['Breakfast', 'High protein', 'Under 400', 'Vegetarian'],
      ingredients: ['1/2 cup cottage cheese', '2 eggs', '1/3 cup oats', '1/2 tsp baking powder', '1/2 tsp vanilla', 'Berries to serve'],
      steps: ['Blend everything except the berries.', 'Cook small pancakes in a nonstick pan, about 2 minutes a side.', 'Serve with berries.'],
    ),
    Recipe(
      id: 'hummus_plate',
      name: 'Hummus veggie plate',
      kcal: 290, protein: 11, carbs: 30, fat: 14, minutes: 10, serves: 1,
      tags: ['Snack', 'Lunch', 'Under 400', 'Vegetarian'],
      ingredients: ['1/3 cup hummus', '1 small pita', '1 carrot', '1/2 cucumber', '1/2 bell pepper', 'Cherry tomatoes'],
      steps: ['Cut the vegetables into sticks.', 'Warm the pita and cut it into pieces.', 'Serve everything with the hummus for dipping.'],
    ),
    Recipe(
      id: 'chicken_fried_rice',
      name: 'Lighter chicken fried rice',
      kcal: 470, protein: 34, carbs: 55, fat: 12, minutes: 20, serves: 2,
      tags: ['Dinner', 'Lunch', 'High protein'],
      ingredients: ['8 oz chicken breast, diced', '2 cups cooked rice (cold is best)', '2 eggs', '1 cup frozen peas and carrots', '2 green onions', '2 tbsp low-sodium soy sauce', '2 tsp oil'],
      steps: ['Cook the chicken in half the oil until done, then set aside.', 'Scramble the eggs in the pan, then add the vegetables.', 'Add the rest of the oil and the rice and fry for 3 minutes.', 'Stir in the chicken, soy sauce and green onions.'],
    ),
    Recipe(
      id: 'chicken_kofta',
      name: 'Chicken kofta with salad',
      kcal: 280, protein: 28, carbs: 10, fat: 14, minutes: 30, serves: 2,
      tags: ['Dinner', 'High protein'],
      ingredients: ['10 oz ground chicken', '1/2 onion, grated', '1 clove garlic', '1 tsp each cumin and coriander', 'Handful of parsley', 'Salad: lettuce, tomato, cucumber, red onion', '1/4 cup yogurt with mint'],
      steps: ['Mix the chicken, onion, garlic, spices, parsley and salt.', 'Shape into 6 long koftas.', 'Grill or pan-fry for 10 to 12 minutes, turning, until cooked through.', 'Serve with the salad and the mint yogurt.'],
    ),
    Recipe(
      id: 'sweet_potato_tacos',
      name: 'Sweet potato and black bean tacos',
      kcal: 420, protein: 14, carbs: 66, fat: 11, minutes: 25, serves: 2,
      tags: ['Dinner', 'Vegetarian'],
      ingredients: ['1 large sweet potato, in cubes', '1 cup black beans', '1 tsp cumin', '1 tsp smoked paprika', '1 tbsp oil', '4 small corn tortillas', '1/4 avocado', 'Salsa, lime, cilantro'],
      steps: ['Toss the sweet potato with the oil and spices and roast at 425°F (220°C) for 20 minutes.', 'Warm the beans.', 'Fill the warm tortillas with sweet potato and beans.', 'Top with avocado, salsa, lime and cilantro.'],
    ),
    Recipe(
      id: 'date_bites',
      name: 'Date and almond energy bites',
      kcal: 185, protein: 5, carbs: 24, fat: 8, minutes: 15, serves: 6,
      tags: ['Snack', 'Under 400', 'Vegetarian'],
      ingredients: ['1 cup pitted dates', '3/4 cup almonds', '2 tbsp cocoa powder', '1 tbsp chia seeds', 'Pinch of salt', 'Shredded coconut to roll'],
      steps: ['Blend the almonds until crumbly.', 'Add the dates, cocoa, chia and salt and blend until sticky.', 'Roll into 18 balls and coat in coconut. One serving is 3 bites.'],
    ),
  ];

  static List<Recipe> withTag(String tag) {
    if (tag == 'All') return all;
    if (tag == 'Under 400') return all.where((r) => r.kcal <= 400).toList();
    return all.where((r) => r.tags.contains(tag)).toList();
  }
}
