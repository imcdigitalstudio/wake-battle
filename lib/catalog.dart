import 'dart:math';

import 'package:flutter/painting.dart';

/// Store product IDs. The same IDs are made in App Store Connect.
class Products {
  static const removeAds = 'ss_remove_ads'; // $2.99, kept forever
  static const doubler = 'ss_coin_doubler'; // $4.99, kept forever: 2x coins
  static const allBalls = 'ss_all_balls'; // $3.99, kept forever
  static const vip = 'ss_vip'; // $7.99, kept forever: all of the above
  static const coinsSmall = 'ss_coins_small'; // $0.99, used up: 5,000 coins
  static const coinsBig = 'ss_coins_big'; // $4.99, used up: 40,000 coins

  static const consumable = {coinsSmall, coinsBig};
  static const coinPacks = {coinsSmall: 5000, coinsBig: 40000};

  static Set<String> get all => {
    removeAds,
    doubler,
    allBalls,
    vip,
    coinsSmall,
    coinsBig,
    for (final b in balls)
      if (b.productId != null) b.productId!,
  };
}

/// A ball look. Free, bought with coins, or bought in the store.
class BallSkin {
  const BallSkin(this.id, this.name, this.base, this.light, this.dark, {this.coins = 0, this.productId, this.sparkle = false, this.stripes});
  final String id;
  final String name;
  final Color base;
  final Color light;
  final Color dark;
  final int coins; // 0 = free
  final String? productId; // can also be bought for $0.99
  final bool sparkle;
  final Color? stripes;
  bool get free => coins == 0 && productId == null;
}

const balls = [
  BallSkin('snow', 'Snowball', Color(0xFFF4F8FF), Color(0xFFFFFFFF), Color(0xFFB9CBE6)),
  BallSkin('ice', 'Ice Ball', Color(0xFF8FE3FF), Color(0xFFE6FBFF), Color(0xFF2E9BD6), coins: 3000, productId: 'ss_ball_ice'),
  BallSkin('candy', 'Candy Ball', Color(0xFFFFF0F6), Color(0xFFFFFFFF), Color(0xFFE7A6C0), coins: 8000, productId: 'ss_ball_candy', stripes: Color(0xFFFF4F8B)),
  BallSkin('emerald', 'Emerald Ball', Color(0xFF2FCB7E), Color(0xFFB5FFD6), Color(0xFF0F7A47), coins: 15000, productId: 'ss_ball_emerald', sparkle: true),
  BallSkin('lava', 'Lava Ball', Color(0xFFFF7A1A), Color(0xFFFFE08A), Color(0xFFB0220C), coins: 25000, productId: 'ss_ball_lava'),
  BallSkin('galaxy', 'Galaxy Ball', Color(0xFF5B3CC4), Color(0xFFB9A6FF), Color(0xFF1C1150), coins: 40000, productId: 'ss_ball_galaxy', sparkle: true),
  BallSkin('gold', 'Gold Ball', Color(0xFFFFC83D), Color(0xFFFFF4C2), Color(0xFFB57A06), coins: 60000, productId: 'ss_ball_gold', sparkle: true),
  BallSkin('diamond', 'Diamond Ball', Color(0xFFCFF6FF), Color(0xFFFFFFFF), Color(0xFF6FB8E8), coins: 90000, productId: 'ss_ball_diamond', sparkle: true),
];

BallSkin ballById(String id) => balls.firstWhere((b) => b.id == id, orElse: () => balls.first);

/// A world: its own sky, hills and finish line.
class World {
  const World(this.number, this.name, this.goal, {required this.skyTop, required this.skyBottom, required this.far, required this.near, required this.snowShade, this.night = false, this.icy = false});
  final int number;
  final String name;
  final int goal; // metres to the finish line
  final Color skyTop;
  final Color skyBottom;
  final Color far; // far mountains
  final Color near; // near hills
  final Color snowShade; // blue shade under the snow top
  final bool night;
  final bool icy; // slippery: less friction
}

