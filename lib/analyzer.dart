import 'rules.dart';

/// What we found on one product.
class Product {
  Product({
    required this.name,
    this.brand = '',
    this.barcode = '',
    this.imageUrl = '',
    this.ingredients = '',
    this.nutriScore = '',
    this.nova = 0,
    this.kcal100,
    this.sugar100,
    this.fat100,
    this.satFat100,
    this.salt100,
    this.servingSize = '',
    this.labels = const [],
    this.analysisTags = const [],
    this.additiveTags = const [],
    this.isDrink = false,
    this.source = 'label',
    this.demoIcon = '',
    this.demoColor = 0,
  });

  final String name;
  final String brand;
  final String barcode;
  final String imageUrl;
  final String ingredients;
  final String nutriScore;
  final int nova;
  final double? kcal100;
  final double? sugar100;
  final double? fat100;
  final double? satFat100;
  final double? salt100;
  final String servingSize;
  final List<String> labels;
  final List<String> analysisTags;
  final List<String> additiveTags;
  final bool isDrink;

  /// 'barcode', 'photo', 'typed' or 'demo'.
  final String source;

  /// For made-up example products only.
  final String demoIcon;
  final int demoColor;

  bool get hasNutrition => kcal100 != null || sugar100 != null || salt100 != null || fat100 != null;

  Map<String, dynamic> toJson() => {
    'name': name, 'brand': brand, 'barcode': barcode, 'imageUrl': imageUrl, 'ingredients': ingredients,
    'nutriScore': nutriScore, 'nova': nova, 'kcal100': kcal100, 'sugar100': sugar100, 'fat100': fat100,
    'satFat100': satFat100, 'salt100': salt100, 'servingSize': servingSize, 'labels': labels,
    'analysisTags': analysisTags, 'additiveTags': additiveTags, 'isDrink': isDrink, 'source': source,
    'demoIcon': demoIcon, 'demoColor': demoColor,
  };

  static double? _d(Object? v) => v == null ? null : (v as num).toDouble();

  factory Product.fromJson(Map<String, dynamic> j) => Product(
    name: j['name'] ?? '', brand: j['brand'] ?? '', barcode: j['barcode'] ?? '', imageUrl: j['imageUrl'] ?? '',
    ingredients: j['ingredients'] ?? '', nutriScore: j['nutriScore'] ?? '', nova: j['nova'] ?? 0,
    kcal100: _d(j['kcal100']), sugar100: _d(j['sugar100']), fat100: _d(j['fat100']),
    satFat100: _d(j['satFat100']), salt100: _d(j['salt100']), servingSize: j['servingSize'] ?? '',
    labels: List<String>.from(j['labels'] ?? const []), analysisTags: List<String>.from(j['analysisTags'] ?? const []),
    additiveTags: List<String>.from(j['additiveTags'] ?? const []), isDrink: j['isDrink'] ?? false,
    source: j['source'] ?? 'label', demoIcon: j['demoIcon'] ?? '', demoColor: j['demoColor'] ?? 0,
  );
}

/// One ingredient we found and what it means.
class Hit {
  Hit(this.rule, this.found);
  final Rule rule;

  /// The words as they were on the label.
  final String found;
}

enum HalalVerdict { certified, noneFound, doubtful, notHalal, unknown }

enum VegVerdict { vegan, vegetarian, notVegetarian, unsure, unknown }

enum Level { low, medium, high }

class NutrientRow {
  NutrientRow(this.name, this.value, this.unit, this.level);
  final String name;
  final double value;
  final String unit;
  final Level level;
}

class Report {
  Report({
    required this.product,
    required this.halal,
    required this.veg,
    required this.hits,
    required this.safe,
    required this.notes,
    required this.additives,
    required this.nutrients,
    required this.healthGrade,
    this.diet = const [],
  });

  final Product product;
  final HalalVerdict halal;
  final VegVerdict veg;

  /// Ingredients that make it not halal or doubtful, worst first.
  final List<Hit> hits;

  /// Items that look like a problem but are fine (fish gelatin, wine vinegar).
  final List<Hit> safe;

  /// Things worth knowing that don't change the verdict.
  final List<Hit> notes;

  /// E numbers on the label, with names.
  final List<String> additives;
  final List<NutrientRow> nutrients;

  /// A to E, or '' when we don't have the numbers.
  final String healthGrade;

  List<Hit> get haramHits => hits.where((h) => h.rule.halal == Halal.haram).toList();
  List<Hit> get doubtfulHits => hits.where((h) => h.rule.halal == Halal.doubtful).toList();
  /// Halal items that matter for vegetarians and vegans (milk, egg, fish).
  final List<Hit> diet;

