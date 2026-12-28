@Tags(['shots'])
library;

import 'dart:async';
import 'dart:typed_data';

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
import 'package:spoonly/screens/paywall_screen.dart';
import 'package:spoonly/store.dart';

import 'helpers.dart';

/// The AI never answers, so the scanning screen stays up for its picture.
class WaitingAi extends MealAi {
  @override
  bool get ready => true;
  @override
  Future<MealEstimate> photo(Uint8List jpeg, {String hint = ''}) => Completer<MealEstimate>().future;
}

/// Store pictures: flutter test --tags shots test/store_shots_test.dart
void main() {
  for (final (tag, w, h) in [('69', 1320.0, 2868.0), ('63', 1206.0, 2622.0)]) {
    testWidgets('store pictures $tag', (t) async {
      await t.runAsync(loadFonts);
      t.view.physicalSize = Size(w, h);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      final app = AppState(await AppStore.load(), ai: WaitingAi());
      app.seedDemo();

      Future<void> show(Widget home, String name, {Future<void> Function()? then}) async {
        await t.pumpWidget(RepaintBoundary(key: shotKey, child: SpoonlyApp(key: UniqueKey(), app: app, home: home)));
        await t.pump(const Duration(milliseconds: 500));
        await t.pump(const Duration(milliseconds: 500));
        if (then != null) await then();
        await shot(t, '${tag}_$name');
      }

      await show(const AnalyzingScreen(), 'snap', then: () async {
        await t.pump(const Duration(milliseconds: 700));
      });
      final b = MealAi.fromSeen(Demo.seenBowl);
      final meal = Meal(id: 'x', at: DateTime(2026, 12, 28, 12, 45), title: b.title, items: b.items, source: MealSource.photo, note: b.note, imagePath: 'asset:assets/demo/bowl.jpg');
      await show(MealScreen(meal: meal, isNew: true, confidence: b.confidence, alternatives: b.alternatives), 'meal');
      await show(const HomeScreen(), 'home');
      await show(MealScreen(meal: meal, isNew: true, confidence: 'high'), 'fix', then: () async {
        await t.scrollUntilVisible(find.byKey(const Key('fix_field')), 300, scrollable: find.byType(Scrollable).first);
        await t.enterText(find.byKey(const Key('fix_field')), 'it was half a cup of rice');
        await t.pump(const Duration(milliseconds: 300));
        await t.pump(const Duration(milliseconds: 300));
        FocusManager.instance.primaryFocus?.unfocus();
        await t.pump(const Duration(milliseconds: 300));
      });
      await show(const HomeScreen(tab: 2), 'progress');
      await show(const HomeScreen(tab: 1), 'recipes');
      await show(const OnboardingScreen(startStep: 10, editing: true), 'plan');
      await show(const DescribeScreen(initial: 'Chicken burrito and a coke'), 'describe');
      await show(const PaywallScreen(reason: PaywallReason.welcome), 'paywall');
    });
  }
}
