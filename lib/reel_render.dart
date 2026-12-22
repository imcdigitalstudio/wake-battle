import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Frame-by-frame recording for Reels, used only by the desktop recorder
/// (built with --dart-define=RENDER=/path/out.mp4). The game never uses it.
class ReelRecorder {
  ReelRecorder(this.out);
  final String out;
  Process? _ff;
  int frames = 0;
  bool busy = false;

  Future<void> start() async {
    _ff = await Process.start('ffmpeg', [
      '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgba', '-s', '1080x1920', '-r', '30', '-i', '-',
      '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '15', '-pix_fmt', 'yuv420p', out,
    ]);
    _ff!.stderr.listen((d) => stderr.add(d));
  }

  Future<void> capture(GlobalKey key) async {
    final ff = _ff;
    final b = key.currentContext?.findRenderObject();
    if (ff == null || b is! RenderRepaintBoundary) {
      busy = false;
      return;
    }
    busy = true;
    final img = await b.toImage(pixelRatio: 1080 / b.size.width);
    final data = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
    img.dispose();
    if (data != null && img.width == 1080 && img.height == 1920) {
      ff.stdin.add(data.buffer.asUint8List());
      await ff.stdin.flush();
    }
    frames++;
    busy = false;
  }

  Future<void> finish() async {
    final ff = _ff;
    if (ff == null) return;
    await ff.stdin.close();
    await ff.exitCode;
    exit(0);
  }
}
