import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:snowball_smash/game_screen.dart';
import 'package:snowball_smash/main.dart';
import 'package:snowball_smash/services.dart';
import 'package:snowball_smash/shop_screen.dart';
import 'package:snowball_smash/state.dart';
import 'package:snowball_smash/title_screen.dart';

const outDir = String.fromEnvironment('SHOTS', defaultValue: '/tmp/ss_shots');
const shotW = int.fromEnvironment('SHOT_W', defaultValue: 390);
const shotH = int.fromEnvironment('SHOT_H', defaultValue: 844);

Future<void> loadFonts() async {
  final l = FontLoader('Inter');
  for (final w in ['SemiBold', 'Bold', 'ExtraBold', 'Black']) {
    l.addFont(rootBundle.load('assets/fonts/Inter-$w.otf'));
  }
  await l.load();
  final m = FontLoader('MaterialIcons');
  final f = File('${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (f.existsSync()) {
    m.addFont(Future.value(ByteData.view(f.readAsBytesSync().buffer)));
    await m.load();
  }
}

final shotKey = GlobalKey();

Future<void> shot(WidgetTester t, String name) async {
  await t.runAsync(() async {
    final ro = shotKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final img = await ro.toImage(pixelRatio: 3);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(outDir).createSync(recursive: true);
    File('$outDir/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> settle(WidgetTester t, {int frames = 30, int ms = 33}) async {
  for (var i = 0; i < frames; i++) {
    await t.pump(Duration(milliseconds: ms));
  }
}

Future<void> warm(WidgetTester t) async {
  await t.runAsync(() => Future.delayed(const Duration(milliseconds: 1500)));
  for (final e in find.byType(Image).evaluate()) {
    final w = e.widget as Image;
    await t.runAsync(() => precacheImage(w.image, e));
  }
  await t.pump();
}

Future<Services> services(Map<String, Object> prefs) async {
  SharedPreferences.setMockInitialValues(prefs);
  return Services(await GameState.load());
}

Widget wrap(Services s, Widget home) => RepaintBoundary(key: shotKey, child: SnowballApp(services: s, home: home));

void main() {
  setUpAll(loadFonts);

  testWidgets('screens', (t) async {
    t.view.physicalSize = Size(shotW.toDouble(), shotH.toDouble()) * 3;
    t.view.devicePixelRatio = 3;
    final s = await services({'coins': 1250, 'up_launch': 2, 'up_size': 1});
    await t.pumpWidget(wrap(s, TitleScreen(services: s)));
    await warm(t);
    await settle(t, frames: 5);
    await shot(t, '1_title');

    await t.pumpWidget(wrap(s, GameScreen(services: s)));
    await warm(t);
    await settle(t, frames: 40);
    await warm(t);
    await settle(t, frames: 5);
    await shot(t, '2_hub');

    await t.tap(find.byKey(const ValueKey('play')));
    await settle(t, frames: 20);
    await shot(t, '3_aim');
    // wait for the needle to be high, then tap
    await settle(t, frames: 8);
    await t.tapAt(const Offset(200, 400));
    for (var i = 0; i < 6; i++) {
      await settle(t, frames: 30);
      await shot(t, '4_roll_$i');
    }
    var guard = 0;
    while (find.byKey(const ValueKey('collect')).evaluate().isEmpty && guard++ < 60) {
      await settle(t, frames: 30);
    }
    await warm(t);
    await settle(t, frames: 10);
    await shot(t, '5_results');

    await t.pumpWidget(wrap(s, ShopScreen(services: s)));
    await warm(t);
    await settle(t, frames: 5);
    await shot(t, '6_shop');
    await t.pumpWidget(wrap(s, ShopScreen(key: const ValueKey('b'), services: s, startOnBalls: true)));
    await warm(t);
    await settle(t, frames: 5);
    await shot(t, '7_balls');
    await t.pumpWidget(const SizedBox());
  });
}
