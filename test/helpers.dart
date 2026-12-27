import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:label_light/app_state.dart';
import 'package:label_light/main.dart';
import 'package:label_light/store.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> loadFonts() async {
  final loader = FontLoader('Inter');
  for (final w in ['SemiBold', 'Bold', 'ExtraBold', 'Black']) {
    loader.addFont(rootBundle.load('assets/fonts/Inter-$w.otf'));
  }
  await loader.load();
  final icons = FontLoader('MaterialIcons');
  icons.addFont(File('${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
      .readAsBytes()
      .then((b) => ByteData.view(b.buffer)));
  await icons.load();
}

Future<void> settle(WidgetTester t, [int ms = 1200]) async {
  for (var i = 0; i < ms ~/ 50; i++) {
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 10)));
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

Future<AppState> startApp(WidgetTester t, {Map<String, Object> prefs = const {}}) async {
  await t.runAsync(loadFonts);
  t.view.physicalSize = const Size(1206, 2622);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues(prefs);
  final app = AppState(AppStore(await SharedPreferences.getInstance()));
  await t.pumpWidget(RepaintBoundary(key: shotKey, child: AppHolder(app: app)));
  return app;
}

class AppHolder extends StatelessWidget {
  const AppHolder({super.key, required this.app});
  final AppState app;
  @override
  Widget build(BuildContext context) => LabelLightApp(app: app);
}
