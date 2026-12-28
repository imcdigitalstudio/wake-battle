import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spoonly/app_state.dart';
import 'package:spoonly/main.dart' as app;
import 'package:spoonly/vision.dart';

import 'dart:ui' as ui;

/// Runs on a real iPhone simulator:
/// flutter drive --driver=test_driver/integration_test.dart --target=integration_test/app_test.dart --dart-define=DEMO=true
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> wait(WidgetTester t, [int ms = 1200]) async {
    final end = DateTime.now().add(Duration(milliseconds: ms));
    while (DateTime.now().isBefore(end)) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> snap(String name) async {
    try {
      await binding.convertFlutterSurfaceToImage();
    } catch (_) {}
    try {
      await binding.takeScreenshot(name);
    } catch (e) {
      debugPrint('SHOT FAILED $name: $e');
    }
  }

  Future<void> tap(WidgetTester t, String key, [int ms = 1200]) async {
    final f = find.byKey(Key(key));
    await t.ensureVisible(f);
    await t.tap(f);
    await wait(t, ms);
  }

  testWidgets('every screen on the phone', (t) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    app.main();
    await wait(t, 3500);
    expect(AppState.demo, isTrue, reason: 'run with --dart-define=DEMO=true');
    expect(find.text('Meals'), findsOneWidget);
    await snap('01_home');

    // Photo of a meal (demo uses a sample picture).
    await tap(t, 'add_food');
    await snap('02_add');
    await tap(t, 'add_camera', 1500);
    await snap('03_analyzing');
    await wait(t, 2500);
    expect(find.text('Check your meal'), findsOneWidget);
    await snap('04_meal');
    await t.scrollUntilVisible(find.byKey(const Key('item_1')), 200, scrollable: find.byType(Scrollable).first);
    await wait(t, 500);
    await tap(t, 'item_1', 1000);
    await tap(t, 'portion_done');
    await tap(t, 'meal_log', 1500);

    // Barcode.
    await tap(t, 'add_food');
    await tap(t, 'add_barcode', 2800);
    await snap('05_barcode');
    await tap(t, 'serving_done', 1500);
    expect(find.text('Check your meal'), findsOneWidget);
    await tap(t, 'meal_log', 1500);

    // Describe.
    await tap(t, 'add_food');
    await tap(t, 'add_describe');
    await t.enterText(
      find.byKey(const Key('describe_field')),
      'Greek yogurt with berries',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await wait(t, 1200);
    await tap(t, 'describe_go', 2500);
    expect(find.text('Check your meal'), findsOneWidget);
    await snap('06_describe_result');
    await tap(t, 'meal_later', 1500);

    // Search.
    await tap(t, 'add_food');
    await tap(t, 'add_search');
    await t.enterText(find.byKey(const Key('search_field')), 'banana');
    await wait(t, 800);
    await snap('07_search');
    await t.pageBack();
    await wait(t);

    await tap(t, 'tab_recipes');
    await snap('08_recipes');
    await tap(t, 'recipe_yogurt_bowl');
    await snap('08b_recipe');
    await t.pageBack();
    await wait(t);
    await tap(t, 'tab_progress');
    await snap('08_progress');
    await tap(t, 'tab_settings');
    await snap('09_settings');
    await tap(t, 'pro_card', 2000);
    await snap('10_paywall');
    expect(find.text('Start 3-day free trial'), findsOneWidget);
    debugPrint('SCREENS DONE');

    // The free photo AI (Apple Vision) answers on a real iPhone system.
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    c.drawRect(
      const ui.Rect.fromLTWH(0, 0, 400, 400),
      ui.Paint()..color = const ui.Color(0xFF8A5A3B),
    );
    c.drawCircle(
      const ui.Offset(200, 200),
      150,
      ui.Paint()..color = const ui.Color(0xFFF8F4EA),
    );
    c.drawCircle(
      const ui.Offset(200, 200),
      60,
      ui.Paint()..color = const ui.Color(0xFFE2412F),
    );
    final img = await rec.endRecording().toImage(400, 400);
    final png = (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer
        .asUint8List();
    final seen = await FoodVision.classify(png);
    debugPrint('VISION OK ${seen.length} labels');
    // Real food photos must turn into foods.
    for (final name in ['assets/demo/bowl.jpg', 'assets/recipes/egg_scramble.jpg', 'assets/recipes/shrimp_pasta.jpg', 'assets/recipes/cottage_pancakes.jpg']) {
      final bytes = (await rootBundle.load(name)).buffer.asUint8List();
      final s = await FoodVision.classify(bytes);
      final labels = s.take(10).map((x) => '${x.label} ${x.confidence.toStringAsFixed(2)}').join(', ');
      final foods = FoodVision.foods(s).map((f) => f.$1.name).join(', ');
      expect(foods, isNotEmpty, reason: 'no food for $name; Vision saw: $labels');
      debugPrint('PHOTO $name -> $foods');
    }
  });
}
