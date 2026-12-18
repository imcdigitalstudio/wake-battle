import 'package:flutter_test/flutter_test.dart';
import 'package:wake_battle/alarms.dart';
import 'package:wake_battle/counters.dart';

void main() {
  test('next alarm time is today if still ahead, else tomorrow', () {
    final now = DateTime(2026, 12, 18, 5, 0);
    expect(nextTime(6, 0, now), DateTime(2026, 12, 18, 6, 0));
    expect(nextTime(4, 30, now), DateTime(2026, 12, 19, 4, 30));
  });

  test('angle helper gives a straight arm as 180 degrees', () {
    expect(angleAt(const P(0, 0), const P(-1, 0), const P(1, 0)).round(), 180);
    expect(angleAt(const P(0, 0), const P(1, 0), const P(0, 1)).round(), 90);
  });
}
