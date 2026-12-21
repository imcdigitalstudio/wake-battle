import 'dart:math';

/// The way a rocket's nose points. A tapped rocket flies out this way.
enum Dir { up, right, down, left }

extension DirX on Dir {
  int get dr => this == Dir.up ? -1 : (this == Dir.down ? 1 : 0);
  int get dc => this == Dir.left ? -1 : (this == Dir.right ? 1 : 0);

  /// Turn angle for a picture that points up.
  double get angle => index * pi / 2;
}

class Rocket {
  final int id;
  final int r;
  final int c;
  final Dir dir;
  final int color;
  const Rocket(this.id, this.r, this.c, this.dir, this.color);
}

class Level {
  final int number;
  final int rows;
  final int cols;
  final List<Rocket> rockets;
  const Level(this.number, this.rows, this.cols, this.rockets);
}

/// How many levels the game has today. Levels are made from their number,
/// so every phone gets the same level 37.
const int levelCount = 500;

const int colorCount = 6;

class LevelShape {
  final int rows, cols, minCount, maxCount;
  final double blockBias;
  const LevelShape(this.rows, this.cols, this.minCount, this.maxCount, this.blockBias);
}

LevelShape shapeFor(int n) {
  // Taller than wide, to fit a phone held upright.
  if (n <= 1) return const LevelShape(3, 3, 3, 3, 0);
  if (n <= 3) return const LevelShape(3, 3, 4, 5, 0.2);
  if (n <= 8) return const LevelShape(4, 4, 6, 9, 0.4);
  if (n <= 20) return const LevelShape(5, 4, 10, 14, 0.5);
  if (n <= 45) return const LevelShape(6, 5, 14, 20, 0.6);
  if (n <= 90) return const LevelShape(7, 5, 20, 27, 0.7);
  if (n <= 170) return const LevelShape(8, 6, 27, 37, 0.75);
  if (n <= 300) return const LevelShape(9, 7, 36, 48, 0.8);
  return const LevelShape(10, 7, 46, 60, 0.85);
}

/// True when nothing stands between (r,c) and the edge, going [d].
bool pathClear(List<List<int>> grid, int rows, int cols, int r, int c, Dir d) {
  var y = r + d.dr, x = c + d.dc;
  while (y >= 0 && y < rows && x >= 0 && x < cols) {
    if (grid[y][x] >= 0) return false;
    y += d.dr;
    x += d.dc;
  }
  return true;
}

/// Makes level [n]. Rockets are placed one by one, and each new rocket must
/// have a clear way out past the rockets already there. So removing them in
/// the opposite order always works: every level can be solved.
Level makeLevel(int n) {
  final s = shapeFor(n);
  Level? best;
  for (var attempt = 0; attempt < 40; attempt++) {
    final rnd = Random(n * 7919 + 104729 * attempt + 17);
    final target = s.minCount + rnd.nextInt(s.maxCount - s.minCount + 1);
    final grid = List.generate(s.rows, (_) => List.filled(s.cols, -1));
    final dirs = <int, Dir>{};
    final placed = <List<int>>[];
    final bad = <int>{};
    var fails = 0;
    while (placed.length < target && fails < 400) {
      // Pick a cell. With blockBias, prefer cells that stand in the way of
      // rockets already placed: that makes the order matter.
      final empties = <List<int>>[];
      for (var r = 0; r < s.rows; r++) {
        for (var c = 0; c < s.cols; c++) {
          if (grid[r][c] < 0 && !bad.contains(r * 100 + c)) empties.add([r, c]);
        }
      }
      if (empties.isEmpty) break;
      List<int> cell;
      if (rnd.nextDouble() < s.blockBias && placed.isNotEmpty) {
        var bestScore = -1;
        final pool = <List<int>>[];
        for (final e in empties) {
          var score = 0;
          for (final p in placed) {
            final d = dirs[p[0] * 100 + p[1]]!;
            var y = p[0] + d.dr, x = p[1] + d.dc;
            while (y >= 0 && y < s.rows && x >= 0 && x < s.cols) {
              if (y == e[0] && x == e[1]) {
                score++;
                break;
              }
              y += d.dr;
              x += d.dc;
            }
          }
          if (score > bestScore) {
            bestScore = score;
            pool
              ..clear()
              ..add(e);
          } else if (score == bestScore) {
            pool.add(e);
          }
        }
        cell = pool[rnd.nextInt(pool.length)];
      } else {
        cell = empties[rnd.nextInt(empties.length)];
      }
      final order = Dir.values.toList()..shuffle(rnd);
      Dir? chosen;
      for (final d in order) {
        if (pathClear(grid, s.rows, s.cols, cell[0], cell[1], d)) {
          chosen = d;
          break;
        }
      }
      if (chosen == null) {
        fails++;
        bad.add(cell[0] * 100 + cell[1]);
        continue;
      }
      grid[cell[0]][cell[1]] = placed.length;
      dirs[cell[0] * 100 + cell[1]] = chosen;
      placed.add(cell);
    }
    final rockets = <Rocket>[];
    for (var i = 0; i < placed.length; i++) {
      final p = placed[i];
      rockets.add(Rocket(i, p[0], p[1], dirs[p[0] * 100 + p[1]]!, rnd.nextInt(colorCount)));
    }
    final level = Level(n, s.rows, s.cols, rockets);
    if (best == null || rockets.length > best.rockets.length) best = level;
    if (rockets.length >= target && freeCount(level.rows, level.cols, rockets) <= max(2, rockets.length ~/ 3)) {
      return level;
    }
  }
  return best!;
}

