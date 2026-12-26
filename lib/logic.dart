import 'dart:math';

/// One spot on a shelf, as baked from the 3D scene.
/// x and y are 0..1 of the fridge picture; ppm is picture pixels per metre there.
class SlotSpot {
  const SlotSpot(this.x, this.y, this.ppm, this.d, this.pitch);
  final double x, y, ppm, d, pitch;
  factory SlotSpot.fromJson(Map<String, dynamic> j) =>
      SlotSpot((j['x'] as num).toDouble(), (j['y'] as num).toDouble(), (j['ppm'] as num).toDouble(), (j['d'] as num).toDouble(), (j['pitch'] as num).toDouble());
}

/// A shelf area that holds one kind of food (a box, a shelf half, a door shelf).
class ZoneSpec {
  const ZoneSpec(this.id, this.cls, this.scale, this.slots);
  final String id;
  final String cls;
  final double scale;
  final List<SlotSpot> slots;
  bool get decor => id.startsWith('door_');
  factory ZoneSpec.fromJson(Map<String, dynamic> j) => ZoneSpec(
    j['id'] as String,
    j['class'] as String,
    (j['scale'] as num).toDouble(),
    [for (final s in j['slots'] as List) SlotSpot.fromJson(s as Map<String, dynamic>)],
  );
}

class Layout {
  const Layout(this.w, this.h, this.zones, this.classes);
  final int w, h;
  final List<ZoneSpec> zones;
  final Map<String, List<String>> classes;
  factory Layout.fromJson(Map<String, dynamic> j) => Layout(
    j['w'] as int,
    j['h'] as int,
    [for (final z in j['zones'] as List) ZoneSpec.fromJson(z as Map<String, dynamic>)],
    {for (final e in (j['classes'] as Map<String, dynamic>).entries) e.key: [for (final f in e.value as List) f as String]},
  );
}

/// The order levels use the shelf areas: cans first, then the rest.
const zoneOrder = ['cans_l', 'cans_r', 'cartons_l', 'cartons_r', 'shelf0', 'cups', 'top_l', 'top_r', 'bin_l', 'bin_r', 'eggs'];

/// One level: what each shelf area holds, which spots start full,
/// and the foods that come on the tray, in order.
class Level {
  Level(this.number, this.food, this.filled, this.active, this.queue);
  final int number;
  final List<String> food; // food key per zone
  final List<List<bool>> filled; // per zone, per spot
  final List<int> active; // zones the player fills
  final List<String> queue; // tray foods, in the order they come

  int get total => queue.length;

  /// The next empty spot of a zone. Spots fill back row first, bottom layer first.
  int? nextFree(int zone) {
    final f = filled[zone];
    for (var i = 0; i < f.length; i++) {
      if (!f[i]) return i;
    }
    return null;
  }

  bool needs(int zone, String key) => active.contains(zone) && food[zone] == key && nextFree(zone) != null;

  /// The zone that takes this food, if any spot is still empty.
  int? zoneFor(String key) {
    for (final z in active) {
      if (needs(z, key)) return z;
    }
    return null;
  }

  bool get done => active.every((z) => nextFree(z) == null);

  /// Seconds for 3 stars.
  double get parSeconds => total * 1.6 + 6;
  int stars(double seconds) => seconds <= parSeconds ? 3 : (seconds <= parSeconds * 2 ? 2 : 1);
}

int activeCount(int n) {
  if (n <= 2) return 1;
  if (n <= 5) return 2;
  if (n <= 9) return 3;
  if (n <= 14) return 4;
  return min(7, 4 + (n - 14) ~/ 8 + 1);
}

Level buildLevel(Layout layout, int n) {
  final rnd = Random(n * 7919 + 13);
  final zones = layout.zones;
  final ids = [for (final z in zones) z.id];
  final food = <String>[];
  for (final z in zones) {
    final opts = layout.classes[z.cls]!;
    food.add(opts[rnd.nextInt(opts.length)]);
  }
  // pick the zones to fill: a sliding window over zoneOrder so each level feels new
  final pool = [for (final id in zoneOrder) if (ids.contains(id)) ids.indexOf(id)];
  final count = min(activeCount(n), pool.length);
  final start = n <= 2 ? 0 : rnd.nextInt(pool.length);
  final active = <int>[for (var i = 0; i < count; i++) pool[(start + i) % pool.length]];
  // areas of the same kind get different foods, so the player has to sort
  final byClass = <String, List<int>>{};
  for (final a in active) {
    byClass.putIfAbsent(zones[a].cls, () => []).add(a);
  }
  for (final e in byClass.entries) {
    final opts = List.of(layout.classes[e.key]!)..shuffle(rnd);
    for (var i = 0; i < e.value.length; i++) {
      food[e.value[i]] = opts[i % opts.length];
    }
  }
  final filled = [for (final z in zones) List<bool>.filled(z.slots.length, true)];
  final queue = <String>[];
  for (final a in active) {
    final len = zones[a].slots.length;
    final e = min(len, 4 + n ~/ 2);
    for (var i = len - e; i < len; i++) {
      filled[a][i] = false;
      queue.add(food[a]);
    }
  }
  queue.shuffle(rnd);
  return Level(n, food, filled, active, queue);
}
