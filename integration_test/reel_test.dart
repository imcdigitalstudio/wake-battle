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

/// Records Reels frame by frame at 30 frames a second, so they play smoothly.
/// Writes /tmp/reels/reelN.mp4 and /tmp/reels/reelN.txt (when each tap and pour happens).
const reels = [30, 121, 40, 150, 25, 402, 200, 300, 600, 900];
const movesShown = 8;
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
  testWidgets('record reels', (t) async {
    t.view.physicalSize = const Size(1080, 1920);
    t.view.devicePixelRatio = 3;
    SharedPreferences.setMockInitialValues({'tutorialDone': true, 'tip_hidden': true, 'tip_frozen': true, 'tip_locked': true, 'level': 30, 'best': 29, 'coins': 1240});
    final s = Services(await GameState.load());
    GameScreen.recordStep = 1 / fps;
    Directory('/tmp/reels').createSync(recursive: true);
    for (var i = 0; i < reels.length; i++) {
      final n = reels[i];
      await t.pumpWidget(RepaintBoundary(key: _key, child: PourCafeApp(services: s, home: GameScreen(key: ValueKey('reel$n'), services: s, levelNumber: n))));
      // Let the pictures load before recording.
      for (var k = 0; k < 20; k++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
        await t.pump();
      }
      final p = await Process.start('ffmpeg', ['-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgba', '-s', '1080x1920', '-r', '$fps', '-i', '-', '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '16', '-pix_fmt', 'yuv420p', '/tmp/reels/reel$i.mp4']);
      final r = _Rec(p, File('/tmp/reels/reel$i.txt').openWrite());
      await _frames(t, r, 60);
      final lv = buildLevel(n);
      final moves = solve(Board.start(lv.cups, lv.special), nodeLimit: 120000)!;
      for (final m in moves.take(movesShown)) {
        final a = t.getCenter(find.byKey(ValueKey('cup_${m.from}')));
        r.log.writeln('${r.frame} tap ${a.dx} ${a.dy}');
        await t.tap(find.byKey(ValueKey('cup_${m.from}')));
        await _frames(t, r, 18);
        final b = t.getCenter(find.byKey(ValueKey('cup_${m.to}')));
        r.log.writeln('${r.frame} tap ${b.dx} ${b.dy}');
        await t.tap(find.byKey(ValueKey('cup_${m.to}')));
        r.log.writeln('${r.frame} pour');
        await _frames(t, r, 48);
      }
      r.log.writeln('${r.frame} stop ${moves.length - movesShown}');
      await _frames(t, r, 75);
      r.log.writeln('${r.frame} end');
      await r.log.close();
      await p.stdin.close();
      await p.exitCode;
    }
    GameScreen.recordStep = null;
  });
}
