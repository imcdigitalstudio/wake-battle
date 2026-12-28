import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Real fonts, so text has its true width in tests and pictures.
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

final shotKey = GlobalKey();

/// Decodes every picture on screen, so photos show in test pictures.
Future<void> loadImages(WidgetTester t) async {
  for (var round = 0; round < 2; round++) {
    final elements = find.byType(Image).evaluate().toList();
    await t.runAsync(() async {
      for (final e in elements) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> shot(WidgetTester t, String name) async {
  await loadImages(t);
  final b = t.renderObject(find.byKey(shotKey)) as RenderRepaintBoundary;
  final img = await t.runAsync(() async {
    final i = await b.toImage(pixelRatio: t.view.devicePixelRatio);
    return (await i.toByteData(format: ui.ImageByteFormat.png))!;
  });
  Directory('build/shots').createSync(recursive: true);
  File('build/shots/$name.png').writeAsBytesSync(img!.buffer.asUint8List());
}
