@Tags(['shots'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:launch_away/main.dart';
import 'package:launch_away/services.dart';
import 'package:launch_away/state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'shots_test.dart' show loadFonts, settle, shot, shotKey;

/// Pictures of the game playing itself, for store screenshots.
/// flutter test --tags shots --run-skipped test/store_play_test.dart
///   --dart-define=DEMO=true --dart-define=AUTOPLAY=true --dart-define=START_LEVEL=1 --dart-define=DEMO_ONLY=N
/// Saves a picture in build/play/ every 0.1 s.
void main() {
  testWidgets('play', (t) async {
    await t.runAsync(loadFonts);
    final w = double.parse(Platform.environment['PLAY_W'] ?? '1320');
    final h = double.parse(Platform.environment['PLAY_H'] ?? '2868');
    t.view.physicalSize = Size(w, h);
    t.view.devicePixelRatio = double.parse(Platform.environment['PLAY_DPR'] ?? '3');
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({'tutorialDone': true});
    final s = Services(await GameState.load());
    await t.pumpWidget(RepaintBoundary(key: shotKey, child: LaunchAwayApp(services: s)));
    await settle(t, 1500);
    final secs = int.parse(Platform.environment['PLAY_SECS'] ?? '25');
    Directory('build/play').createSync(recursive: true);
    for (var i = 0; i < secs * 10; i++) {
      for (var k = 0; k < 3; k++) {
        await t.pump(const Duration(milliseconds: 33));
      }
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 5)));
      await shot(t, '../play/f${i.toString().padLeft(4, '0')}');
    }
  }, timeout: const Timeout(Duration(minutes: 30)));
}
