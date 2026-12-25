import 'dart:math';

/// All the foods. Each is a picture in assets/items.
const foods = [
  'red_apple', 'tangerine', 'banana', 'grapes', 'strawberry', 'lemon', 'watermelon', 'green_apple', 'cherries', 'pear', 'peach', 'kiwi_fruit',
  'carrot', 'broccoli', 'egg', 'cheese_wedge', 'glass_of_milk', 'beverage_box', 'cup_with_straw', 'bubble_tea', 'butter', 'bread', 'croissant',
  'doughnut', 'cupcake', 'shortcake', 'custard', 'ice_cream', 'soft_ice_cream', 'honey_pot', 'chocolate_bar', 'cookie', 'pretzel', 'coconut',
  'pineapple', 'mango', 'blueberries', 'cucumber', 'ear_of_corn', 'tomato', 'eggplant', 'avocado', 'bell_pepper', 'leafy_green', 'melon',
  'canned_food', 'jar', 'mushroom', 'hot_pepper', 'garlic', 'onion', 'potato', 'popcorn', 'lollipop', 'candy', 'pancakes', 'waffle', 'shaved_ice',
];

String foodImage(String id) => 'assets/items/$id.png';

/// One box on a shelf: 3 places at the front, more rows behind.
class Box {
  Box(this.rows);
  /// rows[0] is the front row; each row has 3 places, null = empty.
  final List<List<String?>> rows;

  List<String?> get front => rows.first;
  bool get empty => rows.every((r) => r.every((x) => x == null));
  int get freeFront => front.where((x) => x == null).length;
  int get behind => rows.length - 1;

  Box copy() => Box([for (final r in rows) List<String?>.of(r)]);
}

class Move {
  const Move(this.fromBox, this.fromSlot, this.toBox, this.toSlot);
  final int fromBox, fromSlot, toBox, toSlot;
}

/// What happened after a move, for sounds and pictures.
class MoveResult {
  MoveResult({this.cleared, this.clearedBox, this.moved = false});
  final String? cleared; // the food that made a set of 3
  final int? clearedBox;
  final bool moved;
}

/// A fridge to sort: boxes with foods. Sets of 3 of the same food clear.
class Board {
  Board(this.boxes);
  final List<Box> boxes;

  /// One known way to finish the level (only for a fresh level).
  List<Move> solution = const [];

  Board copy() => Board([for (final b in boxes) b.copy()]);

  bool get won => boxes.every((b) => b.empty);
  int get itemsLeft => boxes.fold(0, (n, b) => n + b.rows.fold(0, (m, r) => m + r.where((x) => x != null).length));
  int get freeFront => boxes.fold(0, (n, b) => n + b.freeFront);

  /// Brings the next row forward in every box whose front row is empty.
  void settle() {
    for (final b in boxes) {
      while (b.rows.length > 1 && b.front.every((x) => x == null)) {
        b.rows.removeAt(0);
      }
    }
  }

  bool canMove(Move m) {
    if (m.fromBox == m.toBox) return false;
    final item = boxes[m.fromBox].front[m.fromSlot];
    return item != null && boxes[m.toBox].front[m.toSlot] == null;
  }

  MoveResult apply(Move m) {
    if (!canMove(m)) return MoveResult();
    final item = boxes[m.fromBox].front[m.fromSlot]!;
    boxes[m.fromBox].front[m.fromSlot] = null;
    final to = boxes[m.toBox];
    to.front[m.toSlot] = item;
    String? cleared;
    if (to.front.every((x) => x == item)) {
      for (var i = 0; i < 3; i++) {
        to.front[i] = null;
      }
      cleared = item;
    }
    settle();
    return MoveResult(cleared: cleared, clearedBox: cleared == null ? null : m.toBox, moved: true);
  }

  /// First free place in a box, or -1.
  int freeSlot(int box) => boxes[box].front.indexOf(null);

