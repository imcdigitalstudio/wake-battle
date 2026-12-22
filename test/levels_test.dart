import 'package:flutter_test/flutter_test.dart';
import 'package:pour_cafe/levels.dart';

void main() {
  test('every level can be finished', () {
    final sw = Stopwatch()..start();
    var slowest = 0;
    var slowN = 0;
    for (var n = 1; n <= levelCount; n++) {
      final t0 = sw.elapsedMilliseconds;
      final lv = buildLevel(n);
      final ms = sw.elapsedMilliseconds - t0;
      if (ms > slowest) {
        slowest = ms;
        slowN = n;
      }
      // Play the found solution on a fresh board and check it wins.
      final b = Board.start(lv.cups, lv.special);
      final sol = solve(b, nodeLimit: 120000)!;
      for (final m in sol) {
        expect(b.pourAmount(m.from, m.to), greaterThan(0), reason: 'level $n move $m');
        b.pour(m.from, m.to);
      }
      expect(b.won, isTrue, reason: 'level $n');
      expect(lv.cups.length, lessThanOrEqualTo(11));
    }
    // ignore: avoid_print
    print('all levels ok in ${sw.elapsedMilliseconds} ms, slowest $slowest ms (level $slowN)');
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('same level every time', () {
    final a = buildLevel(321), b = buildLevel(321);
    expect(a.cups.toString(), b.cups.toString());
    expect(a.hidden.toString(), b.hidden.toString());
  });

  test('daily puzzle can be finished', () {
    for (var d = 0; d < 60; d++) {
      final lv = dailyLevel(DateTime(2027, 1, 1).add(Duration(days: d)));
      expect(solve(Board.start(lv.cups, lv.special), nodeLimit: 120000), isNotNull);
    }
  });

  test('rules', () {
    final b = Board.start([
      [0, 1, 1],
      [1],
      [],
    ], {});
    expect(b.pourAmount(0, 1), 2);
    b.pour(0, 1);
    expect(b.cups[1], [1, 1, 1]);
    expect(b.pourAmount(1, 0), 0); // top of cup 0 is a different drink
    expect(b.pourAmount(0, 2), 1);
  });

  test('frozen and locked cups open', () {
    final b = Board.start([
      [0, 0, 0],
      [0],
      [1, 1, 1, 2],
      [2, 2, 2, 1],
      [],
    ], {2: const Special.frozen(1), 3: const Special.locked(0)});
    expect(b.isOpen(2), isFalse);
    expect(b.isOpen(3), isFalse);
    expect(b.pourAmount(2, 4), 0);
    final served = b.pour(1, 0);
    expect(served, [0]);
    expect(b.isOpen(2), isTrue);
    expect(b.isOpen(3), isTrue);
  });
}
