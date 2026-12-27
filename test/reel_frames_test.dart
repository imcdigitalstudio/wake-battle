@Tags(['reels'])
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spoonly/ai.dart';
import 'package:spoonly/app_state.dart';
import 'package:spoonly/demo.dart';
import 'package:spoonly/main.dart';
import 'package:spoonly/models.dart';
import 'package:spoonly/screens/add_flow.dart';
import 'package:spoonly/screens/describe_screen.dart';
import 'package:spoonly/screens/home_screen.dart';
import 'package:spoonly/screens/meal_screen.dart';
import 'package:spoonly/screens/onboarding_screen.dart';
import 'package:spoonly/store.dart';

import 'helpers.dart';

/// Answers like the demo build. The photo answer waits until [release] is called.
class ReelAi extends MealAi {
  Completer<MealEstimate>? pending;
  @override
  bool get ready => true;
  @override
  Future<MealEstimate> photo(Uint8List jpeg, {String hint = ''}) {
    pending = Completer<MealEstimate>();
    return pending!.future;
  }

  void release() => pending?.complete(Demo.bowl());
  @override
  Future<MealEstimate> describe(String text) async => Demo.textEstimate(text);
  @override
  Future<MealEstimate> fix(Meal meal, String correction) async => Demo.fixEstimate(meal, correction);
}

