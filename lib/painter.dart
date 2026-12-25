import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'catalog.dart';
import 'sim.dart';

/// Loads the item pictures once, for drawing on the canvas.
class ImageBank {
  final Map<String, ui.Image> _m = {};
  bool ready = false;

  static const files = [
    'package', 'ice', 'wood', 'brick', 'rock', 'coin', 'gem_stone', 'evergreen_tree', 'snowflake', 'glowing_star', 'trophy',
  ];

  Future<void> load() async {
    for (final f in files) {
      try {
        final data = await rootBundle.load('assets/items/$f.png');
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List(), targetWidth: 160);
        _m[f] = (await codec.getNextFrame()).image;
      } catch (_) {}
    }
    ready = true;
  }

  ui.Image? operator [](String name) => _m[name];
  ui.Image? forPath(String path) => _m[path.split('/').last.replaceAll('.png', '')];
}

class Particle {
  Particle({required this.x, required this.y, required this.vx, required this.vy, required this.color, required this.size, this.life = 1, this.spin = 0, this.square = false, this.gravity = 1});
  double x, y, vx, vy;
  final Color color;
  double size;
  double life;
  final double maxLife = 1;
  double age = 0;
  double angle = 0;
  final double spin;
  final bool square;
  final double gravity;
}

class FloatText {
  FloatText(this.text, this.x, this.y, {this.color = Colors.white, this.size = 22});
  final String text;
  final double x, y;
  final Color color;
  final double size;
  double age = 0;
}

/// Where the camera looks.
class Camera {
  double x = 0, y = 0, zoom = 1;
}

