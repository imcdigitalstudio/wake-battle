import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import 'logic.dart';

/// Real widths of the foods in metres, from the 3D models.
const foodWidth = {
  'water': 0.081, 'orange_juice': 0.081, 'pink_milk': 0.081,
  'red_soda': 0.066, 'green_soda': 0.066, 'lemon_soda': 0.066,
  'milk': 0.072, 'choco_milk': 0.072, 'juice_box': 0.055, 'yogurt': 0.09,
  'apple': 0.069, 'green_apple': 0.069, 'orange': 0.069, 'lemon': 0.095, 'grapes': 0.14, 'eggs': 0.16,
};

/// Real heights of the foods in metres.
const foodHeight = {
  'water': 0.263, 'orange_juice': 0.263, 'pink_milk': 0.263,
  'red_soda': 0.121, 'green_soda': 0.121, 'lemon_soda': 0.121,
  'milk': 0.197, 'choco_milk': 0.197, 'juice_box': 0.16, 'yogurt': 0.076,
  'apple': 0.087, 'green_apple': 0.087, 'orange': 0.087, 'lemon': 0.061, 'grapes': 0.12, 'eggs': 0.071,
};

class SpriteInfo {
  SpriteInfo(this.image, this.ax, this.ay);
  final ui.Image image;
  final double ax, ay; // where the food's base is, 0..1 of the picture
}

class TrayCell {
  const TrayCell(this.x, this.y, this.ppm, this.cell);
  final double x, y, ppm, cell;
}

/// All baked pictures and spots, loaded once.
class Art {
  Art._();
  static Art? _one;
  static Art? get ready => _one;

  late final Layout layout;
  late final double ppm; // pixels per metre in the food pictures
  late final List<int> pitches;
  final sprites = <String, Map<int, SpriteInfo>>{};
  final backs = <String, ui.Image>{};
  final fronts = <String, ui.Image>{};
  late final ui.Image tray;
  late final int trayW, trayH;
  late final List<TrayCell> cells;

  static Future<ui.Image> _img(String path) async {
    final data = await rootBundle.load(path);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    return (await codec.getNextFrame()).image;
  }

  static Future<Art> load() async {
    if (_one != null) return _one!;
    final a = Art._();
    a.layout = Layout.fromJson(jsonDecode(await rootBundle.loadString('assets/game/zones.json')) as Map<String, dynamic>);
    final sj = jsonDecode(await rootBundle.loadString('assets/game/sprites.json')) as Map<String, dynamic>;
    a.ppm = (sj['ppm'] as num).toDouble();
    a.pitches = [for (final p in sj['pitches'] as List) p as int];
    final futures = <Future<void>>[];
    for (final e in (sj['foods'] as Map<String, dynamic>).entries) {
      final m = <int, SpriteInfo>{};
      a.sprites[e.key] = m;
      for (final pe in (e.value as Map<String, dynamic>).entries) {
        final info = pe.value as Map<String, dynamic>;
        futures.add(_img('assets/game/food/${e.key}_${pe.key}.png').then((img) {
          m[int.parse(pe.key)] = SpriteInfo(img, (info['ax'] as num).toDouble(), (info['ay'] as num).toDouble());
        }));
      }
    }
    final tj = jsonDecode(await rootBundle.loadString('assets/game/tray.json')) as Map<String, dynamic>;
    a.trayW = tj['w'] as int;
    a.trayH = tj['h'] as int;
    a.cells = [
      for (final c in tj['cells'] as List)
        TrayCell(((c as Map)['x'] as num).toDouble(), (c['y'] as num).toDouble(), (c['ppm'] as num).toDouble(), (c['cell'] as num).toDouble()),
    ];
    futures.add(_img('assets/game/tray.png').then((i) => a.tray = i));
    await Future.wait(futures);
    _one = a;
    return a;
  }

  Future<void> loadTheme(String id) async {
    if (backs.containsKey(id)) return;
    final r = await Future.wait([_img('assets/game/fridge_$id.jpg'), _img('assets/game/front_$id.png')]);
    backs[id] = r[0];
    fronts[id] = r[1];
  }

  SpriteInfo sprite(String key, double pitch) {
    final m = sprites[key]!;
    var best = pitches.first;
    for (final p in pitches) {
      if (p > 40) continue; // the steep one is for the tray
      if ((p - pitch).abs() < (best - pitch).abs()) best = p;
    }
    return m[best]!;
  }

  SpriteInfo traySprite(String key) => sprites[key]![pitches.last]!;
}
