import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fridge_restock/game_screen.dart';
import 'package:fridge_restock/main.dart';
import 'package:fridge_restock/services.dart';
import 'package:fridge_restock/shop_screen.dart';
import 'package:fridge_restock/state.dart';
import 'package:fridge_restock/home_screen.dart';

const outDir = String.fromEnvironment('SHOTS', defaultValue: '/tmp/fr_shots');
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
  await t.runAsync(() => Future.delayed(const Duration(milliseconds: 3000)));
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

Widget wrap(Services s, Widget home) => RepaintBoundary(key: shotKey, child: FridgeApp(services: s, home: home));

void main() {
  setUpAll(loadFonts);

  testWidgets('screens', (t) async {
    t.view.physicalSize = Size(shotW.toDouble(), shotH.toDouble()) * 3;
    t.view.devicePixelRatio = 3;
    final s = await services({'coins': 640, 'level': 12});
    await t.pumpWidget(wrap(s, HomeScreen(services: s)));
    await warm(t);
    await settle(t, frames: 5);
    await shot(t, '1_home');
    for (final lv in [1, 4, 12, 30, 5]) {
      await t.pumpWidget(wrap(s, GameScreen(key: ValueKey(lv), services: s, level: lv)));
      await warm(t);
      await settle(t, frames: 10);
      await shot(t, '2_level_$lv');
    }
    // play level 3: drag one food (picture mid-drag), then tap the rest
    await t.pumpWidget(wrap(s, GameScreen(key: const ValueKey('p1'), services: s, level: 3)));
    await warm(t);
    await settle(t, frames: 20);
    final st = t.state(find.byType(GameScreen)) as dynamic;
    final centers = List<Offset>.from(st.trayCenters as List);
    final first = centers.indexWhere((o) => o.dx >= 0);
    final lv = st.lv;
    final key = lv.queue[st.tray[first] as int] as String;
    final z = lv.zoneFor(key) as int;
    final target = (st.zoneRects as Map)[z] as Rect;
    final g = await t.startGesture(centers[first]);
    for (var i = 1; i <= 10; i++) {
      await g.moveTo(Offset.lerp(centers[first], target.center + const Offset(0, 40), i / 10)!);
      await settle(t, frames: 1);
    }
    await shot(t, '3_drag');
    await g.up();
    await settle(t, frames: 15);
    var guard = 0;
    while (!(st.over as bool) && guard++ < 80) {
      final cs = List<Offset>.from(st.trayCenters as List);
      final i = cs.indexWhere((o) => o.dx >= 0);
      if (i < 0) {
        await settle(t, frames: 5);
        continue;
      }
      await t.tapAt(cs[i]);
      await settle(t, frames: 3);
      if (guard == 6) await shot(t, '3_pop');
    }
    await warm(t);
    await settle(t, frames: 20);
    await shot(t, '4_win');
    await t.pumpWidget(wrap(s, ShopScreen(services: s)));
    await warm(t);
    await settle(t, frames: 5);
    await shot(t, '5_shop');
    await t.pumpWidget(wrap(s, ShopScreen(key: const ValueKey('th'), services: s, startOnThemes: true)));
    await warm(t);
    await settle(t, frames: 5);
    await shot(t, '6_fridges');
    await t.pumpWidget(const SizedBox());
  });
}