  /// The best next move: finish a set, else make a pair. Null when stuck.
  Move? hint({Random? rnd}) {
    final moves = <Move>[];
    for (var a = 0; a < boxes.length; a++) {
      for (var i = 0; i < 3; i++) {
        if (boxes[a].front[i] == null) continue;
        for (var b = 0; b < boxes.length; b++) {
          if (a == b) continue;
          final j = freeSlot(b);
          if (j >= 0) moves.add(Move(a, i, b, j));
        }
      }
    }
    if (moves.isEmpty) return null;
    int score(Move m) {
      final item = boxes[m.fromBox].front[m.fromSlot];
      final same = boxes[m.toBox].front.where((x) => x == item).length;
      final leaving = boxes[m.fromBox].front.where((x) => x == item).length - 1;
      return same * 10 - leaving * 6 + (boxes[m.fromBox].front.where((x) => x != null).length == 1 ? 3 : 0);
    }
    moves.shuffle(rnd ?? Random(1));
    moves.sort((x, y) => score(y).compareTo(score(x)));
    return moves.first;
  }

  /// Mixes the foods at the front rows (the shuffle helper).
  void shuffleFront(Random rnd) {
    final items = <String>[];
    for (final b in boxes) {
      for (final x in b.front) {
        if (x != null) items.add(x);
      }
    }
    items.shuffle(rnd);
    var k = 0;
    for (final b in boxes) {
      for (var i = 0; i < 3; i++) {
        if (b.front[i] != null) b.front[i] = items[k++];
      }
    }
  }
}

/// How a level is built.
class LevelSpec {
  const LevelSpec(this.number, this.types, this.boxes, this.rows, this.seconds);
  final int number;
  final int types; // kinds of food (each kind has 3 or 6)
  final int boxes;
  final int rows;
  final int seconds;

  /// Every 5th level from level 5 is a calm restock level.
  bool get restock => number >= 5 && number % 5 == 0;

  factory LevelSpec.of(int n) {
    if (n <= 1) return const LevelSpec(1, 3, 4, 1, 90);
    if (n == 2) return const LevelSpec(2, 4, 5, 1, 90);
    if (n == 3) return const LevelSpec(3, 5, 4, 2, 100);
    final t = min(4 + n ~/ 2, 30);
    final rows = n < 8 ? 2 : (n < 25 ? 3 : 4);
    final items = t * 3 + (n > 10 ? (t ~/ 3) * 3 : 0);
    final boxes = max(4, (items / (3 * rows)).ceil() + 2).clamp(4, 12);
    final secs = (40 + items * (n < 20 ? 3.2 : (n < 60 ? 2.7 : 2.3))).round();
    return LevelSpec(n, t, boxes, rows, secs);
  }
}

/// Builds a level that can always be finished. It is made by playing the
/// game backwards from an empty fridge, so a way to finish it always exists.
Board buildLevel(int n) {
  final spec = LevelSpec.of(n);
  for (var tries = 0; tries < 40; tries++) {
    final b = _reverse(spec, Random(n * 1009 + tries * 7919));
    if (b != null) return b;
  }
  // very unlikely: a small easy level
  return _reverse(LevelSpec.of(3), Random(n))!;
}

List<String> _items(LevelSpec s) {
  final kinds = List<String>.of(foods)..shuffle(Random(s.number * 31));
  final picked = kinds.take(min(s.types, foods.length)).toList();
  final triples = <String>[...picked];
  if (s.number > 10) triples.addAll(picked.take(s.types ~/ 3));
  return triples;
}


