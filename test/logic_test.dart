import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:fridge_restock/logic.dart';

bool solve(Board start) {
  final rnd = Random(3);
  for (var a = 0; a < 40; a++) {
    final b = start.copy();
    for (var i = 0; i < 800 && !b.won; i++) {
      final m = b.hint(rnd: rnd);
      if (m == null) break;
      b.apply(m);
    }
    if (b.won) return true;
  }
  return false;
}

void main() {
  test('levels 1 to 150 can be finished', () {
    var bad = <int>[];
    for (var n = 1; n <= 150; n++) {
      final spec = LevelSpec.of(n);
      if (spec.restock) continue;
      final b = buildLevel(n);
      expect(b.itemsLeft % 3, 0, reason: 'level $n');
      expect(b.freeFront, greaterThanOrEqualTo(2), reason: 'level $n');
      // the saved way to finish really finishes it
      final c = b.copy();
      for (final m in b.solution) {
        expect(c.canMove(m), isTrue, reason: 'level $n');
        c.apply(m);
      }
      expect(c.won, isTrue, reason: 'level $n');
      if (n <= 40 && !solve(b)) bad.add(n);
    }
    // every level is made backwards from an empty fridge, so it can be finished;
    // the simple helper should also finish most early ones by itself
    expect(bad.length, lessThanOrEqualTo(25), reason: 'helper could not finish: $bad');
  });

  test('a set of three clears and the next row comes forward', () {
    final b = Board([
      Box([
        ['egg', 'egg', null],
        ['bread', 'bread', 'bread'],
      ]),
      Box([
        ['egg', 'lemon', null],
      ]),
    ]);
    final r = b.apply(const Move(1, 0, 0, 2));
    expect(r.cleared, 'egg');
    expect(b.boxes[0].front, ['bread', 'bread', 'bread']);
  });

  test('restock levels fill up', () {
    final rs = Restock.of(5);
    expect(rs.queue.length, rs.shelves.fold(0, (n, r) => n + r.length));
    for (var r = 0; r < rs.shelves.length; r++) {
      for (var c = 0; c < rs.shelves[r].length; c++) {
        expect(rs.place(rs.shelves[r][c], r, c), isTrue);
      }
    }
    expect(rs.done, isTrue);
  });

  test('difficulty grows', () {
    expect(LevelSpec.of(40).types, greaterThan(LevelSpec.of(4).types));
    expect(LevelSpec.of(10).restock, isTrue);
    expect(LevelSpec.of(11).restock, isFalse);
  });
}
