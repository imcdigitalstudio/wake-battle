import 'package:flutter/painting.dart';

/// Store product IDs. Make these same IDs in Google Play Console and
/// App Store Connect when you upload. All are bought once and kept.
class Products {
  static const allCups = 'pc_all_cups'; // all cup styles, $4.99
  static const removeAds = 'pc_remove_ads'; // $2.99
  static const everything = 'pc_everything'; // all cups + no ads, $6.99

  static Set<String> get all => {
    allCups,
    removeAds,
    everything,
    for (final c in cupStyles)
      if (!c.free) c.productId,
  };
}

class Drink {
  const Drink(this.id, this.name, this.color, this.light, {this.pearls = false});
  final String id;
  final String name;
  final Color color;
  final Color light; // the top of the layer, a little lighter
  final bool pearls; // boba pearls drawn inside
  String get image => 'assets/drinks/$id.png';
}

/// The 9 drinks. Every drink has its own clear color.
const drinks = [
  Drink('matcha-latte', 'Matcha Latte', Color(0xFF4F9A1E), Color(0xFF86CB45)),
  Drink('strawberry-milk', 'Strawberry Milk', Color(0xFFEC4F82), Color(0xFFFF8DB2)),
  Drink('passionfruit-tea', 'Passionfruit Tea', Color(0xFFF06200), Color(0xFFFF9A2A)),
  Drink('butterfly-pea-tea', 'Butterfly Pea Tea', Color(0xFF1F3FD0), Color(0xFF4C74F6)),
  Drink('vanilla-latte', 'Vanilla Latte', Color(0xFFEBD3A0), Color(0xFFFFF0CF)),
  Drink('caramel-macchiato', 'Caramel Macchiato', Color(0xFFD5870A), Color(0xFFF4B536)),
  Drink('cold-brew', 'Cold Brew', Color(0xFF2B160A), Color(0xFF5A3620)),
  Drink('brown-sugar-boba', 'Brown Sugar Boba', Color(0xFFAA6C36), Color(0xFFD39A60), pearls: true),
  Drink('berry-latte', 'Berry Latte', Color(0xFF7B36C4), Color(0xFFA56AE8)),
];

class CupStyle {
  const CupStyle(this.number, this.name, {this.free = false, this.fallbackPrice = r'$0.99'});
  final int number; // picture cupNN.png
  final String name;
  final bool free;
  final String fallbackPrice;
  String get id => 'cup${number.toString().padLeft(2, '0')}';
  String get productId => 'pc_$id';
  String get image => 'assets/cups/$id.png';
}

const cupStyles = [
  CupStyle(1, 'Tall Glass', free: true),
  CupStyle(7, 'Ribbed Glass', free: true),
  CupStyle(9, 'Milk Bottle'),
  CupStyle(3, 'Mason Jar'),
  CupStyle(4, 'Tulip Glass'),
  CupStyle(6, 'Hourglass'),
  CupStyle(2, 'Round Bottle'),
  CupStyle(8, 'Goblet'),
  CupStyle(5, 'Square Glass'),
  CupStyle(10, 'Tea Cup'),
];

class World {
  const World(this.number, this.name, {this.dark = false});
  final int number;
  final String name;
  final bool dark; // the picture is dark, so light text reads better
  String get image => 'assets/backgrounds/bg${number.toString().padLeft(2, '0')}.jpg';
}

/// One café for every 100 levels.
const worlds = [
  World(1, 'Cozy Café'),
  World(2, 'Matcha House'),
  World(3, 'Boba Shop'),
  World(4, 'Beach Stand'),
  World(5, 'Rooftop Night', dark: true),
  World(6, 'Winter Café', dark: true),
  World(7, 'Garden Café'),
  World(8, 'Coffee Roastery', dark: true),
  World(9, 'Ice Cream Parlour'),
  World(10, 'Fruit Market'),
];

World worldFor(int level) => worlds[((level - 1) ~/ 100).clamp(0, worlds.length - 1)];

/// What helpers cost in coins, and what players earn.
class Coins {
  static const start = 300;
  static const win = 25;
  static const hardWin = 50; // double coins on hard levels
  static const weeklyPrize = 500;
  static const daily = 100;
  static const undo = 50;
  static const hint = 100;
  static const extraCup = 200;
  static const freeUndosPerLevel = 3;
  static const streakForHint = 3; // win this many in a row for a free hint
  static const weeklyGoal = 100; // drinks to serve in a week
}

class Palette {
  static const brown = Color(0xFF6B3E26);
  static const deep = Color(0xFF3E2316);
  static const cream = Color(0xFFFFF4E2);
  static const caramel = Color(0xFFE0A21F);
  static const gold = Color(0xFFFFC53D);
  static const pink = Color(0xFFFF6F91);
  static const green = Color(0xFF3FB56A);
  static const soft = Color(0xFF8C6A55);
}
