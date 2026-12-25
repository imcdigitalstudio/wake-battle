import 'dart:math';

import 'catalog.dart';

/// 10 world units = 1 metre.
const double unitsPerMetre = 10;
const double gravity = 640;
const double baseRadius = 22;

/// The stats a run starts with, from the upgrade levels.
class BallStats {
  const BallStats({required this.launch, required this.radius, required this.maxRadius, required this.grow, required this.boost, required this.coinValue});
  final double launch; // launch speed, units per second
  final double radius; // start size
  final double maxRadius;
  final double grow; // how fast snow sticks
  final double boost; // seconds of boost
  final double coinValue; // coin multiplier

  factory BallStats.fromLevels(Map<String, int> lv, {bool doubler = false}) {
    int l(String id) => lv[id] ?? 0;
    final r = baseRadius * (1 + 0.035 * l('size'));
    return BallStats(
      launch: 330 + 26.0 * l('launch'),
      radius: r,
      maxRadius: r * (1.7 + 0.03 * l('grow')),
      grow: 0.010 * (1 + 0.09 * l('grow')),
      boost: 0.9 + 0.22 * l('boost'),
      coinValue: (1 + 0.12 * l('coins')) * (doubler ? 2 : 1),
    );
  }
}

/// A thing on the slope the ball can smash.
class ObstacleKind {
  const ObstacleKind(this.id, this.image, this.strength, this.w, this.h, this.reward, this.sound, this.chip);
  final String id;
  final String image;
  final double strength;
  final double w;
  final double h;
  final int reward;
  final String sound;
  final int chip; // colour of the flying pieces
}

const kinds = [
  ObstacleKind('crate', 'assets/items/package.png', 1.0, 40, 40, 3, 'wood', 0xFFC98A4B),
  ObstacleKind('ice', 'assets/items/ice.png', 1.8, 44, 44, 5, 'ice', 0xFF9EE6FF),
  ObstacleKind('log', 'assets/items/wood.png', 3.0, 52, 52, 8, 'wood', 0xFF8A5A33),
  ObstacleKind('brick', 'assets/items/brick.png', 5.0, 56, 56, 12, 'stone', 0xFFE0703A),
  ObstacleKind('rock', 'assets/items/rock.png', 8.0, 68, 62, 20, 'stone', 0xFFB8BCC6),
];

class Obstacle {
  Obstacle(this.kind, this.x, this.scale);
  final ObstacleKind kind;
  final double x;
  final double scale;
  double damage = 0;
  bool broken = false;
  double get w => kind.w * scale;
  double get h => kind.h * scale;
  double get strength => kind.strength * scale * scale;
}

class Pickup {
  Pickup(this.x, this.y, this.gem);
  final double x;
  final double y;
  final bool gem;
  bool taken = false;
}

/// One jump ramp. The ground rises to a lip and then drops back.
class Ramp {
  const Ramp(this.x, this.width, this.height);
  final double x;
  final double width;
  final double height;
}

/// The ground for one world. y grows downwards, like the screen.
class Terrain {
  Terrain(this.world, {int seed = 0}) {
    final rnd = Random(world.number * 7919 + seed);
    p1 = rnd.nextDouble() * 6.28;
    p2 = rnd.nextDouble() * 6.28;
    p3 = rnd.nextDouble() * 6.28;
    final end = (world.goal + 400) * unitsPerMetre;
    var x = 1600.0 + rnd.nextDouble() * 400;
    while (x < end) {
      ramps.add(Ramp(x, 150 + rnd.nextDouble() * 70, 46 + rnd.nextDouble() * 34 + world.number * 3));
      x += 1300 + rnd.nextDouble() * 1500;
    }
    amp = 1 + (world.number - 1) * 0.04;
  }

  final World world;
  final ramps = <Ramp>[];
  late final double p1, p2, p3;
  late final double amp;

  /// The launch hill: a steep drop at the start.
  static const double startDrop = 520;
  static const double startLen = 760;

  double _base(double x) {
    if (x < 0) return 0;
    if (x < startLen) {
      final t = x / startLen;
      // smooth steep drop, flat at the very top and gentler at the bottom
      return startDrop * (t * t * (3 - 2 * t));
    }
    final u = x - startLen;
    // gentle rolling hills that rise and fall
    final fade = min(1.0, u / 600);
    return startDrop +
        u * 0.035 +
        fade * amp * (70 * sin(u / 260 + p1) + 120 * sin(u / 620 + p2) + 22 * sin(u / 95 + p3) - 70 * sin(p1) - 120 * sin(p2) - 22 * sin(p3));
  }

  double _ramp(double x) {
    for (final r in ramps) {
      if (x >= r.x && x < r.x + r.width) {
        final t = (x - r.x) / r.width;
        return -r.height * t * t;
      }
      if (x < r.x) break;
    }
    return 0;
  }

