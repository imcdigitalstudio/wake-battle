import 'dart:io';

import 'package:alarm/alarm.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wake_battle/alarms.dart';
import 'package:wake_battle/main.dart' as app;
import 'package:wake_battle/moves.dart';
import 'package:wake_battle/ring_screen.dart';
import 'package:wake_battle/store.dart';
import 'package:wake_battle/system_alarm.dart';

/// Runs the whole iPhone alarm flow on a test phone: the alarm opens the
/// app, the ring screen shows, it stays open past the "ring again" refresh,
/// the 10 second hold stops it, and the "Are you awake?" check works.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> wait(WidgetTester t, int ms) async {
    for (var i = 0; i < ms ~/ 100; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('alarm flow', (t) async {
    final errorBuilder = ErrorWidget.builder;
    final onError = FlutterError.onError;
    addTearDown(() {
      ErrorWidget.builder = errorBuilder;
      FlutterError.onError = onError;
    });

    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    final store = await Store.open();
    await store.setOnboarded();
    await store.saveAlarm(
      hour: 7,
      minute: 0,
      move: Move.smile,
      target: 5,
      enabled: true,
    );

    app.main();
    await wait(t, 6000);
    print('FLOW: app started');

    // Set the main alarm on the phone's alarm system (no crash, a mode back).
    final mode = await SystemAlarm.schedule(
      mainAlarmId,
      DateTime.now().add(const Duration(hours: 10)),
      'Wake up!',
      'Test',
    );
    print('FLOW: schedule mode=$mode');

    // The alarm went off and opened the app.
    SystemAlarm.fired.add(mainAlarmId);
    await wait(t, 4000);
    expect(find.byType(RingScreen), findsOneWidget);
    print('FLOW: ring screen open, ringing=${await Alarm.isRinging(mainAlarmId)}');

    // Stay on the ring screen past the 60 second "ring again" refresh.
    await wait(t, 65000);
    expect(find.byType(RingScreen), findsOneWidget);
    print('FLOW: still on ring screen after 65 s');

    // Hold the emergency stop for 11 seconds.
    final hold = find.textContaining('Emergency stop');
    expect(hold, findsOneWidget);
    final g = await t.startGesture(t.getCenter(hold));
    await wait(t, 11500);
    await g.up();
    await wait(t, 3000);
    expect(find.byType(RingScreen), findsNothing);
    print('FLOW: emergency stop closed the ring screen, '
        'ringing=${await Alarm.isRinging(mainAlarmId)}');

    // The awake check rings and one tap answers it.
    await scheduleAwakeCheck();
    SystemAlarm.fired.add(awakeCheckId);
    await wait(t, 4000);
    expect(find.byType(RingScreen), findsOneWidget);
    await t.tap(find.text("I'm awake"));
    await wait(t, 3000);
    expect(find.byType(RingScreen), findsNothing);
    print('FLOW: awake check answered');

    final path = await SystemAlarm.crashReportPath();
    print('FLOW: report at $path');
    if (path != null) {
      print('===== REPORT START =====');
      print(File(path).readAsStringSync());
      print('===== REPORT END =====');
    }
    expect(t.takeException(), isNull);
    print('FLOW: ALL DONE');
  });
}
