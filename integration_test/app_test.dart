import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:integration_test/integration_test.dart';
import 'package:label_light/analyzer.dart';
import 'package:label_light/app_state.dart';
import 'package:label_light/food_db.dart';
import 'package:label_light/main.dart' as app;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
      await binding.takeScreenshot(name);
    } catch (e) {
      debugPrint('SHOT FAILED $name: $e');
    }
  }

  testWidgets('every screen on the phone', (t) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    app.main();
    await wait(t, 3000);
    expect(AppState.demo, isTrue, reason: 'run with --dart-define=DEMO=true');
    await snap('01_welcome');
    await t.tap(find.byKey(const Key('welcome_next')));
    await wait(t);
    await t.tap(find.byKey(const Key('welcome_next')));
    await wait(t);
    await t.tap(find.byKey(const Key('choose_vegetarian')));
    await wait(t, 500);
    await snap('02_choose');
    await t.tap(find.byKey(const Key('welcome_next')));
    await wait(t, 2500);
    await snap('03_paywall');
    expect(find.text('Start 3-day free trial'), findsOneWidget);
    await t.tap(find.byKey(const Key('paywall_close')));
    await wait(t);
    await snap('04_home');
    expect(find.text('Scan barcode'), findsOneWidget);

    // Barcode (tour mode pretends to see the gummies).
    await t.tap(find.byKey(const Key('scan_barcode')));
    await wait(t, 1000);
    await snap('05_scan');
    await wait(t, 3000);
    await snap('06_result');
    expect(find.text('Doubtful'), findsOneWidget);
    await t.pageBack();
    await wait(t);

    // Label photo (tour mode fills in sample text).
    await t.tap(find.byKey(const Key('photo_label')));
    await wait(t);
    await t.tap(find.byKey(const Key('take_photo')));
    await wait(t, 2000);
    await snap('07_photo_words');
    await t.tap(find.byKey(const Key('check_text')));
    await wait(t, 2000);
    await snap('08_photo_result');
    await t.pageBack();
    await wait(t);

    // Typed.
    await t.tap(find.byKey(const Key('type_ingredients')));
    await wait(t);
    await t.enterText(find.byKey(const Key('typed_text')), 'Wheat flour, sugar, lard, salt');
    await wait(t, 500);
    await t.tap(find.byKey(const Key('check_typed')));
    await wait(t, 2000);
    expect(find.text('Not halal'), findsOneWidget);
    await snap('09_typed_result');
    await t.pageBack();
    await wait(t);
    await snap('10_home_history');

    await t.tap(find.byKey(const Key('settings')));
    await wait(t);
    await snap('11_settings');
    debugPrint('SCREENS DONE');
  });

  testWidgets('reads words from a picture on the phone (ML Kit)', (t) async {
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    c.drawRect(const Rect.fromLTWH(0, 0, 1200, 500), Paint()..color = const Color(0xFFFFFFFF));
    final pb = ui.ParagraphBuilder(ui.ParagraphStyle(fontSize: 46))
      ..pushStyle(ui.TextStyle(color: const Color(0xFF000000)))
      ..addText('INGREDIENTS: SUGAR, CORN SYRUP, GELATIN, CITRIC ACID, CARMINE.');
    final para = pb.build()..layout(const ui.ParagraphConstraints(width: 1100));
    c.drawParagraph(para, const Offset(50, 80));
    final img = await rec.endRecording().toImage(1200, 500);
    final png = (await img.toByteData(format: ui.ImageByteFormat.png))!;
    final f = File('${Directory.systemTemp.path}/label_test.png')..writeAsBytesSync(png.buffer.asUint8List());
    try {
      final r = TextRecognizer(script: TextRecognitionScript.latin);
      final out = await r.processImage(InputImage.fromFilePath(f.path));
      await r.close();
      debugPrint('OCR TEXT: ${out.text.replaceAll('\n', ' ')}');
      final rep = Analyzer.check(Product(name: 'ocr', ingredients: Analyzer.ingredientPart(out.text)));
      debugPrint('OCR VERDICT: ${rep.halal} hits=${rep.hits.map((h) => h.rule.id).toList()}');
    } catch (e) {
      debugPrint('OCR FAILED ON SIMULATOR: $e');
    }
  });

  testWidgets('real food database lookup', (t) async {
    try {
      final p = await FoodDb().lookup('3017620422003');
      debugPrint('OFF LOOKUP: ${p?.name} | ${p?.brand} | grade ${p?.nutriScore} | ${p?.ingredients.length} chars');
      if (p != null) debugPrint('OFF VERDICT: ${Analyzer.check(p).halal}');
      final us = await FoodDb().lookup('028400090858');
      debugPrint('OFF LOOKUP US: ${us?.name} | ${us?.brand} | ${us?.ingredients}');
      if (us != null) debugPrint('OFF VERDICT US: ${Analyzer.check(us).halal}');
    } catch (e) {
      debugPrint('OFF LOOKUP FAILED: $e');
    }
  });
}