  /// Items that make it not vegan or not vegetarian.
  List<Hit> get vegReasons {
    final all = [...hits, ...diet, ...safe, ...notes];
    if (veg == VegVerdict.notVegetarian) return all.where((h) => h.rule.veg == Veg.notVegetarian).toList();
    if (veg == VegVerdict.vegetarian) return all.where((h) => h.rule.veg == Veg.vegetarian).toList();
    if (veg == VegVerdict.unsure) return all.where((h) => h.rule.veg == Veg.unsure).toList();
    return const [];
  }
}

/// A simple A to E grade in the style of Nutri-Score, from the "bad" side
/// only (energy, sugar, saturated fat, salt), for products with no grade.
String simpleGrade(Product p) {
  int steps(double v, double step, int max) => (v / step).floor().clamp(0, max);
  final kj = p.kcal100! * 4.184;
  final sat = p.satFat100 ?? (p.fat100! * 0.4);
  final sodiumMg = p.salt100! * 400;
  if (p.isDrink) {
    if (kj <= 1 && p.sugar100! <= 0.5) return 'A';
    final pts = steps(kj, 30, 10) + steps(p.sugar100!, 1.5, 10) + steps(sat, 1, 10) + steps(sodiumMg, 90, 10);
    return pts <= 1 ? 'B' : pts <= 5 ? 'C' : pts <= 9 ? 'D' : 'E';
  }
  final pts = steps(kj, 335, 10) + steps(p.sugar100!, 4.5, 10) + steps(sat, 1, 10) + steps(sodiumMg, 90, 10);
  return pts <= 0 ? 'A' : pts <= 2 ? 'B' : pts <= 10 ? 'C' : pts <= 18 ? 'D' : 'E';
}

class Analyzer {
  /// Makes label text easy to match: lower case, one space, "E 471" -> "e471".
  static String normalize(String text) {
    var s = text.toLowerCase();
    s = s.replaceAll(RegExp(r'[\u2019\u2018`]'), "'");
    s = s.replaceAll(RegExp(r'[\r\n\t]+'), ' ');
    // Join words broken at the end of a line: "gela- tin".
    s = s.replaceAllMapped(RegExp(r'([a-z])- ([a-z])'), (m) => '${m[1]}${m[2]}');
    s = s.replaceAllMapped(RegExp(r'\b(?:e|ins)\s*[-.]?\s*(\d{3,4}[a-f]?)\b'), (m) => 'e${m[1]}');
    s = s.replaceAll(RegExp(r' {2,}'), ' ');
    return s.trim();
  }

  /// Takes the part after "Ingredients:" when a photo has more text on it.
  static String ingredientPart(String text) {
    final low = text.toLowerCase();
    final i = low.indexOf(RegExp(r'ingred[il1]ents?\s*[:;.]?'));
    if (i < 0) return text;
    var rest = text.substring(i);
    rest = rest.replaceFirst(RegExp(r'^[^:;]*[:;]\s*', caseSensitive: false), '');
    final low2 = rest.toLowerCase();
    // Stop at common things printed after the list.
    final stop = RegExp(r'(nutrition facts|distributed by|manufactured by|made by|best before|keep refrigerated|store in|net wt|net weight)');
    final m = stop.firstMatch(low2);
    return m == null ? rest : rest.substring(0, m.start);
  }

