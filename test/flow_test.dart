import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spoonly/ai.dart';
import 'package:spoonly/app_state.dart';
import 'package:spoonly/demo.dart';
import 'package:spoonly/main.dart';
import 'package:spoonly/models.dart';
import 'package:spoonly/store.dart';

import 'helpers.dart';

class FakeAi extends MealAi {
  int calls = 0;
  @override
  bool get ready => online;
  @override
  Future<MealEstimate> photo(Uint8List jpeg, {String hint = ''}) async => Demo.bowl();
  @override
  Future<MealEstimate> describe(String text) async {
    calls++;
    return Demo.textEstimate(text);
  }

  @override
  Future<MealEstimate> fix(Meal meal, String correction) async => Demo.fixEstimate(meal, correction);
}

Future<AppState> makeApp({bool onboarded = false, bool? onlineAi = true}) async {
  SharedPreferences.setMockInitialValues({if (onboarded) 'onboarded': true, 'online_ai': ?onlineAi});
  final s = await AppStore.load();
  return AppState(s, ai: FakeAi());
}

Future<void> tapKey(WidgetTester t, String k) async {
  await t.ensureVisible(find.byKey(Key(k)));
  await t.tap(find.byKey(Key(k)));
  await t.pumpAndSettle();
}

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  testWidgets('first screens build a plan, then the home screen opens', (t) async {
    await t.runAsync(loadFonts);
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final app = await makeApp();
    await t.pumpWidget(SpoonlyApp(app: app));
    await t.pumpAndSettle();
    expect(find.text('Snap your food.\nSee your calories.'), findsOneWidget);
    await tapKey(t, 'ob_next'); // welcome
    await tapKey(t, 'goal_lose');
    await tapKey(t, 'ob_next');
    await tapKey(t, 'sex_male');
    await tapKey(t, 'ob_next'); // sex
    await tapKey(t, 'ob_next'); // age
    await tapKey(t, 'ob_next'); // height
    await tapKey(t, 'ob_next'); // weight
    await tapKey(t, 'ob_next'); // goal weight
    await tapKey(t, 'act_moderate');
    await tapKey(t, 'ob_next');
    await tapKey(t, 'ob_next'); // pace
    await tapKey(t, 'halal_yes');
    await tapKey(t, 'ob_next');
    expect(find.text('Your plan is ready'), findsOneWidget);
    final kcal = (t.widget(find.byKey(const Key('plan_kcal'))) as Text).data!;
    expect(int.parse(kcal), greaterThan(1500));
    await tapKey(t, 'ob_start');
    expect(find.text('Spoonly Pro'), findsOneWidget);
    await tapKey(t, 'paywall_later');
    expect(find.text('Meals'), findsOneWidget);
    expect(app.store.halalCheck, isTrue);
    expect(app.store.onboarded, isTrue);
    expect(find.text(kcal), findsOneWidget); // all calories left
  });

  testWidgets('describe a meal, fix it, log it, and see it on the home screen', (t) async {
    await t.runAsync(loadFonts);
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final app = await makeApp(onboarded: true);
    await t.pumpWidget(SpoonlyApp(app: app));
    await t.pumpAndSettle();
    await tapKey(t, 'add_food');
    await tapKey(t, 'add_describe');
    await t.enterText(find.byKey(const Key('describe_field')), 'a burger and fries');
    await tapKey(t, 'describe_go');
    expect(find.text('Check your meal'), findsOneWidget);
    expect(find.text('Burger and fries'), findsOneWidget);
    final before = int.parse((t.widget(find.byKey(const Key('meal_kcal'))) as Text).data!);
    // Change the burger to half.
    await tapKey(t, 'item_0');
    await t.tap(find.text('0.5x'));
    await t.pumpAndSettle();
    await tapKey(t, 'portion_done');
    final after = int.parse((t.widget(find.byKey(const Key('meal_kcal'))) as Text).data!);
    expect(after, lessThan(before));
    int total() => int.parse((t.widget(find.byKey(const Key('meal_kcal'))) as Text).data!);
    int count(int i) => int.parse((t.widget(find.byKey(Key('count_$i'))) as Text).data!);
    // Each food has its own size: a large serving of fries counts more.
    const fries = 1;
    await tapKey(t, 'size_${fries}_l');
    final large = total();
    expect(large, greaterThan(after));
    await tapKey(t, 'size_${fries}_m');
    expect(total(), closeTo(after, 1));
    // One more piece, then back.
    expect(count(fries), 1);
    await tapKey(t, 'more_$fries');
    expect(count(fries), 2);
    expect(total(), greaterThan(after));
    await tapKey(t, 'less_$fries');
    expect(count(fries), 1);
    expect(total(), closeTo(after, 1));
    // Saving meals is a Pro feature.
    await tapKey(t, 'save_too');
    expect(find.text('Save meals with Pro'), findsOneWidget);
    await tapKey(t, 'paywall_close');
    await tapKey(t, 'meal_log');
    expect(find.text('Burger and fries'), findsOneWidget);
    expect(app.meals.length, 1);
    expect(app.store.savedMeals, isEmpty);
    expect(app.store.aiLeft, AppStore.freeAiPerDay); // typing is free
    final left = int.parse((t.widget(find.byKey(const Key('kcal_left'))) as Text).data!);
    expect(left, app.targets.kcal - after);
    // Open it again and delete it.
    await t.tap(find.text('Burger and fries'));
    await t.pumpAndSettle();
    await tapKey(t, 'meal_delete');
    await t.tap(find.text('Delete'));
    await t.pumpAndSettle();
    expect(app.meals, isEmpty);
    expect(find.text('Nothing logged yet'), findsOneWidget);
  });

  testWidgets('search a food and log it; free AI limit opens Pro', (t) async {
    await t.runAsync(loadFonts);
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final app = await makeApp(onboarded: true);
    for (var i = 0; i < AppStore.freeAiPerDay; i++) {
      app.store.countAi();
    }
    await t.pumpWidget(SpoonlyApp(app: app));
    await t.pumpAndSettle();
    await tapKey(t, 'add_food');
    await tapKey(t, 'add_search');
    await t.enterText(find.byKey(const Key('search_field')), 'banana');
    await t.pumpAndSettle();
    await tapKey(t, 'food_Banana');
    await tapKey(t, 'meal_log');
    expect(app.meals.single.kcal.round(), 105);
    // Out of free photo scans: the camera shows the Pro screen.
    await tapKey(t, 'add_food');
    await tapKey(t, 'add_camera');
    expect(find.text('You used your 3 free photo scans today'), findsOneWidget);
    await tapKey(t, 'paywall_close');
    // Typing a meal stays free with no daily limit.
    await tapKey(t, 'add_food');
    await tapKey(t, 'add_describe');
    await t.enterText(find.byKey(const Key('describe_field')), 'pizza');
    await tapKey(t, 'describe_go');
    expect(find.text('Check your meal'), findsOneWidget);
  });

  testWidgets('the online AI asks once, and Settings can change it', (t) async {
    await t.runAsync(loadFonts);
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final app = await makeApp(onboarded: true, onlineAi: null);
    final ai = app.ai as FakeAi;
    await t.pumpWidget(SpoonlyApp(app: app));
    await t.pumpAndSettle();
    await tapKey(t, 'add_food');
    await tapKey(t, 'add_describe');
    await t.enterText(find.byKey(const Key('describe_field')), 'banana');
    await tapKey(t, 'describe_go');
    expect(find.byKey(const Key('online_ai_dialog')), findsOneWidget);
    await tapKey(t, 'online_ai_no');
    expect(app.store.onlineAi, isFalse);
    expect(ai.online, isFalse);
    // Phone only: the food list answers, the online AI is not called.
    expect(find.text('Check your meal'), findsOneWidget);
    expect(ai.calls, 0);
    await tapKey(t, 'meal_log');
    // Not asked again.
    await tapKey(t, 'add_food');
    await tapKey(t, 'add_describe');
    await t.enterText(find.byKey(const Key('describe_field')), 'apple');
    await tapKey(t, 'describe_go');
    expect(find.byKey(const Key('online_ai_dialog')), findsNothing);
    await tapKey(t, 'meal_log');
    // Turn it on in Settings.
    await tapKey(t, 'tab_settings');
    await tapKey(t, 'set_online_ai');
    expect(app.store.onlineAi, isTrue);
    expect(ai.online, isTrue);
  });

  testWidgets('progress and settings show the plan', (t) async {
    await t.runAsync(loadFonts);
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final app = await makeApp(onboarded: true);
    app.store.profile = Demo.profile();
    for (final w in Demo.weights(DateTime.now())) {
      app.store.logWeight(w.day, w.kg);
    }
    await t.pumpWidget(SpoonlyApp(app: app));
    await t.pumpAndSettle();
    await tapKey(t, 'tab_progress');
    expect(find.text('188.2 lb'), findsOneWidget);
    await tapKey(t, 'log_weight');
    await t.enterText(find.byKey(const Key('weight_field')), '187.4');
    await tapKey(t, 'weight_save');
    expect(find.text('187.4 lb'), findsOneWidget);
    await tapKey(t, 'tab_settings');
    expect(find.text('Try Spoonly Pro free'), findsOneWidget);
    await tapKey(t, 'set_targets');
    await t.enterText(find.byKey(const Key('target_0')), '1800');
    await tapKey(t, 'targets_save');
    expect(app.targets.kcal, 1800);
  });

  testWidgets('recipes: free ones open, the rest show Pro', (t) async {
    await t.runAsync(loadFonts);
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final app = await makeApp(onboarded: true);
    await t.pumpWidget(SpoonlyApp(app: app));
    await t.pumpAndSettle();
    await tapKey(t, 'tab_recipes');
    await tapKey(t, 'recipe_yogurt_bowl');
    expect(find.text('Ingredients'), findsOneWidget);
    await tapKey(t, 'recipe_log');
    await tapKey(t, 'meal_log');
    expect(app.meals.single.kcal, 320);
    await t.drag(find.byType(CustomScrollView), const Offset(0, 1500));
    await t.pumpAndSettle();
    await tapKey(t, 'tag_Breakfast');
    await tapKey(t, 'recipe_pb_smoothie');
    expect(find.text('Unlock all recipes'), findsOneWidget);
  });
}
