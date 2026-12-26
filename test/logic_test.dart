import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fridge_restock/logic.dart';

void main() {
  final layout = Layout.fromJson(jsonDecode(File('assets/game/zones.json').readAsStringSync()) as Map<String, dynamic>);

  test('every level can be filled to the end', () {
    for (var n = 1; n <= 200; n++) {
      final lv = buildLevel(layout, n);
      expect(lv.queue, isNotEmpty);
      expect(lv.done, isFalse);
      for (final key in lv.queue) {
        final z = lv.zoneFor(key);
        expect(z, isNotNull, reason: 'level $n: no spot for $key');
        lv.filled[z!][lv.nextFree(z)!] = true;
      }
      expect(lv.done, isTrue, reason: 'level $n not full');
    }
  });

  test('levels grow, and only shelves inside the fridge are played', () {
    expect(buildLevel(layout, 1).active.length, 1);
    expect(buildLevel(layout, 20).active.length, greaterThan(3));
    for (var n = 1; n <= 50; n++) {
      final lv = buildLevel(layout, n);
      for (final z in lv.active) {
        expect(layout.zones[z].decor, isFalse);
      }
    }
  });

  test('two boxes of the same kind hold different foods', () {
    for (var n = 1; n <= 100; n++) {
      final lv = buildLevel(layout, n);
      for (final a in lv.active) {
        for (final b in lv.active) {
          if (a != b && layout.zones[a].cls == layout.zones[b].cls && layout.classes[layout.zones[a].cls]!.length >= lv.active.where((x) => layout.zones[x].cls == layout.zones[a].cls).length) {
            expect(lv.food[a] == lv.food[b], isFalse, reason: 'level $n');
          }
        }
      }
    }
  });
}