List<List<int>> gridOf(int rows, int cols, Iterable<Rocket> rockets) {
  final g = List.generate(rows, (_) => List.filled(cols, -1));
  for (final r in rockets) {
    g[r.r][r.c] = r.id;
  }
  return g;
}

bool canFly(int rows, int cols, Iterable<Rocket> rockets, Rocket r) =>
    pathClear(gridOf(rows, cols, rockets), rows, cols, r.r, r.c, r.dir);

int freeCount(int rows, int cols, List<Rocket> rockets) {
  final g = gridOf(rows, cols, rockets);
  return rockets.where((r) => pathClear(g, rows, cols, r.r, r.c, r.dir)).length;
}

/// The first rocket that hits something on the way out, or null.
Rocket? blockerOf(int rows, int cols, Iterable<Rocket> rockets, Rocket r) {
  final byPos = {for (final x in rockets) x.r * 100 + x.c: x};
  var y = r.r + r.dir.dr, x = r.c + r.dir.dc;
  while (y >= 0 && y < rows && x >= 0 && x < cols) {
    final hit = byPos[y * 100 + x];
    if (hit != null) return hit;
    y += r.dir.dr;
    x += r.dir.dc;
  }
  return null;
}

/// Removing a free rocket never blocks another, so taking any free rocket
/// each step solves a level whenever it can be solved.
List<Rocket>? solve(int rows, int cols, List<Rocket> rockets) {
  final left = rockets.toList();
  final order = <Rocket>[];
  while (left.isNotEmpty) {
    final g = gridOf(rows, cols, left);
    final i = left.indexWhere((r) => pathClear(g, rows, cols, r.r, r.c, r.dir));
    if (i < 0) return null;
    order.add(left.removeAt(i));
  }
  return order;
}

/// New directions for the rockets that are left, still solvable.
List<Rocket> shuffleDirs(int rows, int cols, List<Rocket> rockets, Random rnd) {
  for (var attempt = 0; attempt < 60; attempt++) {
    final cells = rockets.toList()..shuffle(rnd);
    final grid = List.generate(rows, (_) => List.filled(cols, -1));
    final out = <Rocket>[];
    var ok = true;
    for (final r in cells) {
      final order = Dir.values.toList()..shuffle(rnd);
      Dir? chosen;
      for (final d in order) {
        if (pathClear(grid, rows, cols, r.r, r.c, d)) {
          chosen = d;
          break;
        }
      }
      if (chosen == null) {
        ok = false;
        break;
      }
      grid[r.r][r.c] = r.id;
      out.add(Rocket(r.id, r.r, r.c, chosen, r.color));
    }
    if (ok) {
      out.sort((a, b) => a.id.compareTo(b.id));
      return out;
    }
  }
  return rockets;
}