  static Report check(Product p) {
    var text = normalize(p.ingredients);
    final found = <String, Hit>{};
    final safe = <String, Hit>{};
    final notes = <String, Hit>{};

    // Longest phrases first, so "pork gelatin" wins over "gelatin" and
    // "wine vinegar" over "wine". A matched phrase is blanked out.
    final pairs = <(String, Rule, int)>[];
    for (final r in safeRules) {
      for (final w in r.words) {
        pairs.add((w, r, 0));
      }
    }
    for (final r in rules) {
      for (final w in r.words) {
        pairs.add((w, r, 1));
      }
    }
    for (final r in noteRules) {
      for (final w in r.words) {
        pairs.add((w, r, 2));
      }
    }
    pairs.sort((a, b) {
      final c = b.$1.length.compareTo(a.$1.length);
      return c != 0 ? c : a.$3.compareTo(b.$3);
    });
    for (final (w, r, kind) in pairs) {
      final re = RegExp('(?<![a-z0-9])${RegExp.escape(w)}(?![a-z0-9])');
      final m = re.firstMatch(text);
      if (m == null) continue;
      final target = kind == 0 ? safe : kind == 1 ? found : notes;
      target.putIfAbsent(r.id, () => Hit(r, m[0]!));
      text = text.replaceAllMapped(re, (m) => ' ' * m[0]!.length);
    }

    // E numbers on the label or from the database.
    final codes = <String>{};
    for (final m in RegExp(r'\be(\d{3,4}[a-f]?)\b').allMatches(text)) {
      codes.add(m[1]!);
    }
    for (final t in p.additiveTags) {
      final m = RegExp(r'e(\d{3,4}[a-f]?)$').firstMatch(t.toLowerCase());
      if (m != null) codes.add(m[1]!);
    }
    const cancels = {
      'fish_gelatin': 'gelatin', 'halal_gelatin': 'gelatin', 'plant_gelatin': 'gelatin',
      'plant_glycerin': 'glycerin', 'plant_mono': 'mono', 'plant_stearate': 'stearate', 'plant_rennet': 'rennet',
    };
    final cancelled = {for (final id in safe.keys) if (cancels[id] != null) cancels[id]!};
    for (final c in codes) {
      for (final r in rules) {
        if (r.codes.contains(c) && !found.containsKey(r.id) && !cancelled.contains(r.id)) {
          found[r.id] = Hit(r, 'E$c');
        }
      }
    }
    // The pork gelatin rule covers plain gelatin too.
    if (found.containsKey('pork_gelatin')) found.remove('gelatin');
    if (found.containsKey('beef_gelatin')) found.remove('gelatin');

    final hits = found.values.toList()..sort((a, b) => b.rule.halal.index.compareTo(a.rule.halal.index));
    final problem = hits.where((h) => h.rule.halal != Halal.ok).toList();
    final okHits = hits.where((h) => h.rule.halal == Halal.ok).toList();

    final certified = p.labels.any((l) => l.toLowerCase().contains('halal'));
    final hasText = normalize(p.ingredients).length >= 3;
    HalalVerdict halal;
    if (problem.any((h) => h.rule.halal == Halal.haram)) {
      halal = HalalVerdict.notHalal;
    } else if (certified) {
      halal = HalalVerdict.certified;
    } else if (!hasText) {
      halal = HalalVerdict.unknown;
    } else if (problem.isNotEmpty) {
      halal = HalalVerdict.doubtful;
    } else {
      halal = HalalVerdict.noneFound;
    }

    final all = [...hits, ...safe.values, ...notes.values];
    VegVerdict veg;
    final tags = p.analysisTags.map((t) => t.toLowerCase()).toSet();
    if (!hasText) {
      veg = tags.contains('en:vegan')
          ? VegVerdict.vegan
          : tags.contains('en:non-vegetarian')
              ? VegVerdict.notVegetarian
              : tags.contains('en:vegetarian')
                  ? VegVerdict.vegetarian
                  : VegVerdict.unknown;
    } else if (all.any((h) => h.rule.veg == Veg.notVegetarian)) {
      veg = VegVerdict.notVegetarian;
    } else if (all.any((h) => h.rule.veg == Veg.vegetarian)) {
      veg = VegVerdict.vegetarian;
    } else if (all.any((h) => h.rule.veg == Veg.unsure)) {
      veg = VegVerdict.unsure;
    } else {
      veg = VegVerdict.vegan;
    }

    final additives = codes.map((c) => eNames[c] == null ? 'E$c' : 'E$c ${eNames[c]}').toList()..sort();

    final nutrients = <NutrientRow>[];
    Level lvl(double v, double low, double high) => v <= low ? Level.low : v > high ? Level.high : Level.medium;
    final d = p.isDrink;
    if (p.kcal100 != null) {
      nutrients.add(NutrientRow('Calories', p.kcal100!, 'kcal', lvl(p.kcal100!, d ? 20 : 150, d ? 70 : 400)));
    }
    if (p.sugar100 != null) {
      nutrients.add(NutrientRow('Sugar', p.sugar100!, 'g', lvl(p.sugar100!, d ? 2.5 : 5, d ? 11.25 : 22.5)));
    }
    if (p.fat100 != null) {
      nutrients.add(NutrientRow('Fat', p.fat100!, 'g', lvl(p.fat100!, d ? 1.5 : 3, d ? 8.75 : 17.5)));
    }
    if (p.satFat100 != null) {
      nutrients.add(NutrientRow('Saturated fat', p.satFat100!, 'g', lvl(p.satFat100!, d ? 0.75 : 1.5, d ? 2.5 : 5)));
    }
    if (p.salt100 != null) {
      nutrients.add(NutrientRow('Salt', p.salt100!, 'g', lvl(p.salt100!, d ? 0.3 : 0.3, d ? 0.75 : 1.5)));
    }

    var grade = p.nutriScore.toUpperCase();
    if (!'ABCDE'.contains(grade) || grade.length != 1) grade = '';
    if (grade.isEmpty && p.kcal100 != null && p.sugar100 != null && (p.satFat100 != null || p.fat100 != null) && p.salt100 != null) {
      grade = simpleGrade(p);
    }

    final r = Report(
      product: p,
      halal: halal,
      veg: veg,
      hits: problem,
      safe: safe.values.toList(),
      notes: notes.values.toList(),
      additives: additives,
      nutrients: nutrients,
      healthGrade: grade,
      diet: okHits,
    );
    return r;
  }
}
