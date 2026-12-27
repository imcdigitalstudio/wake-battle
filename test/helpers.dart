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

Future<void> shot(WidgetTester t, String name) async {
  final b = t.renderObject(find.byKey(shotKey)) as RenderRepaintBoundary;
  final img = await t.runAsync(() async {
    final i = await b.toImage(pixelRatio: t.view.devicePixelRatio);
    return (await i.toByteData(format: ui.ImageByteFormat.png))!;
  });
  Directory('build/shots').createSync(recursive: true);
  File('build/shots/$name.png').writeAsBytesSync(img!.buffer.asUint8List());
}
