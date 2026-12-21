import 'package:flutter/painting.dart';

/// Store product IDs. Make these same IDs in Google Play Console and
/// App Store Connect when you upload.
class Products {
  static const allItems = 'la_all_items'; // all rockets and backgrounds, $9.99
  static const removeAds = 'la_remove_ads'; // $2.99
  static const everything = 'la_everything'; // all items + no ads, $10.99

  static Set<String> get all => {
        allItems,
        removeAds,
        everything,
        for (final s in rocketSkins) if (!s.free) s.productId,
        for (final b in backgrounds) if (!b.free) b.productId,
      };
}

class RocketSkin {
  final String id; // file name start, like r02_gold
  final String name;
  final bool free;
  final String fallbackPrice;
  const RocketSkin(this.id, this.name, {this.free = false, this.fallbackPrice = r'$0.99'});
  String get productId => 'la_rocket_${id.substring(4)}';
  String image(int color) => 'assets/rockets/${id}_${rocketColors[color]}.png';
}

class Background {
  final String id; // file name, like bg02_sunset
  final String name;
  final bool free;
  final bool dark; // light text looks better on it
  final String fallbackPrice;
  const Background(this.id, this.name, {this.free = false, this.dark = true, this.fallbackPrice = r'$0.99'});
  String get productId => 'la_bg_${id.substring(5)}';
  String get image => 'assets/backgrounds/$id.jpg';
}

const rocketColors = ['red', 'blue', 'green', 'yellow', 'purple', 'orange'];

const rocketSkins = [
  RocketSkin('r01_classic', 'Classic', free: true),
  RocketSkin('r02_gold', 'Gold'),
  RocketSkin('r03_shuttle', 'Shuttle'),
  RocketSkin('r04_candy', 'Candy'),
  RocketSkin('r05_silver', 'Silver Jet'),
  RocketSkin('r06_firered', 'Fire Red'),
  RocketSkin('r07_ice', 'Ice'),
  RocketSkin('r08_rainbow', 'Rainbow'),
  RocketSkin('r09_wood', 'Wooden Toy'),
  RocketSkin('r10_neon', 'Neon'),
];

const backgrounds = [
  Background('bg01_night', 'Night Space', free: true),
  Background('bg02_sunset', 'Sunset', dark: false),
  Background('bg03_ocean', 'Ocean'),
  Background('bg04_candy', 'Candy Land', dark: false),
  Background('bg05_snow', 'Snow Hills', dark: false),
  Background('bg06_desert', 'Desert Night'),
  Background('bg07_hills', 'Green Hills', dark: false),
  Background('bg08_galaxy', 'Galaxy'),
  Background('bg09_garden', 'Flower Garden', dark: false),
  Background('bg10_moon', 'Moon'),
];

class Palette {
  static const purple = Color(0xFF5A46AA);
  static const deep = Color(0xFF241B5C);
  static const gold = Color(0xFFFFC53D);
  static const pink = Color(0xFFFF5A7A);
  static const green = Color(0xFF2BC46B);
}
