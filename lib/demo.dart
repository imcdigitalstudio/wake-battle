import 'analyzer.dart';

/// Made-up example products for the tour, store pictures and Reels.
/// The names are invented; they are not real brands.
final demoProducts = <Product>[
  Product(
    name: 'Fruity Bears Gummies', brand: 'Sunny Snack Co.', barcode: '0000000000017', source: 'demo',
    ingredients: 'Ingredients: Glucose syrup, sugar, gelatin, dextrose, citric acid, natural flavors, carmine (color), carnauba wax.',
    kcal100: 343, sugar100: 46, fat100: 0.2, satFat100: 0.1, salt100: 0.05, nova: 4, demoIcon: 'candy', demoColor: 0xFFFF6B6B,
  ),
  Product(
    name: 'Classic Vanilla Ice Cream', brand: 'Maple Valley', barcode: '0000000000024', source: 'demo',
    ingredients: 'Ingredients: Cream, skim milk, sugar, egg yolks, vanilla extract, guar gum.',
    kcal100: 230, sugar100: 21, fat100: 13, satFat100: 8, salt100: 0.15, nova: 3, demoIcon: 'icecream', demoColor: 0xFFF5C26B,
  ),
  Product(
    name: 'Sea Salt Potato Chips', brand: 'Golden Field', barcode: '0000000000031', source: 'demo',
    ingredients: 'Ingredients: Potatoes, sunflower oil, sea salt.',
    kcal100: 536, sugar100: 0.5, fat100: 34, satFat100: 3.2, salt100: 1.3, nova: 3, demoIcon: 'chips', demoColor: 0xFFF2A516,
  ),
  Product(
    name: 'Cheesy Corn Puffs', brand: 'Crunch Town', barcode: '0000000000048', source: 'demo',
    ingredients: 'Ingredients: Enriched corn meal, vegetable oil, cheese (milk, salt, cheese cultures, enzymes), whey, salt, maltodextrin, disodium inosinate, disodium guanylate.',
    kcal100: 557, sugar100: 2.6, fat100: 36, satFat100: 5.1, salt100: 2.1, nova: 4, demoIcon: 'puffs', demoColor: 0xFFFF8A3D,
  ),
  Product(
    name: 'Rum & Raisin Chocolate', brand: 'Velvet Cocoa', barcode: '0000000000055', source: 'demo',
    ingredients: 'Ingredients: Sugar, cocoa butter, milk powder, raisins, cocoa mass, rum, soy lecithin, natural flavor.',
    kcal100: 520, sugar100: 52, fat100: 29, satFat100: 18, salt100: 0.2, nova: 4, demoIcon: 'choco', demoColor: 0xFF8B5A3C,
  ),
  Product(
    name: 'Strawberry Yogurt Drink', brand: 'Meadow Fresh', barcode: '0000000000062', source: 'demo', isDrink: true,
    ingredients: 'Ingredients: Cultured milk, sugar, strawberry puree, pectin, carmine, natural flavor.',
    kcal100: 78, sugar100: 11.8, fat100: 1.6, satFat100: 1, salt100: 0.12, nova: 3, demoIcon: 'drink', demoColor: 0xFFFF7EB3,
  ),
  Product(
    name: 'Pepperoni Pizza Bites', brand: 'Oven Joy', barcode: '0000000000079', source: 'demo',
    ingredients: 'Ingredients: Wheat flour, water, mozzarella cheese, pepperoni (pork, beef, salt, spices), tomato paste, yeast, soybean oil.',
    kcal100: 265, sugar100: 3, fat100: 11, satFat100: 4.5, salt100: 1.4, nova: 4, demoIcon: 'pizza', demoColor: 0xFFE5484D,
  ),
  Product(
    name: 'Honey Oat Granola Bar', brand: 'Trail Morning', barcode: '0000000000086', source: 'demo',
    ingredients: 'Ingredients: Whole grain oats, honey, almonds, brown rice syrup, sunflower oil, sea salt.',
    kcal100: 440, sugar100: 18, fat100: 17, satFat100: 2, salt100: 0.4, nova: 3, demoIcon: 'bar', demoColor: 0xFFC9963F,
  ),
  Product(
    name: 'Fluffy Marshmallows', brand: 'Cloud Treats', barcode: '0000000000093', source: 'demo',
    ingredients: 'Ingredients: Sugar, corn syrup, water, pork gelatin, natural and artificial flavor.',
    kcal100: 318, sugar100: 58, fat100: 0.2, satFat100: 0, salt100: 0.2, nova: 4, demoIcon: 'mallow', demoColor: 0xFFB9A7FF,
  ),
  Product(
    name: 'Lemon Sparkling Water', brand: 'Clear Spring', barcode: '0000000000109', source: 'demo', isDrink: true,
    ingredients: 'Ingredients: Carbonated water, natural lemon flavor.',
    kcal100: 0, sugar100: 0, fat100: 0, satFat100: 0, salt100: 0.01, nova: 1, demoIcon: 'water', demoColor: 0xFF4FC3F7,
  ),
  Product(
    name: 'Halal Beef Jerky', brand: 'Prairie Halal', barcode: '0000000000116', source: 'demo',
    labels: const ['en:halal'],
    ingredients: 'Ingredients: Halal beef, water, brown sugar, soy sauce, salt, black pepper, garlic powder.',
    kcal100: 280, sugar100: 14, fat100: 4, satFat100: 1.5, salt100: 3.6, nova: 3, demoIcon: 'jerky', demoColor: 0xFF9C4A2F,
  ),
];

Product? demoByBarcode(String code) {
  for (final p in demoProducts) {
    if (p.barcode == code) return p;
  }
  return null;
}