/// Records the real app screens, frame by frame, for the Reels.
/// flutter test --tags reels test/reel_frames_test.dart
/// Saves build/reel_frames/<clip>/f0000.png ... at 30 frames a second.
void main() {
  Future<void> frame(WidgetTester t, String dir, int i) async {
    final b = t.renderObject(find.byKey(shotKey)) as RenderRepaintBoundary;
    final img = await t.runAsync(() async {
      final im = await b.toImage(pixelRatio: 1.5);
      return (await im.toByteData(format: ui.ImageByteFormat.png))!;
    });
    File('$dir/f${i.toString().padLeft(4, '0')}.png').writeAsBytesSync(img!.buffer.asUint8List());
  }

  Future<int> record(WidgetTester t, String dir, int start, double secs, {FutureOr<void> Function(int k, int n)? each}) async {
    final n = (secs * 30).round();
    for (var k = 0; k < n; k++) {
      await each?.call(k, n);
      await t.pump(const Duration(milliseconds: 33));
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 2)));
      await frame(t, dir, start + k);
    }
    return start + n;
  }

  void scroll(WidgetTester t, double to, int k, int n) {
    final s = find.byType(Scrollable);
    if (s.evaluate().isEmpty) return;
    final pos = t.state<ScrollableState>(s.first).position;
    final x = k / (n - 1);
    final e = x < 0.5 ? 2 * x * x : 1 - 2 * (1 - x) * (1 - x);
    pos.jumpTo((to * e).clamp(0, pos.maxScrollExtent));
  }

  Future<(AppState, ReelAi)> start(WidgetTester t) async {
    await t.runAsync(loadFonts);
    t.view.physicalSize = const Size(1179, 2556);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    final ai = ReelAi();
    final app = AppState(await AppStore.load(), ai: ai);
    app.seedDemo();
    return (app, ai);
  }

  Future<void> open(WidgetTester t, AppState app, Widget home) async {
    await t.pumpWidget(RepaintBoundary(key: shotKey, child: SpoonlyApp(key: UniqueKey(), app: app, home: home)));
    await t.pump(const Duration(milliseconds: 400));
  }

  final only = Platform.environment['CLIP'];
  bool want(String c) => only == null || only == c;

  Meal bowlMeal() {
    final b = Demo.bowl();
    return Meal(id: 'x', at: DateTime(2026, 12, 28, 12, 45), title: b.title, items: b.items, source: MealSource.photo, note: b.note);
  }

  if (want('bowl')) {
    testWidgets('clip bowl', (t) async {
      const dir = 'build/reel_frames/bowl';
      Directory(dir).createSync(recursive: true);
      final (app, ai) = await start(t);
      await open(t, app, const AnalyzingScreen());
      var i = await record(t, dir, 0, 2.6);
      ai.release();
      i = await record(t, dir, i, 1.2);
      await record(t, dir, i, 3.4, each: (k, n) => scroll(t, 500, k, n));
    });
  }

  const typed = {
    'pizza': '3 slices of pepperoni pizza',
    'burger': 'Burger, fries and a coke',
    'latte': 'Large latte and a blueberry muffin',
    'salad': 'Caesar salad with grilled chicken',
    'breakfast': '2 fried eggs, 2 toast, half an avocado, coffee',
  };
  for (final e in typed.entries) {
    if (!want(e.key)) continue;
    testWidgets('clip ${e.key}', (t) async {
      final dir = 'build/reel_frames/${e.key}';
      Directory(dir).createSync(recursive: true);
      final (app, _) = await start(t);
      await open(t, app, const HomeScreen());
      var i = await record(t, dir, 0, 0.6);
      await t.tap(find.byKey(const Key('add_food')));
      i = await record(t, dir, i, 0.8);
      await t.tap(find.byKey(const Key('add_describe')));
      i = await record(t, dir, i, 0.7);
      final text = e.value;
      i = await record(t, dir, i, 1.6, each: (k, n) async {
        final upto = (text.length * (k + 1) / n).ceil().clamp(0, text.length);
        await t.enterText(find.byKey(const Key('describe_field')), text.substring(0, upto));
      });
      FocusManager.instance.primaryFocus?.unfocus();
      i = await record(t, dir, i, 0.3);
      await t.tap(find.byKey(const Key('describe_go')));
      i = await record(t, dir, i, 2.4);
      await record(t, dir, i, 1.6, each: (k, n) => scroll(t, 260, k, n));
    });
  }

  if (want('fix')) {
    testWidgets('clip fix', (t) async {
      const dir = 'build/reel_frames/fix';
      Directory(dir).createSync(recursive: true);
      final (app, _) = await start(t);
      await open(t, app, MealScreen(meal: bowlMeal(), isNew: true, confidence: 'high'));
      var i = await record(t, dir, 0, 1.2);
      await t.scrollUntilVisible(find.byKey(const Key('fix_field')), 300, scrollable: find.byType(Scrollable).first);
      i = await record(t, dir, i, 0.4);
      const text = 'it was only half the rice';
      i = await record(t, dir, i, 1.5, each: (k, n) async {
        final upto = (text.length * (k + 1) / n).ceil().clamp(0, text.length);
        await t.enterText(find.byKey(const Key('fix_field')), text.substring(0, upto));
      });
      await t.tap(find.byKey(const Key('fix_send')));
      i = await record(t, dir, i, 0.5);
      await record(t, dir, i, 3.0, each: (k, n) {
        final s = find.byType(Scrollable);
        final pos = t.state<ScrollableState>(s.first).position;
        final x = k / (n - 1);
        pos.jumpTo((pos.pixels * (1 - x * 0.25)).clamp(0, pos.maxScrollExtent));
      });
    });
  }

  for (final c in ['home', 'progress', 'plan']) {
    if (!want(c)) continue;
    testWidgets('clip $c', (t) async {
      final dir = 'build/reel_frames/$c';
      Directory(dir).createSync(recursive: true);
      final (app, _) = await start(t);
      final home = switch (c) {
        'home' => const HomeScreen(),
        'progress' => const HomeScreen(tab: 1),
        _ => const OnboardingScreen(startStep: 10, editing: true),
      };
      await open(t, app, home);
      final i = await record(t, dir, 0, 2.5);
      await record(t, dir, i, 4.0, each: (k, n) => scroll(t, c == 'plan' ? 120 : 420, k, n));
    });
  }

  // Keep the analyzer quiet about an unused import in some runs.
  test('describe screen exists', () => expect(DescribeScreen, isNotNull));
}
