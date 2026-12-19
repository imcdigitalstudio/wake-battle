import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wake_battle/alarms.dart';
import 'package:wake_battle/main.dart' as app;
import 'package:wake_battle/ring_screen.dart';
import 'package:wake_battle/store.dart';

/// Opens the real app on a test phone, goes through every screen
/// and takes a screenshot of each one.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> wait(WidgetTester t, [int ms = 1500]) async {
    for (var i = 0; i < ms ~/ 100; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> shot(WidgetTester t, String name) async {
    await wait(t);
    await binding.takeScreenshot(name);
  }

  testWidgets('every screen', (t) async {
    final errorBuilder = ErrorWidget.builder;
    addTearDown(() => ErrorWidget.builder = errorBuilder);
    (await SharedPreferences.getInstance()).clear();
    app.main();
    await wait(t, 6000);
    await shot(t, 'ios_01_welcome');
    await t.tap(find.byKey(const Key('style_pink')));
    await shot(t, 'ios_01b_welcome_pink');
    await t.tap(find.byKey(const Key('style_blue')));
    await wait(t);

    await t.tap(find.byKey(const Key('welcome_next')));
    await shot(t, 'ios_02_paywall');
    await t.tap(find.text('Monthly'));
    await shot(t, 'ios_03_paywall_monthly');
    await t.tap(find.byKey(const Key('paywall_close')));
    await shot(t, 'ios_04_home');

    await t.drag(find.byType(Scrollable).first, const Offset(0, -500));
    await shot(t, 'ios_05_home_scrolled');
    await t.tap(find.text('Squats'));
    await shot(t, 'ios_06_locked_move_paywall');
    await t.tap(find.byKey(const Key('paywall_close')));
    await wait(t);

    await t.tap(find.text('Week'));
    await shot(t, 'ios_07_week');
    await t.tap(find.text('Me'));
    await shot(t, 'ios_08_me');
    await t.tap(find.byKey(const Key('style_pink')));
    await shot(t, 'ios_08b_me_pink');
    await t.tap(find.text('Alarm'));
    await shot(t, 'ios_08c_home_pink');
    await t.tap(find.text('Me'));
    await wait(t);
    await t.tap(find.text('Alarm'));
    await wait(t);

    // Show the ringing screen, as it looks when the alarm goes off.
    final store = await Store.open();
    app.navigatorKey.currentState!.push(MaterialPageRoute<void>(
      builder: (_) => RingScreen(store: store, alarmId: mainAlarmId),
    ));
    await shot(t, 'ios_09_ringing');
    // Show the are-you-awake check too.
    app.navigatorKey.currentState!.push(MaterialPageRoute<void>(
      builder: (_) => RingScreen(store: store, alarmId: awakeCheckId),
    ));
    await shot(t, 'ios_10_awake_check');
    expect(t.takeException(), isNull);
    ErrorWidget.builder = errorBuilder;
  });
}