  double height(double x) => _base(x) + _ramp(x);

  /// Slope of the plain ground (no ramps), for tangents.
  double slope(double x) {
    const e = 2.0;
    return (height(x + e) - height(x - e)) / (2 * e);
  }

  bool onRampLip(double x) {
    for (final r in ramps) {
      if ((x - (r.x + r.width)).abs() < 6) return true;
    }
    return false;
  }
}

/// Events the screen turns into sounds and shakes.
enum RunEvent { smash, bump, coin, gem, land, finish, boostStart }

class RunEventData {
  RunEventData(this.type, {this.x = 0, this.y = 0, this.kind, this.power = 0});
  final RunEvent type;
  final double x;
  final double y;
  final ObstacleKind? kind;
  final double power;
}

/// One roll down the hill. Pure maths, so it can run in tests.
class RunSim {
  RunSim(this.world, this.stats, {int seed = 0}) : terrain = Terrain(world, seed: seed) {
    r = stats.radius;
    x = 40;
    y = terrain.height(x) - r;
    final rnd = Random(world.number * 131 + seed * 17 + 3);
    _place(rnd);
  }

  final World world;
  final BallStats stats;
  final Terrain terrain;
  final obstacles = <Obstacle>[];
  final pickups = <Pickup>[];
  final events = <RunEventData>[];

  double x = 0, y = 0, vx = 0, vy = 0, r = 0;
  double angle = 0;
  bool launched = false;
  bool grounded = true;
  bool over = false;
  bool finished = false;
  bool boosting = false;
  double boostLeft = 0;
  double slowTime = 0;
  double airTime = 0;
  double time = 0;
  int bumps = 0;
  int smashed = 0;
  int coinsPicked = 0;
  int smashCoins = 0;
  double bestAir = 0;

  double maxX = 0;
  double sinceBest = 0;
  double get metres => max(0, maxX / unitsPerMetre);
  double get speed => sqrt(vx * vx + vy * vy);
  double get goalX => world.goal * unitsPerMetre;

  void _place(Random rnd) {
    final end = (world.goal + 380) * unitsPerMetre;
    // obstacles: stronger ones further on and in later worlds
    var ox = 1100.0;
    while (ox < end) {
      final far = ox / end;
      final level = (world.number - 1) * 0.35 + far * 2.4;
      final pick = (level + rnd.nextDouble() * 1.8 - 0.5).clamp(0, kinds.length - 1).floor();
      final kind = kinds[pick];
      final inRamp = terrain.ramps.any((r) => ox > r.x - 120 && ox < r.x + r.width + 260);
      if (!inRamp) {
        final scale = 0.9 + rnd.nextDouble() * 0.35;
        obstacles.add(Obstacle(kind, ox, scale));
        // sometimes a little group of crates
        if (kind.id == 'crate' && rnd.nextDouble() < 0.4) {
          obstacles.add(Obstacle(kind, ox + 44 * scale, scale));
        }
      }
      ox += 260 + rnd.nextDouble() * 420 - min(120, world.number * 12.0);
    }
    // coins in short arcs above the ground, and a rare gem
    var cx = 900.0;
    while (cx < end) {
      final n = 4 + rnd.nextInt(4);
      final lift = 40 + rnd.nextDouble() * 70;
      for (var i = 0; i < n; i++) {
        final px = cx + i * 34;
        final arc = sin(i / (n - 1) * pi) * 36;
        pickups.add(Pickup(px, terrain.height(px) - lift - arc, false));
      }
      if (rnd.nextDouble() < 0.18) {
        final gx = cx + n * 34 + 80;
        pickups.add(Pickup(gx, terrain.height(gx) - 150, true));
      }
      cx += 480 + rnd.nextDouble() * 520;
    }
  }

  void launch(double factor) {
    launched = true;
    final s = terrain.slope(x);
    final l = sqrt(1 + s * s);
    final v = stats.launch * factor;
    vx = v / l;
    vy = v * s / l;
    boostLeft = stats.boost;
  }

  /// Moves the run on by [dt] seconds, in small steps.
  void step(double dt) {
    if (!launched || over) return;
    const h = 1 / 240;
    var left = dt;
    while (left > 1e-9 && !over) {
      final d = min(h, left);
      _tick(d);
      left -= d;
    }
  }