/// Draws the hill, the ball and everything on it.
class ScenePainter extends CustomPainter {
  ScenePainter({
    required this.sim,
    required this.cam,
    required this.images,
    required this.skin,
    required this.particles,
    required this.texts,
    required this.bestMetres,
    required this.shake,
    required this.time,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final RunSim sim;
  final Camera cam;
  final ImageBank images;
  final BallSkin skin;
  final List<Particle> particles;
  final List<FloatText> texts;
  final int bestMetres;
  final Offset shake;
  final double time;

  World get world => sim.world;

  static const anchorX = 0.34;
  static const anchorY = 0.5;

  @override
  void paint(Canvas canvas, Size size) {
    _sky(canvas, size);
    _far(canvas, size);
    canvas.save();
    canvas.translate(size.width * anchorX + shake.dx, size.height * anchorY + shake.dy);
    canvas.scale(cam.zoom);
    canvas.translate(-cam.x, -cam.y);
    final left = cam.x - size.width * anchorX / cam.zoom - 60;
    final right = cam.x + size.width * (1 - anchorX) / cam.zoom + 60;
    final bottom = cam.y + size.height * (1 - anchorY) / cam.zoom + 40;
    _trees(canvas, left, right);
    _ground(canvas, left, right, bottom);
    _markers(canvas, left, right);
    _pickups(canvas, left, right);
    _obstacles(canvas, left, right);
    _ball(canvas);
    _particles(canvas);
    _texts(canvas);
    canvas.restore();
    if (sim.speed > 760 && !sim.over) _speedLines(canvas, size);
  }

  void _sky(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, size.height), [world.skyTop, world.skyBottom]));
    if (world.night) {
      final rnd = Random(5);
      final p = Paint()..color = Colors.white;
      for (var i = 0; i < 70; i++) {
        final sx = rnd.nextDouble() * size.width;
        final sy = rnd.nextDouble() * size.height * 0.55;
        final tw = 0.5 + 0.5 * sin(time * 2 + i);
        p.color = Colors.white.withValues(alpha: 0.35 + 0.6 * tw);
        canvas.drawCircle(Offset(sx, sy), 0.8 + rnd.nextDouble() * 1.4, p);
      }
      // aurora
      for (var k = 0; k < 3; k++) {
        final path = Path();
        final base = size.height * (0.16 + k * 0.07);
        path.moveTo(0, base);
        for (var x = 0.0; x <= size.width; x += 12) {
          path.lineTo(x, base + sin(x / 90 + time * 0.6 + k) * 22 + sin(x / 37 + k * 2) * 6);
        }
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 26 - k * 6
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14)
            ..color = [const Color(0x6633FF9E), const Color(0x5539D7FF), const Color(0x44A87CFF)][k],
        );
      }
      canvas.drawCircle(Offset(size.width * 0.8, size.height * 0.12), 26, Paint()..color = const Color(0xFFF7F3DA));
    } else {
      final sun = Offset(size.width * 0.82, size.height * 0.12);
      canvas.drawCircle(sun, 70, Paint()..color = Colors.white.withValues(alpha: 0.22)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 30));
      canvas.drawCircle(sun, 30, Paint()..color = const Color(0xFFFFF7D6));
      // soft clouds
      final cp = Paint()..color = Colors.white.withValues(alpha: 0.75);
      for (var i = 0; i < 4; i++) {
        final cx = ((i * 260 - cam.x * 0.03 - time * 6) % (size.width + 300)) - 150;
        final cy = size.height * (0.08 + 0.07 * (i % 3));
        canvas.drawOval(Rect.fromCenter(center: Offset(cx, cy), width: 120, height: 34), cp);
        canvas.drawOval(Rect.fromCenter(center: Offset(cx + 30, cy - 12), width: 70, height: 36), cp);
      }
    }
  }

  void _far(Canvas canvas, Size size) {
    // far mountains, moving slowly
    for (var layer = 0; layer < 2; layer++) {
      final speed = layer == 0 ? 0.04 : 0.11;
      final color = layer == 0 ? world.far : world.near;
      final base = size.height * (layer == 0 ? 0.42 : 0.52) - (cam.y * speed * 0.3).clamp(-80.0, 200.0);
      final path = Path()..moveTo(0, size.height);
      final off = cam.x * speed;
      for (var x = 0.0; x <= size.width + 10; x += 10) {
        final u = x + off;
        final hgt = layer == 0
            ? 90 * (0.5 + 0.5 * sin(u / 170)) + 50 * (0.5 + 0.5 * sin(u / 63 + 1.3)) + 30 * sin(u / 29 + 0.7).abs()
            : 55 * (0.5 + 0.5 * sin(u / 120 + 2)) + 25 * (0.5 + 0.5 * sin(u / 47));
        path.lineTo(x, base - hgt);
      }
      path
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(path, Paint()..color = color);
      if (layer == 0) {
        // snow caps
        final cap = Path();
        for (var x = 0.0; x <= size.width + 10; x += 10) {
          final u = x + off;
          final hgt = 90 * (0.5 + 0.5 * sin(u / 170)) + 50 * (0.5 + 0.5 * sin(u / 63 + 1.3)) + 30 * sin(u / 29 + 0.7).abs();
          if (x == 0) {
            cap.moveTo(x, base - hgt);
          } else {
            cap.lineTo(x, base - hgt);
          }
        }
        canvas.drawPath(cap, Paint()..style = PaintingStyle.stroke..strokeWidth = 7..color = Colors.white.withValues(alpha: 0.7));
      }
    }
  }

  void _trees(Canvas canvas, double left, double right) {
    final img = images['evergreen_tree'];
    if (img == null) return;
    final start = (left / 110).floor();
    final end = (right / 110).ceil();
    for (var i = start; i <= end; i++) {
      final h = (i * 2654435761) & 0xFFFF;
      if (h % 4 == 0) continue;
      final x = i * 110 + (h % 70) - 35.0;
      if (x < 60) continue;
      final s = 70 + (h % 60).toDouble();
      final gy = sim.terrain.height(x);
      final rect = Rect.fromCenter(center: Offset(x, gy - s * 0.42 + 6), width: s, height: s);
      canvas.drawImageRect(img, Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()), rect, Paint()..filterQuality = FilterQuality.medium..color = const Color(0xD9FFFFFF));
    }
  }

  void _ground(Canvas canvas, double left, double right, double bottom) {
    final t = sim.terrain;
    final path = Path()..moveTo(left, bottom + 2000);
    for (var x = left; x <= right; x += 6) {
      path.lineTo(x, t.height(x));
    }
    path
      ..lineTo(right, bottom + 2000)
      ..close();
    final top = t.height(cam.x) - 300;
    canvas.drawPath(path, Paint()..shader = ui.Gradient.linear(Offset(0, top), Offset(0, top + 900), [Colors.white, world.snowShade, Color.lerp(world.snowShade, world.near, 0.6)!], [0, 0.45, 1]));
    // the bright snow edge
    final edge = Path();
    var first = true;
    for (var x = left; x <= right; x += 6) {
      final y = t.height(x);
      if (first) {
        edge.moveTo(x, y);
        first = false;
      } else {
        edge.lineTo(x, y);
      }
    }
    canvas.drawPath(edge, Paint()..style = PaintingStyle.stroke..strokeWidth = 5..color = Colors.white);
    canvas.drawPath(edge.shift(const Offset(0, 9)), Paint()..style = PaintingStyle.stroke..strokeWidth = 7..color = world.snowShade.withValues(alpha: 0.5));
    // ramps: shiny ice kickers
    for (final r in t.ramps) {
      if (r.x + r.width < left || r.x > right) continue;
      final p = Path()..moveTo(r.x, t.height(r.x - 1));
      for (var x = r.x; x <= r.x + r.width; x += 4) {
        p.lineTo(x, t.height(x));
      }
      final lipX = r.x + r.width - 0.01;
      p
        ..lineTo(lipX, t.height(lipX))
        ..lineTo(lipX, t.height(r.x + r.width + 1))
        ..close();
      canvas.drawPath(p, Paint()..shader = ui.Gradient.linear(Offset(r.x, t.height(lipX)), Offset(r.x, t.height(r.x)), [const Color(0xFF7FD8FF), const Color(0xFFD9F6FF)]));
      canvas.drawPath(p, Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = const Color(0xFF3AA6E0));
      // arrows on the ramp
      final mid = r.x + r.width * 0.55;
      final my = t.height(mid) + 14;
      final ap = Path()
        ..moveTo(mid - 10, my - 7)
        ..lineTo(mid + 4, my)
        ..lineTo(mid - 10, my + 7);
      canvas.drawPath(ap, Paint()..style = PaintingStyle.stroke..strokeWidth = 4..strokeCap = StrokeCap.round..color = Colors.white);
    }
    // sparkles on the snow
    final sp = Paint()..color = Colors.white;
    final start = (left / 40).floor();
    for (var i = start; i < right / 40; i++) {
      final h = (i * 40503) & 0xFF;
      if (h > 60) continue;
      final x = i * 40.0 + (h % 30);
      final y = t.height(x) + 14 + (h % 40);
      final a = 0.4 + 0.6 * (0.5 + 0.5 * sin(time * 4 + i));
      sp.color = Colors.white.withValues(alpha: a);
      canvas.drawCircle(Offset(x, y), 1.6, sp);
    }
  }

  void _markers(Canvas canvas, double left, double right) {
    final t = sim.terrain;
    // every 100 m a small sign
    final first = (left / (100 * unitsPerMetre)).ceil();
    for (var m = max(1, first); m * 100 * unitsPerMetre < right; m++) {
      final x = m * 100 * unitsPerMetre;
      if (x >= sim.goalX - 50) break;
      _flag(canvas, x, t.height(x), '${m * 100} m', const Color(0xFF2F80ED));
    }
    if (bestMetres > 30) {
      final bx = bestMetres * unitsPerMetre;
      if (bx > left && bx < right && bx < sim.goalX - 60) _flag(canvas, bx, t.height(bx), 'BEST', const Color(0xFFFF8A1F), tall: true);
    }
    // finish line
    final gx = sim.goalX;
    if (gx > left - 200 && gx < right + 200) {
      final gy = t.height(gx);
      final pole = Paint()..color = const Color(0xFF34404F);
      canvas.drawRect(Rect.fromLTWH(gx - 4, gy - 190, 8, 190), pole);
      canvas.drawRect(Rect.fromLTWH(gx + 116, gy - 190, 8, t.height(gx + 120) - gy + 190), pole);
      final banner = Rect.fromLTWH(gx, gy - 190, 120, 46);
      const n = 8;
      for (var i = 0; i < n; i++) {
        for (var j = 0; j < 3; j++) {
          canvas.drawRect(Rect.fromLTWH(banner.left + i * 15, banner.top + j * 15.33, 15, 15.33), Paint()..color = (i + j).isEven ? Colors.white : const Color(0xFF15305E));
        }
      }
      _label(canvas, 'FINISH', Offset(gx + 60, gy - 210), 22, const Color(0xFFFF4D4D));
    }
  }

  void _flag(Canvas canvas, double x, double gy, String text, Color color, {bool tall = false}) {
    final h = tall ? 120.0 : 80.0;
    canvas.drawRect(Rect.fromLTWH(x - 2, gy - h, 4, h), Paint()..color = const Color(0xFF5B6B80));
    final rr = RRect.fromRectAndRadius(Rect.fromLTWH(x + 2, gy - h, text.length * 11.0 + 16, 26), const Radius.circular(6));
    canvas.drawRRect(rr, Paint()..color = color);
    final tp = TextPainter(
      text: TextSpan(text: text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Colors.white, fontFamily: 'Inter')),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(rr.left + (rr.width - tp.width) / 2, rr.top + (26 - tp.height) / 2));
  }

  void _label(Canvas canvas, String text, Offset c, double size, Color color) {
    final style = TextStyle(fontSize: size, fontWeight: FontWeight.w900, fontFamily: 'Inter');
    final edge = TextPainter(
      text: TextSpan(text: text, style: style.copyWith(foreground: Paint()..style = PaintingStyle.stroke..strokeWidth = size * 0.2..color = const Color(0xFF0D1F40)..strokeJoin = StrokeJoin.round)),
      textDirection: TextDirection.ltr,
    )..layout();
    final fill = TextPainter(text: TextSpan(text: text, style: style.copyWith(color: color)), textDirection: TextDirection.ltr)..layout();
    final o = c - Offset(fill.width / 2, fill.height / 2);
    edge.paint(canvas, o);
    fill.paint(canvas, o);
  }

  void _pickups(Canvas canvas, double left, double right) {
    final coin = images['coin'];
    final gem = images['gem_stone'];
    for (final p in sim.pickups) {
      if (p.taken || p.x < left) continue;
      if (p.x > right) break;
      final img = p.gem ? gem : coin;
      if (img == null) continue;
      final s = p.gem ? 44.0 : 30.0;
      final spin = p.gem ? 1.0 : cos(time * 5 + p.x * 0.05).abs() * 0.8 + 0.2;
      final bob = sin(time * 3 + p.x) * 3;
      canvas.drawImageRect(
        img,
        Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        Rect.fromCenter(center: Offset(p.x, p.y + bob), width: s * spin, height: s),
        Paint()..filterQuality = FilterQuality.medium,
      );
    }
  }

  void _obstacles(Canvas canvas, double left, double right) {
    final t = sim.terrain;
    for (final o in sim.obstacles) {
      if (o.broken || o.x + o.w < left) continue;
      if (o.x - o.w > right) break;
      final img = images.forPath(o.kind.image);
      if (img == null) continue;
      final gy = t.height(o.x);
      final slope = atan(t.slope(o.x));
      canvas.save();
      canvas.translate(o.x, gy + 4);
      canvas.rotate(slope * 0.6);
      // a little shadow
      canvas.drawOval(Rect.fromCenter(center: const Offset(0, -2), width: o.w * 1.05, height: 10), Paint()..color = const Color(0x332B4A7A));
      final hurt = o.damage > 0 ? (o.damage / o.strength).clamp(0.0, 1.0) : 0.0;
      final jiggle = hurt > 0 ? sin(time * 40) * 1.5 * hurt : 0.0;
      canvas.drawImageRect(img, Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()), Rect.fromLTWH(-o.w / 2 + jiggle, -o.h - 2, o.w, o.h), Paint()..filterQuality = FilterQuality.medium);
      canvas.restore();
    }
  }

  void _ball(Canvas canvas) {
    final c = Offset(sim.x, sim.y);
    final r = sim.r;
    final t = sim.terrain;
    // shadow on the ground
    final gy = t.height(sim.x);
    final air = ((gy - sim.y - r) / 200).clamp(0.0, 1.0);
    canvas.drawOval(Rect.fromCenter(center: Offset(sim.x, gy + 2), width: r * 2 * (1 - air * 0.5), height: r * 0.35 * (1 - air * 0.5)), Paint()..color = Color.fromRGBO(30, 60, 110, 0.22 * (1 - air)));
    // glow when boosting
    if (sim.boosting && sim.boostLeft > 0 && sim.launched && !sim.over) {
      canvas.drawCircle(c, r * 1.45, Paint()..color = const Color(0x6655D6FF)..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.5));
    }
    final ball = Paint()
      ..shader = ui.Gradient.radial(c + Offset(-r * 0.35, -r * 0.4), r * 1.5, [skin.light, skin.base, skin.dark], [0, 0.5, 1]);
    canvas.drawCircle(c, r, ball);
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: r)));
    canvas.translate(c.dx, c.dy);
    canvas.rotate(sim.angle);
    if (skin.stripes != null) {
      final sp = Paint()..color = skin.stripes!..style = PaintingStyle.stroke..strokeWidth = r * 0.28;
      for (var k = 0; k < 3; k++) {
        canvas.drawLine(Offset(-r * 1.2, -r * 0.9 + k * r * 0.9), Offset(r * 1.2, -r * 0.3 + k * r * 0.9), sp);
      }
    }
    // spots that show the ball turning
    final spot = Paint()..color = skin.dark.withValues(alpha: 0.28);
    for (var k = 0; k < 6; k++) {
      final a = k * pi / 3;
      final d = r * (k.isEven ? 0.55 : 0.3);
      canvas.drawCircle(Offset(cos(a) * d, sin(a) * d), r * (k.isEven ? 0.16 : 0.1), spot);
    }
    if (skin.sparkle) {
      final sp = Paint()..color = Colors.white.withValues(alpha: 0.85);
      for (var k = 0; k < 5; k++) {
        final a = k * 1.3 + 0.4;
        final d = r * (0.2 + 0.13 * k);
        final s = r * 0.07 * (0.6 + 0.4 * sin(time * 6 + k));
        final o = Offset(cos(a) * d, sin(a) * d);
        canvas.drawPath(
          Path()
            ..moveTo(o.dx, o.dy - s * 2.2)
            ..lineTo(o.dx + s * 0.6, o.dy)
            ..lineTo(o.dx, o.dy + s * 2.2)
            ..lineTo(o.dx - s * 0.6, o.dy)
            ..close(),
          sp,
        );
      }
    }
    canvas.restore();
    // shine and edge
    canvas.drawCircle(c + Offset(-r * 0.38, -r * 0.42), r * 0.22, Paint()..color = Colors.white.withValues(alpha: 0.75)..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.08));
    canvas.drawCircle(c, r, Paint()..style = PaintingStyle.stroke..strokeWidth = max(2, r * 0.05)..color = skin.dark.withValues(alpha: 0.45));
  }

  void _particles(Canvas canvas) {
    final p = Paint();
    for (final q in particles) {
      final a = (1 - q.age / q.life).clamp(0.0, 1.0);
      p.color = q.color.withValues(alpha: q.color.a * a);
      if (q.square) {
        canvas.save();
        canvas.translate(q.x, q.y);
        canvas.rotate(q.angle);
        canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: q.size, height: q.size * 0.7), p);
        canvas.restore();
      } else {
        canvas.drawCircle(Offset(q.x, q.y), q.size * (0.6 + 0.4 * a), p);
      }
    }
  }

  void _texts(Canvas canvas) {
    for (final t in texts) {
      final a = (1 - t.age / 1.0).clamp(0.0, 1.0);
      final s = t.size / cam.zoom * (0.8 + 0.4 * min(1, t.age * 6));
      canvas.saveLayer(null, Paint()..color = Color.fromRGBO(255, 255, 255, a));
      _label(canvas, t.text, Offset(t.x, t.y - t.age * 60 / cam.zoom), s, t.color);
      canvas.restore();
    }
  }

  void _speedLines(Canvas canvas, Size size) {
    final k = ((sim.speed - 760) / 600).clamp(0.0, 1.0);
    final p = Paint()..color = Colors.white.withValues(alpha: 0.35 * k)..strokeWidth = 2;
    final rnd = Random((time * 30).floor());
    for (var i = 0; i < 14; i++) {
      final y = rnd.nextDouble() * size.height;
      final x = rnd.nextDouble() * size.width;
      canvas.drawLine(Offset(x, y), Offset(x - 60 - rnd.nextDouble() * 80, y), p);
    }
  }

  @override
  bool shouldRepaint(covariant ScenePainter old) => true;
}
