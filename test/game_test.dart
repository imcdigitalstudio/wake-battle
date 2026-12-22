import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pour_cafe/catalog.dart';
import 'package:pour_cafe/game_screen.dart';
import 'package:pour_cafe/levels.dart';
import 'package:pour_cafe/main.dart';
import 'package:pour_cafe/services.dart';
import 'package:pour_cafe/state.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Services> _services(Map<String, Object> prefs) async {
  SharedPreferences.setMockInitialValues(prefs);
  final st = await GameState.load();
  return Services(st);
}

Future<void> _wait(WidgetTester t, [int ms = 1200]) async {
  for (var i = 0; i < ms ~/ 50; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _open(WidgetTester t, Services s, int level, {Size size = const Size(390, 844)}) async {
  t.view.physicalSize = size * 3;
  t.view.devicePixelRatio = 3;
  await t.pumpWidget(PourCafeApp(services: s, home: GameScreen(services: s, levelNumber: level)));
  await _wait(t, 300);
}

Future<void> _playSolution(WidgetTester t, Level lv) async {
  final b = Board.start(lv.cups, lv.special);
  final moves = solve(b, nodeLimit: 120000)!;
  for (final m in moves) {
    await t.tap(find.byKey(ValueKey('cup_${m.from}')));
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(find.byKey(ValueKey('cup_${m.to}')));
    await _wait(t, 1100);
    b.pour(m.from, m.to);
  }
}

void main() {
  for (final size in const [Size(390, 844), Size(820, 1180), Size(360, 640)]) {
    testWidgets('win a level by pouring, at ${size.width.toInt()}x${size.height.toInt()}', (t) async {
      final s = await _services({'tutorialDone': true});
      await _open(t, s, 3, size: size);
      expect(t.takeException(), isNull);
      final lv = buildLevel(3);
      expect(find.byKey(const ValueKey('cup_0')), findsOneWidget);
      await _playSolution(t, lv);
      await _wait(t, 1500);
      expect(find.byKey(const Key('win_card')), findsOneWidget);
      expect(s.state.coins, Coins.start + Coins.win);
      expect(s.state.level, 4);
      expect(t.takeException(), isNull);
      t.view.reset();
    });
  }

  testWidgets('undo puts the drinks back', (t) async {
    final s = await _services({'tutorialDone': true});
    await _open(t, s, 5);
    final lv = buildLevel(5);
    final m = solve(Board.start(lv.cups, lv.special))!.first;
    await t.tap(find.byKey(ValueKey('cup_${m.from}')));
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(find.byKey(ValueKey('cup_${m.to}')));
    await _wait(t);
    final state = t.state(find.byType(GameScreen)) as dynamic;
    expect((state.board as Board).cups[m.from].length, lessThan(lv.cups[m.from].length));
    await t.tap(find.byKey(const Key('undo')));
    await _wait(t, 300);
    expect((state.board as Board).cups[m.from], lv.cups[m.from]);
    expect(s.state.coins, Coins.start); // first undos are free
    t.view.reset();
  });

  testWidgets('a wrong pour does nothing', (t) async {
    final s = await _services({'tutorialDone': true});
    await _open(t, s, 1);
    final state = t.state(find.byType(GameScreen)) as dynamic;
    final b = state.board as Board;
    // Find two full cups whose tops differ.
    int? a, c;
    for (var i = 0; i < b.cups.length; i++) {
      for (var j = 0; j < b.cups.length; j++) {
        if (i != j && b.cups[i].isNotEmpty && b.cups[j].length == cupSize && b.cups[i].last != b.cups[j].last) {
          a = i;
          c = j;
        }
      }
    }
    final before = b.cups.toString();
    await t.tap(find.byKey(ValueKey('cup_$a')));
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(find.byKey(ValueKey('cup_$c')));
    await _wait(t, 600);
    expect((state.board as Board).cups.toString(), before);
    t.view.reset();
  });

  testWidgets('extra cup costs coins and adds an empty cup', (t) async {
    final s = await _services({'tutorialDone': true});
    await _open(t, s, 8);
    final count = buildLevel(8).cups.length;
    await t.tap(find.byKey(const Key('extra')));
    await _wait(t, 400);
    expect(find.byKey(ValueKey('cup_$count')), findsOneWidget);
    expect(s.state.coins, Coins.start - Coins.extraCup);
    t.view.reset();
  });

  testWidgets('not enough coins shows the coins box', (t) async {
    final s = await _services({'tutorialDone': true, 'coins': 10});
    await _open(t, s, 8);
    await t.tap(find.byKey(const Key('extra')));
    await _wait(t, 400);
    expect(find.text('Not enough coins'), findsOneWidget);
    await t.tap(find.byKey(const Key('not_now')));
    await _wait(t, 400);
    expect(s.state.coins, 10);
    t.view.reset();
  });

  testWidgets('locked and frozen levels can be won', (t) async {
    for (final n in [25, 40, 48]) {
      final s = await _services({'tutorialDone': true, 'tip_locked': true, 'tip_frozen': true, 'tip_hidden': true});
      await _open(t, s, n);
      final lv = buildLevel(n);
      expect(lv.special, isNotEmpty, reason: 'level $n has a special cup');
      await _playSolution(t, lv);
      await _wait(t, 1500);
      expect(find.byKey(const Key('win_card')), findsOneWidget, reason: 'level $n');
      await t.pumpWidget(const SizedBox());
    }
    t.view.reset();
  });

  testWidgets('tapping a locked cup explains how to open it', (t) async {
    final s = await _services({'tutorialDone': true, 'tip_locked': true, 'tip_frozen': true, 'tip_hidden': true});
    await _open(t, s, 40);
    final lv = buildLevel(40);
    final i = lv.special.entries.firstWhere((e) => !e.value.frozen).key;
    await t.tap(find.byKey(ValueKey('cup_$i')));
    await t.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('to open this cup'), findsOneWidget);
    await _wait(t, 3000);
    t.view.reset();
  });

  testWidgets('home, shop and settings open', (t) async {
    final s = await _services({});
    t.view.physicalSize = const Size(390, 844) * 3;
    t.view.devicePixelRatio = 3;
    await t.pumpWidget(PourCafeApp(services: s));
    await _wait(t, 300);
    expect(find.text('Play  Level 1'), findsOneWidget);
    await t.tap(find.byKey(const Key('shop')));
    await _wait(t, 600);
    expect(find.text('Everything + No ads'), findsOneWidget);
    expect(find.text('Tall Glass'), findsOneWidget);
    await t.pageBack();
    await _wait(t, 600);
    await t.tap(find.byKey(const Key('settings')));
    await _wait(t, 600);
    expect(find.text('Sound'), findsOneWidget);
    t.view.reset();
  });

  testWidgets('hard levels show a tag and pay double coins', (t) async {
    final s = await _services({'tutorialDone': true, 'tip_hidden': true, 'tip_frozen': true, 'tip_locked': true});
    await _open(t, s, 20);
    expect(find.byKey(const Key('hard_tag')), findsOneWidget);
    await _playSolution(t, buildLevel(20));
    await _wait(t, 1500);
    expect(find.byKey(const Key('win_card')), findsOneWidget);
    expect(s.state.coins, Coins.start + Coins.hardWin);
    expect(s.state.weekServed, buildLevel(20).colors);
    t.view.reset();
  });

  testWidgets('a third win in a row gives a free hint, and restarting ends the streak', (t) async {
    final s = await _services({'tutorialDone': true, 'streak': 2});
    await _open(t, s, 3);
    await _playSolution(t, buildLevel(3));
    await _wait(t, 1500);
    expect(s.state.streak, 3);
    expect(s.state.freeHints, 1);
    expect(find.byKey(const Key('streak')), findsOneWidget);
    // Next level: a free hint costs no coins.
    final coins = s.state.coins;
    await t.pumpWidget(PourCafeApp(services: s, home: GameScreen(key: const ValueKey('l4'), services: s, levelNumber: 4)));
    await _wait(t, 300);
    expect(find.text('Free hint'), findsOneWidget);
    await t.tap(find.byKey(const Key('hint')));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    await _wait(t, 600);
    expect(s.state.freeHints, 0);
    expect(s.state.coins, coins);
    // Make a move, then restart: the streak ends.
    final m = solve(Board.start(buildLevel(4).cups, buildLevel(4).special), nodeLimit: 120000)!.first;
    await t.tap(find.byKey(ValueKey('cup_${m.from}')));
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(find.byKey(ValueKey('cup_${m.to}')));
    await _wait(t, 1100);
    await t.tap(find.byKey(const Key('restart')));
    await _wait(t, 300);
    expect(s.state.streak, 0);
    t.view.reset();
  });

  testWidgets('weekly goal prize opens once the goal is met', (t) async {
    final week = GameState.weekOf(DateTime.now());
    final s = await _services({'tutorialDone': true, 'week': week, 'weekServed': Coins.weeklyGoal});
    t.view.physicalSize = const Size(390, 844) * 3;
    t.view.devicePixelRatio = 3;
    await t.pumpWidget(PourCafeApp(services: s));
    await _wait(t, 600);
    expect(find.byKey(const Key('open_prize')), findsOneWidget);
    await t.tap(find.byKey(const Key('open_prize')));
    await _wait(t, 300);
    expect(s.state.coins, Coins.start + Coins.weeklyPrize);
    expect(find.byKey(const Key('open_prize')), findsNothing);
    expect(t.takeException(), isNull);
    t.view.reset();
  });
}
