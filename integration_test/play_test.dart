import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pour_cafe/game_screen.dart';
import 'package:pour_cafe/levels.dart';
import 'package:pour_cafe/main.dart';
import 'package:pour_cafe/services.dart';
import 'package:pour_cafe/state.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Plays the game on a real phone or simulator: home, two levels, the shop.
Future<void> _wait(WidgetTester t, int ms) async {
  final end = DateTime.now().add(Duration(milliseconds: ms));
  while (DateTime.now().isBefore(end)) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump();
  }
}

Future<void> _play(WidgetTester t, int n) async {
  final state = t.state(find.byType(GameScreen)) as dynamic;
  final b = (state.board as Board).copy();
  final moves = solve(b, nodeLimit: 120000)!;
  for (final m in moves) {
    await t.tap(find.byKey(ValueKey('cup_${m.from}')));
    await _wait(t, 250);
    await t.tap(find.byKey(ValueKey('cup_${m.to}')));
    await _wait(t, 1300);
  }
  await _wait(t, 2000);
  expect(find.byKey(const Key('win_card')), findsOneWidget, reason: 'level $n won');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('play two levels and open the shop', (t) async {
    SharedPreferences.setMockInitialValues({});
    final s = Services(await GameState.load());
    await t.pumpWidget(PourCafeApp(services: s));
    await s.sfx.init();
    await _wait(t, 1500);
    expect(find.text('Play  Level 1'), findsOneWidget);
    await t.tap(find.byKey(const Key('play')));
    await _wait(t, 1500);
    await _play(t, 1);
    await t.tap(find.byKey(const Key('next')));
    await _wait(t, 2000);
    expect(find.text('Level 2'), findsWidgets);
    await _play(t, 2);
    await t.tap(find.byKey(const Key('next')));
    await _wait(t, 2000);
    await t.tap(find.byKey(const Key('back')));
    await _wait(t, 1200);
    await t.tap(find.byKey(const Key('shop')));
    await _wait(t, 1200);
    expect(find.text('Everything + No ads'), findsOneWidget);
    expect(s.state.level, 3);
  });
}
