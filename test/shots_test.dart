@Tags(['shots'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spoonly/ai.dart';
import 'package:spoonly/app_state.dart';
import 'package:spoonly/demo.dart';
import 'package:spoonly/main.dart';
import 'package:spoonly/models.dart';
import 'package:spoonly/screens/add_flow.dart';
import 'package:spoonly/screens/home_screen.dart';
import 'package:spoonly/screens/meal_screen.dart';
import 'package:spoonly/screens/onboarding_screen.dart';
import 'package:spoonly/screens/paywall_screen.dart';
import 'package:spoonly/store.dart';

import 'flow_test.dart' show FakeAi;
import 'helpers.dart';

/// Saves screen pictures to build/shots: flutter test --tags shots test/shots_test.dart
void main() {
  Future<AppState> setup(WidgetTester t) async {
    await t.runAsync(loadFonts);
    t.view.physicalSize = const Size(1320, 2868);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    final app = AppState(await AppStore.load(), ai: FakeAi());
    app.seedDemo();
    return app;
  }

  Future<void> show(WidgetTester t, AppState app, Widget home, String name) async {
    await t.pumpWidget(RepaintBoundary(key: shotKey, child: SpoonlyApp(key: UniqueKey(), app: app, home: home)));
    await t.pump(const Duration(milliseconds: 600));
    await t.pump(const Duration(milliseconds: 600));
    await shot(t, name);
  }

  testWidgets('pictures', (t) async {
    final app = await setup(t);
    await show(t, app, const HomeScreen(), 'home');
    await show(t, app, const HomeScreen(tab: 2), 'progress');
    await show(t, app, const HomeScreen(tab: 3), 'settings');
    await show(t, app, const HomeScreen(tab: 1), 'recipes');
    final b = MealAi.fromSeen(Demo.seenBowl);
    final meal = Meal(id: 'x', at: DateTime.now(), title: b.title, items: b.items, source: MealSource.photo, note: b.note);
    await show(t, app, MealScreen(meal: meal, isNew: true, confidence: 'high'), 'meal');
    await show(t, app, const Scaffold(body: SizedBox.expand(child: DemoPlate())), 'plate');
    await show(t, app, const PaywallScreen(reason: PaywallReason.welcome), 'paywall');
    await show(t, app, const OnboardingScreen(), 'welcome');
    await show(t, app, const OnboardingScreen(startStep: 10), 'plan');
    await show(t, app, const OnboardingScreen(startStep: 1), 'goal');
  });
}
