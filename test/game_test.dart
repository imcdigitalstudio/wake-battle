import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:launch_away/catalog.dart';
import 'package:launch_away/home_screen.dart';
import 'package:launch_away/levels.dart';
import 'package:launch_away/main.dart';
import 'package:launch_away/services.dart';
import 'package:launch_away/state.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Services> services([Map<String, Object> prefs = const {}]) async {
  SharedPreferences.setMockInitialValues(prefs);
  return Services(await GameState.load());
}

Offset cellCenter(WidgetTester t, Level l, Rocket r) {
  final box = t.getRect(find.byKey(const Key('board')));
  final pad = box.width > 600 ? 40.0 : 16.0;
  final cell = min(min((box.width - pad * 2) / l.cols, (box.height - pad * 2) / l.rows), 130.0);
  final left = box.left + (box.width - cell * l.cols) / 2, top = box.top + (box.height - cell * l.rows) / 2;
  return Offset(left + (r.c + 0.5) * cell, top + (r.r + 0.5) * cell);
}

Future<void> frames(WidgetTester t, [int n = 30]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 16));
  }
}

Future<void> loadImages(WidgetTester t) async {
  for (var i = 0; i < 20; i++) {
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 200)));
    await frames(t, 2);
  }
}

void main() {
  testWidgets('play level 1 and 2 by tapping rockets, then win', (t) async {
    t.view.physicalSize = const Size(1179, 2556);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final s = await services();
    await t.pumpWidget(LaunchAwayApp(services: s));
    await frames(t, 5);
    expect(find.text('Launch Away'), findsOneWidget);
    await t.tap(find.byKey(const Key('play')));
    await frames(t, 30);
    await loadImages(t);
    for (final n in [1, 2]) {
      final l = makeLevel(n);
      for (final r in solve(l.rows, l.cols, l.rockets)!) {
        await t.tapAt(cellCenter(t, l, r));
        await frames(t, 60);
      }
      await frames(t, 90);
      expect(find.byKey(const Key('win_card')), findsOneWidget, reason: 'won level $n');
      await t.tap(find.byKey(const Key('result_primary')));
      await frames(t, 20);
    }
    expect(s.state.level, 3);
    expect(find.text('Level 3'), findsOneWidget);
  });

  testWidgets('3 bumps lose the level', (t) async {
    t.view.physicalSize = const Size(1179, 2556);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final s = await services({'level': 40, 'tutorialDone': true});
    await t.pumpWidget(MaterialApp(home: HomeScreen(services: s)));
    await t.tap(find.byKey(const Key('play')));
    await frames(t, 30);
    await loadImages(t);
    final l = makeLevel(40);
    final blocked = l.rockets.firstWhere((r) => !canFly(l.rows, l.cols, l.rockets, r));
    for (var i = 0; i < 3; i++) {
      await t.tapAt(cellCenter(t, l, blocked));
      await frames(t, 45);
    }
    expect(find.byKey(const Key('lose_card')), findsOneWidget);
    await t.tap(find.byKey(const Key('result_primary')));
    await frames(t, 10);
    expect(find.byKey(const Key('lose_card')), findsNothing);
  });

  testWidgets('tablet size shows the board and tools', (t) async {
    t.view.physicalSize = const Size(2048, 2732);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final s = await services({'level': 300, 'tutorialDone': true});
    await t.pumpWidget(LaunchAwayApp(services: s));
    await t.tap(find.byKey(const Key('play')));
    await frames(t, 30);
    expect(find.byKey(const Key('tool_hint')), findsOneWidget);
    await t.tap(find.byKey(const Key('tool_hint')));
    await frames(t, 5);
    expect(s.state.hints, 2);
    await t.tap(find.byKey(const Key('tool_shuffle')));
    await frames(t, 5);
    expect(s.state.shuffles, 2);
  });

  testWidgets('shop shows deals, rockets and backgrounds', (t) async {
    t.view.physicalSize = const Size(1179, 2556);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final s = await services();
    await t.pumpWidget(LaunchAwayApp(services: s));
    await t.tap(find.byKey(const Key('shop')));
    await frames(t, 30);
    expect(find.text('Everything + No ads'), findsOneWidget);
    expect(find.text(r'$10.99'), findsOneWidget);
    expect(find.text(r'$9.99'), findsOneWidget);
    expect(find.text(r'$2.99'), findsOneWidget);
    expect(find.text('In use'), findsOneWidget);
    await t.tap(find.byKey(const Key('tab_backgrounds')));
    await frames(t, 10);
    expect(find.text('Night Space'), findsOneWidget);
    // A bought item can be used.
    await s.state.grant(backgrounds[1].productId);
    await frames(t, 5);
    expect(find.text('Use'), findsWidgets);
  });

  test('buying everything removes ads and opens all items', () async {
    final s = await services();
    expect(s.state.ownsSkin(rocketSkins[1]), isFalse);
    await s.state.grant(Products.everything);
    expect(s.state.noAds, isTrue);
    expect(rocketSkins.every(s.state.ownsSkin), isTrue);
    expect(backgrounds.every(s.state.ownsBackground), isTrue);
  });

  test('every rocket picture and background file exists', () async {
    final files = <String>{
      for (final k in rocketSkins)
        for (var c = 0; c < colorCount; c++) k.image(c),
      for (final b in backgrounds) b.image,
    };
    for (final f in files) {
      expect(await rootBundleExists(f), isTrue, reason: f);
    }
  });
}

Future<bool> rootBundleExists(String path) async {
  try {
    await rootBundle.load(path);
    return true;
  } catch (_) {
    return false;
  }
}
