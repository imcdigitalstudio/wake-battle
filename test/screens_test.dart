import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wake_battle/main.dart';
import 'package:wake_battle/store.dart';
import 'package:wake_battle/theme.dart';

Future<Store> _store(Map<String, Object> v) async {
  SharedPreferences.setMockInitialValues(v);
  return Store.open();
}

Widget _wrap(Store s) => MaterialApp(
  theme: WB.theme(),
  home: AppRoot(store: s),
);

void main() {
  testWidgets('new person sees welcome, then paywall, then tabs', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    final s = await _store({});
    await t.pumpWidget(_wrap(s));
    expect(find.text('Wake Battle'), findsOneWidget);
    await t.ensureVisible(find.byKey(const Key('style_pink')));
    await t.tap(find.byKey(const Key('style_pink')));
    await t.pumpAndSettle();
    expect(WB.style, AppStyle.pink);
    expect(s.appStyle, AppStyle.pink);
    await t.tap(find.byKey(const Key('style_blue')));
    await t.pumpAndSettle();
    expect(WB.style, AppStyle.blue);
    await t.ensureVisible(find.byKey(const Key('welcome_next')));
    await t.tap(find.byKey(const Key('welcome_next')));
    await t.pumpAndSettle();
    expect(find.text('Start 3 days free'), findsOneWidget);
    expect(find.text('Save 69%'), findsOneWidget);
    await t.tap(find.byKey(const Key('paywall_close')));
    await t.pumpAndSettle();
    expect(find.text('Wake-up alarm'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsWidgets);
    await t.tap(find.text('Week'));
    await t.pumpAndSettle();
    expect(find.text('Your week'), findsOneWidget);
    await t.tap(find.text('Me'));
    await t.pumpAndSettle();
    expect(find.text('Free plan'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('pro person has no locks', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    final s = await _store({'onboarded': true, 'pro': true});
    await t.pumpWidget(_wrap(s));
    await t.pumpAndSettle();
    expect(find.byIcon(Icons.lock_outline), findsNothing);
  });

  testWidgets('small phone has no overflow', (t) async {
    t.view.physicalSize = const Size(720, 1280);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final s = await _store({});
    await t.pumpWidget(_wrap(s));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await t.ensureVisible(find.byKey(const Key('welcome_next')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('welcome_next')));
    await t.pumpAndSettle();
    expect(find.text('Start 3 days free'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