  void _tick(double dt) {
    time += dt;
    // boost pushes along the way the ball is going
    if (boosting && boostLeft > 0) {
      final sp = max(speed, 1);
      vx += vx / sp * 520 * dt;
      vy += vy / sp * 520 * dt * (grounded ? 1 : 0.3);
      boostLeft = max(0, boostLeft - dt);
    }
    vy += gravity * dt;
    // air drag; a bigger ball keeps its speed better
    final sp = speed;
    final drag = 0.00022 * (stats.radius / r) * sp * dt;
    vx -= vx * drag;
    vy -= vy * drag;

    x += vx * dt;
    y += vy * dt;

    final g = terrain.height(x);
    final s = terrain.slope(x);
    final l = sqrt(1 + s * s);
    final nx = s / l, ny = -1 / l; // up normal
    final dist = (g - y) / l; // centre to ground, along the normal
    final wasAir = !grounded;
    if (dist <= r + 0.5) {
      // on the ground: push out and remove speed into the ground
      final push = r - dist;
      x += nx * push;
      y += ny * push;
      final vn = vx * nx + vy * ny;
      if (vn < 0) {
        final bounce = vn < -420 ? 0.18 : 0.0;
        vx -= nx * vn * (1 + bounce);
        vy -= ny * vn * (1 + bounce);
        if (wasAir && airTime > 0.35) {
          events.add(RunEventData(RunEvent.land, x: x, y: y + r, power: -vn));
        }
      }
      grounded = true;
      if (airTime > bestAir) bestAir = airTime;
      airTime = 0;
      // rolling friction along the slope
      final tx = 1 / l, ty = s / l;
      final vt = vx * tx + vy * ty;
      final mu = (world.icy ? 0.045 : 0.085) * sqrt(stats.radius / r);
      final f = mu * gravity * dt;
      final nvt = vt.abs() <= f ? 0.0 : vt - f * vt.sign;
      vx += (nvt - vt) * tx;
      vy += (nvt - vt) * ty;
      // snow sticks while rolling
      if (r < stats.maxRadius) {
        final room = 1 - (r - stats.radius) / (stats.maxRadius - stats.radius);
        r = min(stats.maxRadius, r + stats.grow * nvt.abs() * dt * (0.35 + 0.65 * room));
      }
    } else {
      grounded = false;
      airTime += dt;
    }
    angle += (vx * dt) / r;

    _hitObstacles();
    _takePickups();

    if (!finished && x >= goalX) {
      finished = true;
      events.add(RunEventData(RunEvent.finish, x: x, y: y));
    }
    if (x > maxX + 0.5) {
      maxX = x;
      sinceBest = 0;
    } else {
      sinceBest += dt;
    }
    if (x < r) {
      x = r;
      vx = vx.abs() * 0.3;
    }
    // the run ends when the ball has stopped for a moment
    if (speed < 18 && grounded) {
      slowTime += dt;
    } else {
      slowTime = 0;
    }
    if (slowTime > 0.8 || sinceBest > 2.5 || bumps >= 4 || time > 240 || (finished && x > goalX + 300)) {
      over = true;
    }
  }

  /// How hard the ball hits: bigger and faster is stronger.
  double get power {
    final k = r / baseRadius;
    return k * k * (max(0, vx) / 380);
  }

  void _hitObstacles() {
    for (final o in obstacles) {
      if (o.broken) continue;
      if (o.x - o.w / 2 > x + r) break; // sorted by x
      final left = o.x - o.w / 2;
      if (x + r < left || x - r > o.x + o.w / 2) continue;
      final top = terrain.height(o.x) - o.h;
      if (y + r * 0.6 < top) continue; // flew over it
      if (vx <= 0) continue;
      final p = power;
      if (p + o.damage >= o.strength) {
        o.broken = true;
        smashed++;
        final cut = (0.22 * o.strength / max(p, 0.01)).clamp(0.04, 0.55);
        vx *= 1 - cut;
        vy *= 1 - cut * 0.5;
        smashCoins += o.kind.reward;
        events.add(RunEventData(RunEvent.smash, x: o.x, y: top + o.h / 2, kind: o.kind, power: p));
      } else {
        o.damage += p * 0.8;
        bumps++;
        x = left - r - 1;
        vx = -max(60.0, vx * 0.22);
        r = max(stats.radius, r * 0.92);
        events.add(RunEventData(RunEvent.bump, x: left, y: top + o.h / 2, kind: o.kind, power: p));
      }
    }
  }

  void _takePickups() {
    for (final p in pickups) {
      if (p.taken) continue;
      if (p.x > x + r + 30) break;
      final dx = p.x - x, dy = p.y - y;
      final reach = r + 18;
      if (dx * dx + dy * dy < reach * reach) {
        p.taken = true;
        coinsPicked += p.gem ? 25 : 1;
        events.add(RunEventData(p.gem ? RunEvent.gem : RunEvent.coin, x: p.x, y: p.y));
      }
    }
  }

  /// Coins this run earned, before any ad bonus.
  int get coinsEarned {
    final base = metres * 0.6 + smashCoins + coinsPicked * 2 + (finished ? Coins.worldBonus * world.number : 0);
    return (base * stats.coinValue).round();
  }
}