Board? _reverse(LevelSpec s, Random rnd) {
  final pending = _items(s)..shuffle(rnd);
  final boxes = [for (var i = 0; i < s.boxes; i++) Box([List<String?>.filled(3, null)])];
  final items = pending.length * 3;
  final target = (items * (0.9 + min(1.6, s.number / 35))).round();
  var moves = 0;
  final back = <Move>[];
  bool frontEmpty(Box b) => b.front.every((x) => x == null);
  bool tripleFront(Box b) => b.front[0] != null && b.front[0] == b.front[1] && b.front[1] == b.front[2];
  for (var guard = 0; guard < 20000; guard++) {
    final hasTriple = boxes.any(tripleFront);
    if (pending.isEmpty && moves >= target && !hasTriple) break;
    // backwards "clear": put a set of 3 in a box
    final clearBoxes = <int>[];
    if (pending.isNotEmpty) {
      for (var i = 0; i < boxes.length; i++) {
        final b = boxes[i];
        if (frontEmpty(b) && b.rows.length == 1) {
          clearBoxes.add(i);
        } else if (b.front.every((x) => x != null) && b.rows.length < s.rows) {
          clearBoxes.add(i);
        }
      }
    }
    // backwards "move": take a food out of a front, into a free place elsewhere
    final mv = <(int, int, int, int, bool)>[]; // from box, slot, to box, slot, push
    for (var bi = 0; bi < boxes.length; bi++) {
      final b = boxes[bi];
      for (var si = 0; si < 3; si++) {
        final x = b.front[si];
        if (x == null) continue;
        final left = b.front.where((y) => y != null).length - 1;
        if (left == 0 && b.rows.length > 1) continue; // its front would be empty with rows behind
        for (var ai = 0; ai < boxes.length; ai++) {
          if (ai == bi) continue;
          final a = boxes[ai];
          if (frontEmpty(a)) {
            mv.add((bi, si, ai, 0, false));
            continue;
          }
          final j = a.front.indexOf(null);
          if (j >= 0) {
            final f = List<String?>.of(a.front)..[j] = x;
            if (!(f[0] == x && f[1] == x && f[2] == x)) mv.add((bi, si, ai, j, false));
          }
          if (j < 0 && a.rows.length < s.rows) mv.add((bi, si, ai, rnd.nextInt(3), true));
        }
      }
    }
    // right after a set is put back, one of its foods must move out first
    final fromTriple = mv.where((m) => tripleFront(boxes[m.$1])).toList();
    if (hasTriple) {
      if (fromTriple.isEmpty) return null;
      final (bi, si, ai, aj, push) = fromTriple[rnd.nextInt(fromTriple.length)];
      final x = boxes[bi].front[si];
      boxes[bi].front[si] = null;
      final a = boxes[ai];
      if (push) a.rows.insert(0, List<String?>.filled(3, null));
      a.front[aj] = x;
      back.add(Move(ai, aj, bi, si));
      moves++;
      continue;
    }
    final wantClear = clearBoxes.isNotEmpty && (mv.isEmpty || rnd.nextDouble() < 0.3 || (moves >= target && pending.isNotEmpty));
    if (wantClear) {
      final i = clearBoxes[rnd.nextInt(clearBoxes.length)];
      final b = boxes[i];
      final t = pending.removeLast();
      if (!frontEmpty(b)) b.rows.insert(0, List<String?>.filled(3, null));
      b.rows[0] = [t, t, t];
      continue;
    }
    if (mv.isEmpty) return null;
    final (bi, si, ai, aj, push) = mv[rnd.nextInt(mv.length)];
    final x = boxes[bi].front[si];
    boxes[bi].front[si] = null;
    final a = boxes[ai];
    if (push) a.rows.insert(0, List<String?>.filled(3, null));
    a.front[aj] = x;
    back.add(Move(ai, aj, bi, si));
    moves++;
  }
  if (pending.isNotEmpty) return null;
  final board = Board(boxes);
  if (board.freeFront < 2) return null;
  board.solution = back.reversed.toList();
  return board;
}

/// Mixes up which boxes are where, so the first boxes are not always the fullest.
List<T> shuffled<T>(List<T> l, Random r) => List<T>.of(l)..shuffle(r);

/// A restock level: empty places with outlines, and foods to put in.
class Restock {
  Restock(this.shelves, this.queue);
  /// shelves[row] = foods expected in that row's places.
  final List<List<String>> shelves;
  final List<List<bool>> filled = [];
  final List<String> queue; // foods still in the basket, in order

  bool get done => filled.every((r) => r.every((x) => x));

  factory Restock.of(int n) {
    final rnd = Random(n * 977);
    final kinds = List<String>.of(foods)..shuffle(rnd);
    final rows = min(3 + n ~/ 20, 5);
    final per = 4;
    final shelves = <List<String>>[];
    var k = 0;
    for (var r = 0; r < rows; r++) {
      // each shelf: two kinds of food, side by side, neat
      final a = kinds[k++ % kinds.length];
      final b = kinds[k++ % kinds.length];
      shelves.add([a, a, b, b].take(per).toList());
    }
    final q = [for (final r in shelves) ...r]..shuffle(rnd);
    final rs = Restock(shelves, q);
    rs.filled.addAll([for (final r in shelves) List<bool>.filled(r.length, false)]);
    return rs;
  }

  /// Puts [food] at [row],[col]. True when it fits.
  bool place(String food, int row, int col) {
    if (filled[row][col] || shelves[row][col] != food) return false;
    filled[row][col] = true;
    queue.remove(food);
    return true;
  }
}
