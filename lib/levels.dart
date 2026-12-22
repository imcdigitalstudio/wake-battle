import 'dart:math';
import 'dart:collection';

/// How many layers fit in one cup.
const int cupSize = 4;

/// Number of levels in the game.
const int levelCount = 1000;

/// Levels per world. Each world has its own café background.
const int levelsPerWorld = 100;

/// A small random number maker that gives the same numbers on every phone,
/// so level 57 is always the same level 57.
class Rng {
  Rng(int seed) : _s = (seed ^ 0x9E3779B9) & 0xFFFFFFFF {
    for (var i = 0; i < 4; i++) {
      next();
    }
  }
  int _s;

  /// mulberry32
  int next() {
    _s = (_s + 0x6D2B79F5) & 0xFFFFFFFF;
    var t = _s;
    t = _imul(t ^ (t >> 15), t | 1);
    t ^= (t + _imul(t ^ (t >> 7), t | 61)) & 0xFFFFFFFF;
    return (t ^ (t >> 14)) & 0xFFFFFFFF;
  }

  static int _imul(int a, int b) => (a * b) & 0xFFFFFFFF;

  int nextInt(int max) => next() % max;
  double nextDouble() => next() / 4294967296.0;

  void shuffle<T>(List<T> list) {
    for (var i = list.length - 1; i > 0; i--) {
      final j = nextInt(i + 1);
      final t = list[i];
      list[i] = list[j];
      list[j] = t;
    }
  }
}

/// A special cup at the start of a level.
/// Frozen: opens after [needs] cups are served.
/// Locked: opens when the drink [key] is served.
class Special {
  const Special.frozen(this.needs) : key = -1;
  const Special.locked(this.key) : needs = 0;
  final int needs;
  final int key;
  bool get frozen => key < 0;
}

/// One level as it starts.
class Level {
  Level({required this.number, required this.cups, required this.hidden, required this.special, required this.colors, required this.solution});
  final int number;

  /// Drinks in each cup, bottom first. Drink numbers are 0..8.
  final List<List<int>> cups;

  /// How many layers at the bottom of each cup start hidden.
  final List<int> hidden;

  /// Special cups by cup index.
  final Map<int, Special> special;
  final int colors;

  /// Number of moves in the solution the computer found.
  final int solution;

  bool get hasHidden => hidden.any((h) => h > 0);
  bool get hasFrozen => special.values.any((s) => s.frozen);
  bool get hasLocked => special.values.any((s) => !s.frozen);
}

/// What a level number asks for.
class Recipe {
  const Recipe(this.colors, this.empties, {this.hidden = 0, this.frozen = 0, this.locked = false, this.minMoves = 0});
  final int colors;
  final int empties;
  final double hidden; // share of full cups that hide their lower layers
  final int frozen; // 0 = none, else serves needed
  final bool locked;
  final int minMoves;
}

/// Every 10th level from 20 is a hard level, worth double coins.
bool isHardLevel(int n) => n >= 20 && n % 10 == 0;

Recipe recipeFor(int n) {
  if (n == 1) return const Recipe(2, 1);
  if (n == 2) return const Recipe(3, 2);
  int colors;
  if (n <= 6) {
    colors = 4;
  } else if (n <= 15) {
    colors = 5;
  } else if (n <= 30) {
    colors = 6;
  } else if (n <= 60) {
    colors = 7;
  } else if (n <= 120) {
    colors = 8;
  } else {
    colors = 9;
  }
  // Every 10th level is a little easier, so players get a breather.
  if (n > 20 && n % 10 == 5) colors = (colors - 1).clamp(4, 9);
  double hidden = 0;
  if (n >= 12 && n % 3 == 0) hidden = 0.5;
  if (n >= 150 && n % 2 == 0) hidden = 0.6;
  if (n >= 400 && n % 3 != 1) hidden = 0.75;
  var frozen = 0;
  if (n == 25 || (n > 25 && n % 4 == 1)) frozen = n >= 200 ? 2 : 1;
  final locked = n == 40 || (n > 40 && n % 5 == 3);
  var minMoves = n < 10 ? 0 : (n < 60 ? colors + 2 : colors * 2);
  if (isHardLevel(n)) {
    // One more drink, more mystery layers and a longer solution.
    colors = (colors + 1).clamp(4, 9);
    if (n >= 50) hidden = max(hidden, 0.5);
    minMoves = colors * 2 + 2;
  }
  return Recipe(colors, 2, hidden: hidden, frozen: frozen, locked: locked, minMoves: minMoves);
}

