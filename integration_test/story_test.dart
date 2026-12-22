import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pour_cafe/game_screen.dart';
import 'package:pour_cafe/levels.dart';
import 'package:pour_cafe/main.dart';
import 'package:pour_cafe/services.dart';
import 'package:pour_cafe/state.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Records the "impossible order" story Reel: level 127 solved fast, frame by frame.
/// Writes /tmp/story/story.mp4 and /tmp/story/story.txt.
const level = 127;
const fps = 30;
final _key = GlobalKey();

class _Rec {
  _Rec(this.p, this.log);
  final Process p;
  final IOSink log;
  int frame = 0;
}

Future<void> _frames(WidgetTester t, _Rec r, int n) async {
  for (var i = 0; i < n; i++) {
    await t.pump();
    await t.runAsync(() async {
      final b = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final img = await b.toImage(pixelRatio: 3);
      final data = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
      img.dispose();
      r.p.stdin.add(data!.buffer.asUint8List());
      await r.p.stdin.flush();
    });
    r.frame++;
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('record story', (t) async {
    t.view.physicalSize = const Size(1080, 1920);
    t.view.devicePixelRatio = 3;
    SharedPreferences.setMockInitialValues({'tutorialDone': true, 'tip_hidden': true, 'tip_frozen': true, 'tip_locked': true, 'level': level, 'best': level - 1, 'coins': 1240});
    final s = Services(await GameState.load());
    // Three times faster than normal play.
    GameScreen.recordStep = 3 / fps;
    Directory('/tmp/story').createSync(recursive: true);
    await t.pumpWidget(RepaintBoundary(key: _key, child: PourCafeApp(services: s, home: GameScreen(key: const ValueKey('story'), services: s, levelNumber: level))));
    for (var k = 0; k < 20; k++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
      await t.pump();
    }
    final p = await Process.start('ffmpeg', ['-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgba', '-s', '1080x1920', '-r', '$fps', '-i', '-', '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '16', '-pix_fmt', 'yuv420p', '/tmp/story/story.mp4']);
    final r = _Rec(p, File('/tmp/story/story.txt').openWrite());
    await _frames(t, r, 10);
    final lv = buildLevel(level);
    final moves = solve(Board.start(lv.cups, lv.special), nodeLimit: 120000)!;
    for (final m in moves) {
      await t.tap(find.byKey(ValueKey('cup_${m.from}')));
      await _frames(t, r, 3);
      await t.tap(find.byKey(ValueKey('cup_${m.to}')));
      r.log.writeln('${r.frame} pour');
      // Wait until the pour has landed and the cup is back.
      var k = 0;
      while (k < 30 && (k < 10 || find.byKey(ValueKey('cup_${m.from}')).evaluate().isEmpty)) {
        await _frames(t, r, 1);
        k++;
      }
    }
    r.log.writeln('${r.frame} solved');
    for (var k = 0; k < 40; k++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await _frames(t, r, 1);
      if (find.byKey(const Key('win_card')).evaluate().isNotEmpty) break;
    }
    r.log.writeln('${r.frame} win');
    await _frames(t, r, 45);
    r.log.writeln('${r.frame} end');
    await r.log.close();
    await p.stdin.close();
    await p.exitCode;
    GameScreen.recordStep = null;
  });
}
