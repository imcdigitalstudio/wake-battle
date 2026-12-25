import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:snowball_smash/main.dart';
import 'package:snowball_smash/services.dart';
import 'package:snowball_smash/state.dart';

/// Plays the game on a real phone or simulator: title, two rolls, an upgrade, the shop.
Future<void> _wait(WidgetTester t, int ms) async {
  final end = DateTime.now().add(Duration(milliseconds: ms));
  while (DateTime.now().isBefore(end)) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump();
  }
}

Future<void> _until(WidgetTester t, Finder f, {int ms = 60000}) async {
  final end = DateTime.now().add(Duration(milliseconds: ms));
  while (f.evaluate().isEmpty && DateTime.now().isBefore(end)) {
    await _wait(t, 100);
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('play two rolls, upgrade and open the shop', (t) async {
    SharedPreferences.setMockInitialValues({});
    final s = Services(await GameState.load());
    await t.pumpWidget(SnowballApp(services: s));
    await s.sfx.init();
    await _until(t, find.byKey(const ValueKey('start')));
    await t.tap(find.byKey(const ValueKey('start')));
    for (var run = 0; run < 2; run++) {
      await _until(t, find.byKey(const ValueKey('play')));
      await _wait(t, 600);
      await t.tap(find.byKey(const ValueKey('play')));
      await _wait(t, 900);
      await t.tapAt(t.getCenter(find.byType(Scaffold).first));
      await _until(t, find.byKey(const ValueKey('collect')));
      expect(find.byKey(const ValueKey('collect')), findsOneWidget);
      await _wait(t, 500);
      await t.tap(find.byKey(const ValueKey('collect')));
    }
    await _until(t, find.byKey(const ValueKey('play')));
    expect(s.state.runs, 2);
    expect(s.state.coins, greaterThan(0));
    final before = s.state.level('launch');
    await t.tap(find.byKey(const ValueKey('up_launch')));
    await _wait(t, 600);
    // enough coins: the upgrade is bought; not enough: a pop-up offers a video
    if (s.state.level('launch') == before && find.byIcon(Icons.close).evaluate().isNotEmpty) {
      await t.tap(find.byIcon(Icons.close));
      await _wait(t, 500);
    }
    await t.tap(find.byKey(const ValueKey('shop')));
    await _until(t, find.text('VIP Pack'));
    expect(find.text('VIP Pack'), findsOneWidget);
  });
}
