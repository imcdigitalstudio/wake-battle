import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pour_cafe/game_screen.dart';
import 'package:pour_cafe/levels.dart';
import 'package:pour_cafe/main.dart';
import 'package:pour_cafe/services.dart';
import 'package:pour_cafe/shop_screen.dart';
import 'package:pour_cafe/state.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Takes real pictures of the game screens, at phone and tablet sizes.
/// Run on a desktop: flutter test integration_test/screens_test.dart -d linux
const outDir = String.fromEnvironment('SHOTS', defaultValue: '/tmp/shots');

final _key = GlobalKey();

/// Waits real time: animations here run on the real clock.
Future<void> _wait(WidgetTester t, int ms) async {
  final end = DateTime.now().add(Duration(milliseconds: ms));
  while (DateTime.now().isBefore(end)) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump();
  }
}

Future<void> _shot(WidgetTester t, String name, double ratio) async {
  await t.runAsync(() async {
    final b = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: ratio);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    final f = File('$outDir/$name.png');
    await f.parent.create(recursive: true);
    await f.writeAsBytes(data!.buffer.asUint8List());
  });
}

Future<Services> _services(Map<String, Object> prefs) async {
  SharedPreferences.setMockInitialValues(prefs);
  return Services(await GameState.load());
}

Future<void> _show(WidgetTester t, Services s, Widget home, Size size) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  await t.pumpWidget(RepaintBoundary(key: _key, child: PourCafeApp(services: s, home: home)));
  // Let the pictures load.
  await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 600)));
  await _wait(t, 600);
  await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
  await _wait(t, 200);
}

Future<void> _pour(WidgetTester t, Move m, {int stopAt = 1200}) async {
  await t.tap(find.byKey(ValueKey('cup_${m.from}')));
  await _wait(t, 200);
  await t.tap(find.byKey(ValueKey('cup_${m.to}')));
  await _wait(t, stopAt + 600);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const sizes = {'phone': Size(430, 932), 'android': Size(360, 720), 'tablet': Size(1024, 1366)};
  const prefs = <String, Object>{'tutorialDone': true, 'tip_hidden': true, 'tip_frozen': true, 'tip_locked': true, 'level': 37, 'best': 36, 'coins': 1240};

  for (final e in sizes.entries) {
    final ratio = e.key == 'tablet' ? 2.0 : 3.0;
    testWidgets('screens ${e.key}', (t) async {
      // Home
      var s = await _services(prefs);
      t.view.physicalSize = e.value;
      t.view.devicePixelRatio = 1;
      await t.pumpWidget(RepaintBoundary(key: _key, child: PourCafeApp(services: s)));
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 800)));
      await _wait(t, 800);
      await _shot(t, '${e.key}_1_home', ratio);

      // A big level with mystery layers and a frozen cup
      for (final n in [3, 39, 40, 121, 150, 402]) {
        s = await _services(prefs);
        await _show(t, s, GameScreen(key: ValueKey(n), services: s, levelNumber: n), e.value);
        await _shot(t, '${e.key}_level_$n', ratio);
      }

      // Pouring, caught in the middle
      s = await _services(prefs);
      await _show(t, s, GameScreen(key: const ValueKey('p121'), services: s, levelNumber: 121), e.value);
      final lv = buildLevel(121);
      final moves = solve(Board.start(lv.cups, lv.special), nodeLimit: 120000)!;
      for (var i = 0; i < 3; i++) {
        await _pour(t, moves[i]);
      }
      await t.tap(find.byKey(ValueKey('cup_${moves[3].from}')));
      await _wait(t, 200);
      await _shot(t, '${e.key}_selected', ratio);
      await t.tap(find.byKey(ValueKey('cup_${moves[3].to}')));
      await _wait(t, 480);
      await _shot(t, '${e.key}_pouring', ratio);
      await _wait(t, 900);

      // Play to the end and show the win card
      s = await _services(prefs);
      await _show(t, s, GameScreen(key: const ValueKey('w30'), services: s, levelNumber: 30), e.value);
      final lv30 = buildLevel(30);
      final m30 = solve(Board.start(lv30.cups, lv30.special), nodeLimit: 120000)!;
      for (var i = 0; i < m30.length; i++) {
        await _pour(t, m30[i]);
        if (i == m30.length - 4) await _shot(t, '${e.key}_served', ratio);
      }
      await _wait(t, 1500);
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
      await _wait(t, 500);
      await _shot(t, '${e.key}_win', ratio);

      // Shop
      s = await _services(prefs);
      await _show(t, s, ShopScreen(services: s), e.value);
      await _shot(t, '${e.key}_shop', ratio);

      // Tutorial on level 1
      s = await _services({});
      await _show(t, s, GameScreen(key: const ValueKey('t1'), services: s, levelNumber: 1), e.value);
      await _shot(t, '${e.key}_tutorial', ratio);
      t.view.reset();
    });
  }
}
