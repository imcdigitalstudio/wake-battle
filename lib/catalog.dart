import 'package:flutter/painting.dart';

/// Store product IDs. The same IDs are made in App Store Connect.
class Products {
  static const removeAds = 'fr_remove_ads'; // $2.99, kept forever
  static const allThemes = 'fr_all_themes'; // $2.99, kept forever
  static const vip = 'fr_vip'; // $6.99, kept forever: no ads + all fridges
  static const coinsSmall = 'fr_coins_small'; // $0.99, used up: 1,000 coins
  static const coinsMedium = 'fr_coins_medium'; // $4.99, used up: 6,000 coins
  static const coinsBig = 'fr_coins_big'; // $9.99, used up: 15,000 coins

  static const consumable = {coinsSmall, coinsMedium, coinsBig};
  static const coinPacks = {coinsSmall: 1000, coinsMedium: 6000, coinsBig: 15000};

  static Set<String> get all => {removeAds, allThemes, vip, coinsSmall, coinsMedium, coinsBig};
}

/// A fridge colour.
class FridgeTheme {
  const FridgeTheme(this.id, this.name, this.body, this.inside, this.edge, {this.coins = 0});
  final String id;
  final String name;
  final Color body;
  final Color inside;
  final Color edge;
  final int coins;
  bool get free => coins == 0;
}

const themes = [
  FridgeTheme('white', 'Classic White', Color(0xFFF7F9FC), Color(0xFFEAF4FB), Color(0xFFC9D6E3)),
  FridgeTheme('mint', 'Mint Retro', Color(0xFFBFEBDD), Color(0xFFEFFBF6), Color(0xFF79C7AE), coins: 2000),
  FridgeTheme('pink', 'Pink Retro', Color(0xFFFFC9DA), Color(0xFFFFF1F6), Color(0xFFF08DAF), coins: 3500),
  FridgeTheme('butter', 'Butter Yellow', Color(0xFFFFE9A8), Color(0xFFFFFBEA), Color(0xFFE8C25A), coins: 5000),
  FridgeTheme('sky', 'Sky Blue', Color(0xFFBFE2FF), Color(0xFFF0F8FF), Color(0xFF6FB3EE), coins: 7000),
  FridgeTheme('steel', 'Steel', Color(0xFF9AA6B2), Color(0xFFE9EEF2), Color(0xFF66727F), coins: 10000),
];

FridgeTheme themeById(String id) => themes.firstWhere((t) => t.id == id, orElse: () => themes.first);

/// What helpers cost in coins, and what players earn.
class Coins {
  static const start = 300;
  static const win = 20;
  static const restock = 60;
  static const daily = 150;
  static const hint = 80;
  static const shuffle = 120;
  static const time = 150;
  static const undo = 40;
  static const extraSeconds = 30;
}

class Palette {
  static const navy = Color(0xFF1C3557);
  static const deep = Color(0xFF10233F);
  static const blue = Color(0xFF2F80ED);
  static const sky = Color(0xFF7CC6FF);
  static const ice = Color(0xFFEAF6FF);
  static const gold = Color(0xFFFFC53D);
  static const orange = Color(0xFFFF8A1F);
  static const green = Color(0xFF2DBE6C);
  static const red = Color(0xFFFF4D4D);
  static const purple = Color(0xFF7B5CFF);
  static const peach = Color(0xFFFFE3C8);
}
