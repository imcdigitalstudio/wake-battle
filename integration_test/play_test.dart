import 'package:flutter_test/flutter_test.dart';
import 'package:fridge_restock/game_screen.dart';
import 'package:fridge_restock/main.dart';
import 'package:fridge_restock/services.dart';
import 'package:fridge_restock/state.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Plays the game on a real phone or simulator: home, two levels, the shop.
Future<void> _wait(WidgetTester t, int ms) async {
  final end = DateTime.now().add(Duration(milliseconds: ms));
  while (DateTime.now().isBefore(end)) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump();
  }
}

Future<void> _until(WidgetTester t, Finder f, {int ms = 30000}) async {
  final end = DateTime.now().add(Duration(milliseconds: ms));
  while (f.evaluate().isEmpty && DateTime.now().isBefore(end)) {
    await _wait(t, 100);
  }
}

Future<void> _solve(WidgetTester t) async {
  await _until(t, find.byKey(const ValueKey('box_0')));
  await _wait(t, 500);
  final st = t.state(find.byType(GameScreen)) as dynamic;
  final moves = List.of((st.board as dynamic).solution as List);
  final plan = (st.board as dynamic).copy();
  for (final m in moves) {
    final food = plan.boxes[m.fromBox].front[m.fromSlot];
    plan.apply(m);
    final slot = (st.board as dynamic).boxes[m.fromBox].front.indexOf(food);
    await t.tap(find.byKey(ValueKey('item_${m.fromBox}_$slot')));
    await _wait(t, 200);
    await t.tap(find.byKey(ValueKey('box_${m.toBox}')));
    await _wait(t, 450);
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('play two levels and open the shop', (t) async {
    SharedPreferences.setMockInitialValues({});
    final s = Services(await GameState.load());
    await t.pumpWidget(FridgeApp(services: s));
    await s.sfx.init();
    await _until(t, find.byKey(const ValueKey('play')));
    await t.tap(find.byKey(const ValueKey('play')));
    await _solve(t);
    await _until(t, find.byKey(const ValueKey('next')));
    expect(find.byKey(const ValueKey('next')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('next')));
    await _solve(t);
    await _until(t, find.byKey(const ValueKey('next')));
    expect(s.state.level, 3);
    await t.tap(find.byKey(const ValueKey('next')));
    // let the next level finish opening before going home
    await _wait(t, 2500);
    await _until(t, find.byKey(const ValueKey('box_0')));
    await t.tap(find.byKey(const ValueKey('home')));
    await _wait(t, 1500);
    await _until(t, find.byKey(const ValueKey('shop')));
    await t.tap(find.byKey(const ValueKey('shop')));
    await _until(t, find.text('VIP Pack'));
    expect(find.text('VIP Pack'), findsOneWidget);
  });
}
