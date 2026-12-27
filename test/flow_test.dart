import 'package:flutter_test/flutter_test.dart';
import 'package:label_light/store.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

void main() {
  testWidgets('first open: welcome, choices, Pro screen, then home', (t) async {
    final app = await startApp(t);
    await settle(t);
    expect(find.textContaining('Is it halal?'), findsOneWidget);
    await t.tap(find.byKey(const Key('welcome_next')));
    await settle(t);
    await t.tap(find.byKey(const Key('welcome_next')));
    await settle(t);
    await t.tap(find.byKey(const Key('choose_vegan')));
    await settle(t, 300);
    await t.tap(find.byKey(const Key('welcome_next')));
    await settle(t);
    expect(find.text('Start 3-day free trial'), findsOneWidget);
    await t.tap(find.byKey(const Key('paywall_close')));
    await settle(t);
    expect(app.store.onboarded, isTrue);
    expect(app.store.checks, containsAll(['halal', 'health', 'vegan']));
    expect(find.text('Scan barcode'), findsOneWidget);
  });

  testWidgets('example product shows the halal reason', (t) async {
    await startApp(t, prefs: {'onboarded': true});
    await settle(t);
    await t.tap(find.byKey(const Key('demo_0000000000017')));
    await settle(t);
    expect(find.text('Doubtful'), findsOneWidget);
    expect(find.text('Gelatin'), findsOneWidget);
    expect(find.text('Carmine (E120)'), findsOneWidget);
    // Examples don't use up free scans.
  });

  testWidgets('typed ingredients use a free scan and land in history', (t) async {
    final app = await startApp(t, prefs: {'onboarded': true});
    await settle(t);
    await t.tap(find.byKey(const Key('type_ingredients')));
    await settle(t);
    await t.enterText(find.byKey(const Key('typed_text')), 'sugar, pork gelatin, citric acid');
    await settle(t, 300);
    await t.tap(find.byKey(const Key('check_typed')));
    await settle(t);
    expect(find.text('Not halal'), findsOneWidget);
    expect(app.store.freeLeft, AppStore.freeScansPerDay - 1);
    expect(app.store.history.length, 1);
  });

  testWidgets('after 3 free scans the Pro screen shows', (t) async {
    final now = DateTime.now();
    await startApp(t, prefs: {'onboarded': true, 'scanDay': '${now.year}-${now.month}-${now.day}', 'scanCount': 3});
    await settle(t);
    expect(find.text('0 free today'), findsOneWidget);
    await t.tap(find.byKey(const Key('type_ingredients')));
    await settle(t);
    expect(find.text('You used your 3 free scans today'), findsOneWidget);
    expect(find.byKey(const Key('paywall_later')), findsNothing);
  });

  testWidgets('settings open and toggle vegetarian', (t) async {
    final app = await startApp(t, prefs: {'onboarded': true});
    await settle(t);
    await t.tap(find.byKey(const Key('settings')));
    await settle(t);
    await t.tap(find.text('Vegetarian'));
    await settle(t, 300);
    expect(app.store.checks.contains('vegetarian'), isTrue);
  });
}
