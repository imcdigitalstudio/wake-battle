import 'package:flutter_test/flutter_test.dart';
import 'package:label_light/analyzer.dart';
import 'package:label_light/demo.dart';

Report c(String ingr, {List<String> labels = const []}) =>
    Analyzer.check(Product(name: 't', ingredients: ingr, labels: labels));

void main() {
  test('plain chips are fine and vegan', () {
    final r = c('Potatoes, sunflower oil, sea salt.');
    expect(r.halal, HalalVerdict.noneFound);
    expect(r.veg, VegVerdict.vegan);
  });
  test('pork is not halal', () {
    expect(c('Water, PORK, salt').halal, HalalVerdict.notHalal);
    expect(c('bacon bits').halal, HalalVerdict.notHalal);
    expect(c('Lard, flour').halal, HalalVerdict.notHalal);
  });
  test('words inside other words do not count', () {
    expect(c('Graham flour, pigment-free, ginger, champignon, nutmeg, chickpeas, honeydew').haramHits, isEmpty);
    expect(c('Ginger ale flavor').halal, isNot(HalalVerdict.notHalal));
  });
  test('gelatin is doubtful, fish gelatin is fine, pork gelatin is not halal', () {
    expect(c('sugar, gelatin').halal, HalalVerdict.doubtful);
    expect(c('sugar, fish gelatin (E441)').halal, HalalVerdict.noneFound);
    final r = c('sugar, pork gelatin');
    expect(r.halal, HalalVerdict.notHalal);
    expect(r.hits.map((h) => h.rule.id), ['pork_gelatin']);
    expect(c('sugar, gelatine (halal)').halal, HalalVerdict.noneFound);
  });
  test('E numbers in many spellings', () {
    expect(c('sugar, E 120').hits.single.rule.id, 'carmine');
    expect(c('sugar, ins-471').hits.single.rule.id, 'mono');
    expect(c('sugar, e441').hits.single.rule.id, 'gelatin');
    expect(c('Emulsifier (E-471)').halal, HalalVerdict.doubtful);
  });
  test('wine vinegar and sugar alcohol are fine, wine and rum are not', () {
    expect(c('red wine vinegar, salt').halal, HalalVerdict.noneFound);
    expect(c('erythritol (a sugar alcohol)').halal, HalalVerdict.noneFound);
    expect(c('cooking wine').halal, HalalVerdict.notHalal);
    expect(c('raisins, rum').halal, HalalVerdict.notHalal);
    expect(c('flavor (alcohol)').halal, HalalVerdict.doubtful);
  });
  test('plant versions are fine', () {
    expect(c('vegetable glycerin').halal, HalalVerdict.noneFound);
    expect(c('microbial rennet').halal, HalalVerdict.noneFound);
    expect(c('mono and diglycerides (vegetable)').halal, HalalVerdict.noneFound);
    expect(c('cocoa butter, peanut butter').veg, VegVerdict.vegan);
    expect(c('cream of tartar').veg, VegVerdict.vegan);
  });
  test('halal mark wins over doubtful items, not over haram ones', () {
    expect(c('beef, salt', labels: ['en:halal']).halal, HalalVerdict.certified);
    expect(c('pork, salt', labels: ['en:halal']).halal, HalalVerdict.notHalal);
    expect(c('halal beef, salt').halal, HalalVerdict.noneFound);
  });
  test('vegetarian and vegan', () {
    expect(c('milk, sugar').veg, VegVerdict.vegetarian);
    expect(c('oats, honey').veg, VegVerdict.vegetarian);
    expect(c('sugar, carmine').veg, VegVerdict.notVegetarian);
    expect(c('anchovies, oil').veg, VegVerdict.notVegetarian);
    expect(c('anchovies, oil').halal, HalalVerdict.noneFound);
  });
  test('no ingredients means unknown', () {
    expect(c('').halal, HalalVerdict.unknown);
  });
  test('finds the ingredient list on a photo with other words', () {
    const photo = 'NET WT 5 OZ\nINGREDIENTS: SUGAR, GELA-\nTIN, CITRIC ACID.\nDistributed by Snack Co.';
    final part = Analyzer.ingredientPart(photo);
    expect(part.toLowerCase(), contains('sugar'));
    expect(part.toLowerCase(), isNot(contains('distributed')));
    expect(c(part).hits.single.rule.id, 'gelatin');
  });
  test('health levels and grade', () {
    final r = Analyzer.check(demoProducts.first);
    expect(r.nutrients.firstWhere((n) => n.name == 'Sugar').level, Level.high);
    expect(r.healthGrade, isNotEmpty);
    final water = Analyzer.check(demoProducts.firstWhere((p) => p.name.contains('Water')));
    expect(water.healthGrade, 'A');
    final g = {for (final p in demoProducts) p.name: Analyzer.check(p).healthGrade};
    expect(g['Fruity Bears Gummies'], anyOf('D', 'E'));
    expect(g['Sea Salt Potato Chips'], anyOf('C', 'D'));
  });
  test('all demo products give the verdicts the tour expects', () {
    final want = {
      'Fruity Bears Gummies': HalalVerdict.doubtful,
      'Classic Vanilla Ice Cream': HalalVerdict.doubtful,
      'Sea Salt Potato Chips': HalalVerdict.noneFound,
      'Cheesy Corn Puffs': HalalVerdict.doubtful,
      'Rum & Raisin Chocolate': HalalVerdict.notHalal,
      'Strawberry Yogurt Drink': HalalVerdict.doubtful,
      'Pepperoni Pizza Bites': HalalVerdict.notHalal,
      'Honey Oat Granola Bar': HalalVerdict.noneFound,
      'Fluffy Marshmallows': HalalVerdict.notHalal,
      'Lemon Sparkling Water': HalalVerdict.noneFound,
      'Halal Beef Jerky': HalalVerdict.certified,
    };
    for (final p in demoProducts) {
      expect(Analyzer.check(p).halal, want[p.name], reason: p.name);
    }
  });
}
