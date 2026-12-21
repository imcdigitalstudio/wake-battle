import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:launch_away/levels.dart';
import 'package:launch_away/main.dart' as app;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Opens the real game on a test phone, plays levels, opens every screen
/// and saves a picture of each one.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final prefix = const String.fromEnvironment('SHOT_PREFIX', defaultValue: 'phone');
  var converted = false;

  Future<void> wait(WidgetTester t, [int ms = 1500]) async {
    for (var i = 0; i < ms ~/ 50; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> shot(WidgetTester t, String name) async {
    await wait(t, 800);
    if (Platform.isAndroid && !converted) {
      await binding.convertFlutterSurfaceToImage();
      converted = true;
      await wait(t, 300);
    }
    await binding.takeScreenshot('${prefix}_$name');
  }

  Offset cellCenter(WidgetTester t, Level l, Rocket r) {
    final box = t.getRect(find.byKey(const Key('board')));
    final pad = box.width > 600 ? 40.0 : 16.0;
    final cell = min(min((box.width - pad * 2) / l.cols, (box.height - pad * 2) / l.rows), 130.0);
    final left = box.left + (box.width - cell * l.cols) / 2, top = box.top + (box.height - cell * l.rows) / 2;
    return Offset(left + (r.c + 0.5) * cell, top + (r.r + 0.5) * cell);
  }

  Future<void> solveLevel(WidgetTester t, int n, {String? midShot}) async {
    final l = makeLevel(n);
    final order = solve(l.rows, l.cols, l.rockets)!;
    for (var i = 0; i < order.length; i++) {
      await t.tapAt(cellCenter(t, l, order[i]));
      await wait(t, i == 0 ? 160 : 450);
      if (midShot != null && i == order.length ~/ 2) await binding.takeScreenshot('${prefix}_$midShot');
    }
    await wait(t, 2500);
    expect(find.byKey(const Key('win_card')), findsOneWidget, reason: 'level $n won');
  }

  testWidgets('play the game and open every screen', (t) async {
    final errors = <String>[];
    final old = FlutterError.onError;
    FlutterError.onError = (d) {
      errors.add(d.exceptionAsString());
      old?.call(d);
    };
    (await SharedPreferences.getInstance()).clear();
    app.main();
    await wait(t, 7000);
    await shot(t, '01_home');

    await t.tap(find.byKey(const Key('play')));
    await wait(t, 2500);
    await shot(t, '02_level1_tutorial');
    await solveLevel(t, 1, midShot: '03_level1_flying');
    await shot(t, '04_level1_win');
    await t.tap(find.byKey(const Key('result_primary')));
    await wait(t, 2500);
    await solveLevel(t, 2);
    await t.tap(find.byKey(const Key('result_primary')));
    await wait(t, 2500);
    await shot(t, '05_level3');

    // A mistake: bump a blocked rocket.
    final l3 = makeLevel(3);
    final blocked = l3.rockets.where((r) => !canFly(l3.rows, l3.cols, l3.rockets, r));
    if (blocked.isNotEmpty) {
      await t.tapAt(cellCenter(t, l3, blocked.first));
      await wait(t, 200);
      await binding.takeScreenshot('${prefix}_06_bump');
      await wait(t, 1000);
    }
    await t.tap(find.byKey(const Key('tool_hint')));
    await shot(t, '07_hint');
    await t.tap(find.byKey(const Key('back')));
    await wait(t, 1500);

    await t.tap(find.byKey(const Key('shop')));
    await wait(t, 3000);
    await shot(t, '08_shop');
    await t.tap(find.byKey(const Key('tab_backgrounds')));
    await shot(t, '09_shop_backgrounds');
    await t.tap(find.byKey(const Key('deal_everything')));
    await wait(t, 4000);
    await shot(t, '10_buy_everything');
    await t.pageBack();
    await wait(t, 1500);

    await t.tap(find.byKey(const Key('levels')));
    await shot(t, '11_levels');
    await t.tapAt(const Offset(20, 60));
    await wait(t, 1000);
    await t.tap(find.byKey(const Key('settings')));
    await shot(t, '12_settings');
    await t.tapAt(const Offset(20, 60));
    await wait(t, 1000);

    // A big level, with the banner ad at the bottom.
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('level', 300);
    await prefs.setBool('tutorialDone', true);
    await t.tap(find.byKey(const Key('play')));
    await wait(t, 6000);
    await shot(t, '13_level300_banner');

    File('${Directory.systemTemp.path}/errors.txt').writeAsStringSync(errors.join('\n'));
    expect(errors, isEmpty, reason: errors.join('\n'));
  });
}
