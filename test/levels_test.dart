import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:launch_away/levels.dart';

void main() {
  test('all 500 levels can be solved and get harder', () {
    final sw = Stopwatch()..start();
    var lastSize = 0;
    for (var n = 1; n <= levelCount; n++) {
      final l = makeLevel(n);
      expect(l.rockets, isNotEmpty, reason: 'level $n');
      expect(solve(l.rows, l.cols, l.rockets), isNotNull, reason: 'level $n can be solved');
      final cells = <int>{for (final r in l.rockets) r.r * 100 + r.c};
      expect(cells.length, l.rockets.length, reason: 'level $n has no two rockets in one cell');
      if (n % 50 == 0 || n < 4) {
        // ignore: avoid_print
        print('level $n: ${l.rows}x${l.cols} rockets ${l.rockets.length} free ${freeCount(l.rows, l.cols, l.rockets)}');
      }
      lastSize = l.rockets.length;
    }
    expect(lastSize, greaterThanOrEqualTo(40));
    // ignore: avoid_print
    print('made 500 levels in ${sw.elapsedMilliseconds} ms');
  });

  test('same number gives the same level', () {
    final a = makeLevel(77), b = makeLevel(77);
    expect(a.rockets.map((r) => '${r.r},${r.c},${r.dir}').join(), b.rockets.map((r) => '${r.r},${r.c},${r.dir}').join());
  });

  test('shuffle keeps the level solvable', () {
    final l = makeLevel(250);
    final s = shuffleDirs(l.rows, l.cols, l.rockets, Random(5));
    expect(solve(l.rows, l.cols, s), isNotNull);
  });
}