const worlds = [
  World(1, 'Snowy Hills', 400, skyTop: Color(0xFF6EC3FF), skyBottom: Color(0xFFDFF3FF), far: Color(0xFFB7D6F2), near: Color(0xFF8DBEE6), snowShade: Color(0xFFC5DCF5)),
  World(2, 'Pine Forest', 600, skyTop: Color(0xFF5AB0F0), skyBottom: Color(0xFFE8F6FF), far: Color(0xFFA9CBE3), near: Color(0xFF6E9FC4), snowShade: Color(0xFFBFD7EE)),
  World(3, 'Frozen Lake', 850, skyTop: Color(0xFF7FD6FF), skyBottom: Color(0xFFF2FCFF), far: Color(0xFFBEE6F7), near: Color(0xFF94CDE8), snowShade: Color(0xFFB7E3F6), icy: true),
  World(4, 'Sunset Peaks', 1100, skyTop: Color(0xFFFF8A65), skyBottom: Color(0xFFFFE0B2), far: Color(0xFFE6A19A), near: Color(0xFFB98395), snowShade: Color(0xFFF2CFD6)),
  World(5, 'Aurora Night', 1400, skyTop: Color(0xFF0B1638), skyBottom: Color(0xFF26407A), far: Color(0xFF2F4B86), near: Color(0xFF1E3366), snowShade: Color(0xFF9DB3DE), night: true),
  World(6, 'Crystal Valley', 1750, skyTop: Color(0xFF8E7CFF), skyBottom: Color(0xFFE9E3FF), far: Color(0xFFC3B6F2), near: Color(0xFF9F8FDE), snowShade: Color(0xFFD5CCF5), icy: true),
  World(7, 'Candy Mountain', 2000, skyTop: Color(0xFFFF9EC7), skyBottom: Color(0xFFFFEAF3), far: Color(0xFFF4B9D3), near: Color(0xFFE596BC), snowShade: Color(0xFFF7D2E2)),
  World(8, 'Golden Summit', 2400, skyTop: Color(0xFFFFB300), skyBottom: Color(0xFFFFF3C4), far: Color(0xFFE9C46A), near: Color(0xFFD4A24C), snowShade: Color(0xFFF3E1B0)),
];

World worldByNumber(int n) => worlds[(n - 1).clamp(0, worlds.length - 1)];

/// The 5 upgrades on the main screen.
class Upgrade {
  const Upgrade(this.id, this.name, this.image, this.basePrice, this.what);
  final String id;
  final String name;
  final String image;
  final int basePrice;
  final String what;

  static const maxLevel = 60;

  /// Price of the next level.
  int price(int level) => (basePrice * pow(1.14, level)).round() ~/ 5 * 5;
}

const upgrades = [
  Upgrade('launch', 'Launch', 'assets/items/rocket.png', 40, 'Faster start'),
  Upgrade('size', 'Size', 'assets/items/snowflake.png', 60, 'Bigger ball'),
  Upgrade('grow', 'Grow', 'assets/items/evergreen_tree.png', 50, 'Grows faster'),
  Upgrade('boost', 'Boost', 'assets/items/high_voltage.png', 70, 'Longer boost'),
  Upgrade('coins', 'Coins', 'assets/items/coin.png', 90, 'More coins'),
];

class Palette {
  static const navy = Color(0xFF15305E);
  static const deep = Color(0xFF0D1F40);
  static const blue = Color(0xFF2F80ED);
  static const sky = Color(0xFF6EC3FF);
  static const ice = Color(0xFFE8F6FF);
  static const gold = Color(0xFFFFC53D);
  static const orange = Color(0xFFFF8A1F);
  static const green = Color(0xFF2DBE6C);
  static const red = Color(0xFFFF4D4D);
  static const purple = Color(0xFF7B5CFF);
}

/// Daily gift and other coin amounts.
class Coins {
  static const start = 0;
  static const daily = 300;
  static const worldBonus = 600; // times world number
}
