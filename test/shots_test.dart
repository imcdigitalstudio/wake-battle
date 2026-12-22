@Tags(['shots'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:launch_away/catalog.dart';
import 'package:launch_away/main.dart';
import 'package:launch_away/services.dart';
import 'package:launch_away/state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Saves real-looking pictures of the screens to build/shots/.
/// Run with: flutter test --tags shots
Future<void> loadFonts() async {
  final loader = FontLoader('Inter');
  for (final w in ['SemiBold', 'Bold', 'ExtraBold', 'Black']) {
    loader.addFont(rootBundle.load('assets/fonts/Inter-$w.otf'));
  }
  await loader.load();
  final icons = FontLoader('MaterialIcons');
  icons.addFont(File('${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf').readAsBytes().then((b) => ByteData.view(b.buffer)));
  await icons.load();
}

Future<void> settle(WidgetTester t, [int ms = 1500]) async {
  for (var i = 0; i < ms ~/ 50; i++) {
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

final shotKey = GlobalKey();

Future<void> shot(WidgetTester t, String name) async {
  final b = t.renderObject(find.byKey(shotKey)) as RenderRepaintBoundary;
  final img = await t.runAsync(() async {
    final i = await b.toImage(pixelRatio: t.view.devicePixelRatio);
    return (await i.toByteData(format: ui.ImageByteFormat.png))!;
  });
  Directory('build/shots').createSync(recursive: true);
  File('build/shots/$name.png').writeAsBytesSync(img!.buffer.asUint8List());
}

void main() {
  for (final size in [const Size(1290, 2796), const Size(2048, 2732)]) {
    final tag = size.width > 1500 ? 'tablet' : 'phone';
    testWidgets('screens $tag', (t) async {
      await t.runAsync(loadFonts);
      t.view.physicalSize = size;
      t.view.devicePixelRatio = tag == 'tablet' ? 2 : 3;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({'level': int.parse(Platform.environment['SHOT_LEVEL'] ?? '60'), 'tutorialDone': true, 'bg': Platform.environment['SHOT_BG'] ?? backgrounds.first.id, 'skin': Platform.environment['SHOT_SKIN'] ?? rocketSkins.first.id, if (Platform.environment['SHOT_GIFT'] != null) 'giftDay': '2000-1-1'});
      final s = Services(await GameState.load());
      await t.pumpWidget(RepaintBoundary(key: shotKey, child: LaunchAwayApp(services: s)));
      await settle(t);
      if (Platform.environment['SHOT_GIFT'] != null) {
        await shot(t, '${tag}_0_gift');
        await t.tap(find.byKey(const Key('gift_collect')));
        await settle(t);
      }
      await shot(t, '${tag}_1_home');
      await t.tap(find.byKey(const Key('play')));
      await settle(t, 2500);
      await shot(t, '${tag}_2_game');
      Navigator.of(t.element(find.byKey(const Key('board')))).pop();
      await settle(t);
      await t.tap(find.byKey(const Key('shop')));
      await settle(t, 2000);
      await shot(t, '${tag}_3_shop');
    });
  }
}
