@Tags(['reels'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:label_light/demo.dart';
import 'package:label_light/screens/photo_screen.dart';
import 'package:label_light/screens/scan_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

/// Records the real app screens, frame by frame, for the Reels.
/// flutter test --tags reels test/reel_frames_test.dart
/// Saves build/reel_frames/<clip>/f0000.png ... at 30 frames a second.
void main() {
  Future<void> frame(WidgetTester t, String dir, int i) async {
    final b = t.renderObject(find.byKey(shotKey)) as RenderRepaintBoundary;
    final img = await t.runAsync(() async {
      final im = await b.toImage(pixelRatio: t.view.devicePixelRatio);
      return (await im.toByteData(format: ui.ImageByteFormat.png))!;
    });
    File('$dir/f${i.toString().padLeft(4, '0')}.png').writeAsBytesSync(img!.buffer.asUint8List());
  }

  Future<int> record(WidgetTester t, String dir, int start, double secs, {void Function(int k, int n)? each}) async {
    final n = (secs * 30).round();
    for (var k = 0; k < n; k++) {
      each?.call(k, n);
      await t.pump(const Duration(milliseconds: 33));
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 2)));
      await frame(t, dir, start + k);
    }
    return start + n;
  }

  Future<void> scrollResult(WidgetTester t, double to, int k, int n) async {
    final s = find.byType(Scrollable);
    if (s.evaluate().isEmpty) return;
    final pos = t.state<ScrollableState>(s.first).position;
    final x = k / (n - 1);
    final e = x < 0.5 ? 2 * x * x : 1 - 2 * (1 - x) * (1 - x);
    pos.jumpTo((to * e).clamp(0, pos.maxScrollExtent));
  }

  final only = Platform.environment['CLIP'];
  final codes = {
    'gummies': '0000000000017', 'icecream': '0000000000024', 'chips': '0000000000031', 'puffs': '0000000000048',
    'choco': '0000000000055', 'yogurt': '0000000000062', 'pizza': '0000000000079', 'mallow': '0000000000093',
    'jerky': '0000000000116',
  };
  for (final e in codes.entries) {
    if (only != null && only != e.key) continue;
    testWidgets('clip ${e.key}', (t) async {
      final dir = 'build/reel_frames/${e.key}';
      Directory(dir).createSync(recursive: true);
      await startApp(t, prefs: {'onboarded': true, 'checks': ['halal', 'health', 'vegetarian']});
      t.view.physicalSize = const Size(804, 1748);
      t.view.devicePixelRatio = 2;
      await settle(t, 600);
      final nav = Navigator.of(t.element(find.text('Scan barcode')));
      nav.push(MaterialPageRoute(builder: (_) => ScanScreen(demoBarcode: e.value)));
      var i = await record(t, dir, 0, 1.9);
      i = await record(t, dir, i, 2.6);
      i = await record(t, dir, i, 3.4, each: (k, n) => scrollResult(t, 520, k, n));
      await record(t, dir, i, 1.2);
    }, timeout: const Timeout(Duration(minutes: 20)));
  }

  if (only == null || only == 'photo') {
    testWidgets('clip photo', (t) async {
      const dir = 'build/reel_frames/photo';
      Directory(dir).createSync(recursive: true);
      await startApp(t, prefs: {'onboarded': true});
      t.view.physicalSize = const Size(804, 1748);
      t.view.devicePixelRatio = 2;
      await settle(t, 600);
      final nav = Navigator.of(t.element(find.text('Scan barcode')));
      nav.push(MaterialPageRoute(builder: (_) => PhotoScreen(demoText: demoProducts.first.ingredients.toUpperCase())));
      var i = await record(t, dir, 0, 2.4);
      await t.tap(find.byKey(const Key('check_text')));
      i = await record(t, dir, i, 3.0);
      await record(t, dir, i, 2.4, each: (k, n) => scrollResult(t, 320, k, n));
    }, timeout: const Timeout(Duration(minutes: 20)));
  }

  if (only == null || only == 'home') {
    testWidgets('clip home', (t) async {
      const dir = 'build/reel_frames/home';
      Directory(dir).createSync(recursive: true);
      await startApp(t, prefs: {'onboarded': true});
      t.view.physicalSize = const Size(804, 1748);
      t.view.devicePixelRatio = 2;
      await settle(t, 600);
      await record(t, dir, 0, 2.0);
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