Level buildLevel(int n) => _build(n, recipeFor(n), n * 7919 + 13);

/// The daily puzzle: the same for everyone on that day.
Level dailyLevel(DateTime day) {
  final seed = day.year * 10000 + day.month * 100 + day.day;
  final r = Rng(seed);
  final colors = 7 + r.nextInt(3);
  return _build(0, Recipe(colors, 2, hidden: 0.5, frozen: r.nextInt(2), locked: r.nextInt(2) == 1, minMoves: colors * 2), seed * 31 + 7);
}

Level _build(int n, Recipe rc, int seed) {
  for (var attempt = 0; attempt < 400; attempt++) {
    final r = Rng(seed + attempt * 104729);
    final pool = <int>[
      for (var c = 0; c < rc.colors; c++)
        for (var k = 0; k < cupSize; k++) c,
    ];
    // Pick which drinks this level uses, so the colors change between levels.
    final drinkOrder = List<int>.generate(9, (i) => i);
    r.shuffle(drinkOrder);
    r.shuffle(pool);
    final cups = <List<int>>[
      for (var i = 0; i < rc.colors; i++) [for (var k = 0; k < cupSize; k++) drinkOrder[pool[i * cupSize + k]]],
      for (var i = 0; i < rc.empties; i++) <int>[],
    ];
    // No cup may start already served, and the top of each cup must differ from the one below it
    // in at least half the cups, so the board looks mixed.
    if (cups.any((c) => c.length == cupSize && c.every((x) => x == c.first))) continue;
    final special = <int, Special>{};
    final full = [for (var i = 0; i < rc.colors; i++) i];
    r.shuffle(full);
    var fi = 0;
    if (rc.frozen > 0) special[full[fi++]] = Special.frozen(rc.frozen);
    if (rc.locked) {
      final cupIndex = full[fi++];
      // The key drink must not be inside the locked cup.
      final inside = cups[cupIndex].toSet();
      final keys = [
        for (var c in drinkOrder.take(rc.colors))
          if (!inside.contains(c)) c,
      ];
      if (keys.isEmpty) continue;
      special[cupIndex] = Special.locked(keys[r.nextInt(keys.length)]);
    }
    final hidden = List<int>.filled(cups.length, 0);
    if (rc.hidden > 0) {
      for (var i = 0; i < rc.colors; i++) {
        if (r.nextDouble() < rc.hidden) hidden[i] = cupSize - 1;
      }
    }
    final start = Board.start(cups, special);
    final sol = solve(start, nodeLimit: 120000);
    if (sol == null) continue;
    if (sol.length < rc.minMoves) continue;
    return Level(number: n, cups: cups, hidden: hidden, special: special, colors: rc.colors, solution: sol.length);
  }
  throw StateError('no level for $n');
}

/// A move: pour from cup [from] into cup [to].
class Move {
  const Move(this.from, this.to);
  final int from, to;
  @override
  String toString() => '$from>$to';
}

/// The cups during play. Cups keep their index for the whole level.
class Board {
  Board(this.cups, this.special, this.served);

  factory Board.start(List<List<int>> cups, Map<int, Special> special) => Board([for (final c in cups) List<int>.of(c)], Map.of(special), <int>{});

  final List<List<int>> cups;

  /// Special cups that are still closed.
  final Map<int, Special> special;

  /// Drinks that have been served (a full cup of one drink).
  final Set<int> served;

  Board copy() => Board([for (final c in cups) List<int>.of(c)], Map.of(special), Set.of(served));

  bool isServedCup(int i) => cups[i].length == cupSize && cups[i].every((x) => x == cups[i].first);

  bool isOpen(int i) {
    final s = special[i];
    if (s == null) return true;
    return s.frozen ? served.length >= s.needs : served.contains(s.key);
  }

  bool get won {
    for (var i = 0; i < cups.length; i++) {
      if (cups[i].isNotEmpty && !isServedCup(i)) return false;
    }
    return true;
  }

  /// How many layers of the top drink would pour from [from] into [to] (0 = can't).
  int pourAmount(int from, int to) {
    if (from == to) return 0;
    if (!isOpen(from) || !isOpen(to)) return 0;
    final a = cups[from], b = cups[to];
    if (a.isEmpty || isServedCup(from)) return 0;
    if (b.length >= cupSize) return 0;
    final top = a.last;
    if (b.isNotEmpty && b.last != top) return 0;
    var run = 0;
    for (var k = a.length - 1; k >= 0 && a[k] == top; k--) {
      run++;
    }
    final space = cupSize - b.length;
    return run < space ? run : space;
  }

  /// Pours and returns the drinks that became served by this pour.
  List<int> pour(int from, int to) {
    final n = pourAmount(from, to);
    final top = cups[from].last;
    for (var k = 0; k < n; k++) {
      cups[from].removeLast();
      cups[to].add(top);
    }
    final newly = <int>[];
    if (isServedCup(to) && !served.contains(top)) {
      served.add(top);
      newly.add(top);
    }
    // Opened special cups stop being special.
    special.removeWhere((i, _) => isOpen(i));
    return newly;
  }

  List<Move> moves() {
    final out = <Move>[];
    for (var i = 0; i < cups.length; i++) {
      if (cups[i].isEmpty || isServedCup(i) || !isOpen(i)) continue;
      final a = cups[i];
      final top = a.last;
      final uniform = a.every((x) => x == top);
      var emptyTried = false;
      for (var j = 0; j < cups.length; j++) {
        if (pourAmount(i, j) == 0) continue;
        if (cups[j].isEmpty) {
          // Moving a cup of one drink into an empty cup changes nothing.
          if (uniform) continue;
          // All empty cups are the same, so try only one.
          if (emptyTried) continue;
          emptyTried = true;
        }
        out.add(Move(i, j));
      }
    }
    return out;
  }

  String key() {
    final parts = <String>[];
    final fixed = <String>[];
    for (var i = 0; i < cups.length; i++) {
      final s = cups[i].join(',');
      if (special.containsKey(i)) {
        fixed.add('$i:$s');
      } else {
        parts.add(s);
      }
    }
    parts.sort();
    return '${parts.join('|')}#${fixed.join('|')}#${(served.toList()..sort()).join(',')}';
  }
}

/// Finds a way to finish the board, or null if there is none
/// (or it takes too long to find).
List<Move>? solve(Board start, {int nodeLimit = 60000}) {
  if (start.won) return const [];
  final seen = HashSet<String>();
  var nodes = 0;
  final path = <Move>[];
  bool dfs(Board b) {
    if (b.won) return true;
    if (++nodes > nodeLimit) return false;
    if (!seen.add(b.key())) return false;
    final ms = b.moves();
    // Good moves first: ones that finish a cup, then pours onto the same drink.
    int score(Move m) {
      final to = b.cups[m.to];
      final amount = b.pourAmount(m.from, m.to);
      if (to.length + amount == cupSize && to.every((x) => x == b.cups[m.from].last)) return 0;
      if (to.isNotEmpty) return 1;
      return 2;
    }

    ms.sort((x, y) => score(x).compareTo(score(y)));
    for (final m in ms) {
      final nb = b.copy()..pour(m.from, m.to);
      path.add(m);
      if (dfs(nb)) return true;
      path.removeLast();
      if (nodes > nodeLimit) return false;
    }
    return false;
  }

  return dfs(start.copy()) ? List.of(path) : null;
}
