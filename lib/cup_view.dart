import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'catalog.dart';
import 'cup_shapes.dart';
import 'levels.dart';

/// One drink layer to draw: which drink and how many layers tall (can be part of one while pouring).
class Layer {
  const Layer(this.drink, this.amount, {this.hidden = false});
  final int drink;
  final double amount;
  final bool hidden;
}

/// Turns a cup's drinks into layers, joining layers of the same drink.
List<Layer> layersOf(List<int> cup, int hidden) {
  final out = <Layer>[];
  for (var k = 0; k < cup.length; k++) {
    final h = k < hidden;
    if (out.isNotEmpty && !h && !out.last.hidden && out.last.drink == cup[k]) {
      out[out.length - 1] = Layer(cup[k], out.last.amount + 1);
    } else {
      out.add(Layer(cup[k], 1, hidden: h));
    }
  }
  return out;
}

/// Width / height of a cup picture.
double cupAspect(int style) => cupShapes[style]!.aspect;

/// The inside of the cup, in the cup's own box.
Path cupInside(int style, Size size) {
  final p = cupShapes[style]!.poly;
  final path = Path()..moveTo(p[0] * size.width, p[1] * size.height);
  for (var i = 2; i < p.length; i += 2) {
    path.lineTo(p[i] * size.width, p[i + 1] * size.height);
  }
  return path..close();
}

({double top, double bottom}) insideSpan(int style, Size size) {
  final p = cupShapes[style]!.poly;
  var top = 1.0, bottom = 0.0;
  for (var i = 1; i < p.length; i += 2) {
    top = min(top, p[i]);
    bottom = max(bottom, p[i]);
  }
  return (top: top * size.height, bottom: bottom * size.height);
}

/// Height of the drink surface in the cup's box, for [units] layers.
double surfaceY(int style, Size size, double units) {
  final s = insideSpan(style, size);
  final unit = (s.bottom - s.top) * 0.96 / cupSize;
  return s.bottom - unit * units;
}

/// Points of the cup's inside, in the cup's box.
List<Offset> _insidePoints(int style, Size size) {
  final p = cupShapes[style]!.poly;
  return [for (var i = 0; i < p.length; i += 2) Offset(p[i] * size.width, p[i + 1] * size.height)];
}

/// The part of [poly] that is below the line y = [h] (screen y grows down).
List<Offset> _below(List<Offset> poly, double h) {
  final out = <Offset>[];
  for (var i = 0; i < poly.length; i++) {
    final a = poly[i], b = poly[(i + 1) % poly.length];
    final ain = a.dy >= h, bin = b.dy >= h;
    if (ain) out.add(a);
    if (ain != bin) {
      final t = (h - a.dy) / (b.dy - a.dy);
      out.add(Offset(a.dx + (b.dx - a.dx) * t, h));
    }
  }
  return out;
}

double _area(List<Offset> poly) {
  if (poly.length < 3) return 0;
  var s = 0.0;
  for (var i = 0; i < poly.length; i++) {
    final a = poly[i], b = poly[(i + 1) % poly.length];
    s += a.dx * b.dy - b.dx * a.dy;
  }
  return s.abs() / 2;
}

/// Left and right edge of [poly] at height [y].
(double, double)? _span(List<Offset> poly, double y) {
  double? lo, hi;
  for (var i = 0; i < poly.length; i++) {
    final a = poly[i], b = poly[(i + 1) % poly.length];
    if ((a.dy - y) * (b.dy - y) > 0 || a.dy == b.dy) continue;
    final x = a.dx + (b.dx - a.dx) * (y - a.dy) / (b.dy - a.dy);
    lo = lo == null ? x : min(lo, x);
    hi = hi == null ? x : max(hi, x);
  }
  return lo == null ? null : (lo, hi!);
}

/// A glass cup with its drink layers. [tilt] turns the cup (the drink stays flat, like real liquid).
class CupView extends StatelessWidget {
  const CupView({super.key, required this.style, required this.layers, required this.width, this.seed = 0, this.tilt = 0, this.served = false});
  final int style;
  final List<Layer> layers;
  final double width;
  final int seed;
  final double tilt;
  final bool served;

  @override
  Widget build(BuildContext context) {
    final h = width / cupAspect(style);
    final glass = 'assets/cups/cup${style.toString().padLeft(2, '0')}.png';
    return SizedBox(
      width: width,
      height: h,
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          Image.asset(glass, fit: BoxFit.fill, filterQuality: FilterQuality.medium),
          CustomPaint(painter: _LiquidPainter(style, layers, seed, tilt)),
          // The glass again, faintly, so its shine sits over the drink.
          Opacity(opacity: 0.32, child: Image.asset(glass, fit: BoxFit.fill, filterQuality: FilterQuality.medium)),
          CustomPaint(painter: _GlassShine(style)),
          if (served && layers.isNotEmpty) CustomPaint(painter: _TopPainter(style, layers.last.drink, seed)),
        ],
      ),
    );
  }
}

class _LiquidPainter extends CustomPainter {
  _LiquidPainter(this.style, this.layers, this.seed, this.tilt);
  final int style;
  final List<Layer> layers;
  final int seed;
  final double tilt;

  static const _hiddenColor = Color(0xFF5E5058);
  static const _hiddenLight = Color(0xFF7E6E77);

  @override
  void paint(Canvas canvas, Size size) {
    final total = layers.fold<double>(0, (a, l) => a + max(0, l.amount));
    if (total <= 0.001) return;
    final upright = _insidePoints(style, size);
    final c = size.center(Offset.zero);
    final ca = cos(tilt), sa = sin(tilt);
    // The inside after the turn, seen the way the player sees it.
    final rot = tilt == 0 ? upright : [for (final p in upright) c + Offset((p.dx - c.dx) * ca - (p.dy - c.dy) * sa, (p.dx - c.dx) * sa + (p.dy - c.dy) * ca)];
    var minY = double.infinity, maxY = -double.infinity, minX = double.infinity, maxX = -double.infinity;
    for (final p in rot) {
      minY = min(minY, p.dy);
      maxY = max(maxY, p.dy);
      minX = min(minX, p.dx);
      maxX = max(maxX, p.dx);
    }
    // Height of the drink surface for [u] layers of drink, kept at the same amount when the cup turns.
    final cache = <double, double>{};
    double level(double u) => cache.putIfAbsent(u, () {
      final y = surfaceY(style, size, u);
      if (tilt == 0) return y;
      final want = _area(_below(upright, y));
      var lo = minY, hi = maxY;
      for (var k = 0; k < 28; k++) {
        final mid = (lo + hi) / 2;
        if (_area(_below(rot, mid)) > want) {
          lo = mid;
        } else {
          hi = mid;
        }
      }
      return (lo + hi) / 2;
    });

    canvas.save();
    canvas.clipPath(cupInside(style, size));
    if (tilt != 0) {
      canvas.translate(c.dx, c.dy);
      canvas.rotate(-tilt);
      canvas.translate(-c.dx, -c.dy);
    }
    final left = minX - 4, right = maxX + 4, wide = right - left;
    var acc = 0.0;
    for (var i = 0; i < layers.length; i++) {
      final l = layers[i];
      if (l.amount <= 0.001) continue;
      final yBottom = i == 0 ? maxY + 4 : level(acc) + 1.2;
      final yTop = level(acc + l.amount);
      final rect = Rect.fromLTRB(left, yTop, right, yBottom);
      final d = drinks[l.drink];
      final base = l.hidden ? _hiddenColor : d.color;
      final light = l.hidden ? _hiddenLight : d.light;
      // Round glass: darker at the sides, a bright band of light on the left.
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            colors: [Color.lerp(base, Colors.black, 0.35)!, base, Color.lerp(light, Colors.white, 0.12)!, base, Color.lerp(base, Colors.black, 0.42)!],
            stops: const [0, 0.14, 0.3, 0.62, 1],
          ).createShader(Rect.fromLTWH(left, 0, wide, 1)),
      );
      // A little lighter at the top of each layer.
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white.withValues(alpha: 0.16), Colors.white.withValues(alpha: 0), Colors.black.withValues(alpha: 0.08)],
            stops: const [0, 0.45, 1],
          ).createShader(rect),
      );
      acc += l.amount;
    }
    // Ice, boba pearls and small bubbles, one set for each layer step, so they stay put while you play.
    final cupW = maxX - minX;
    var unitStart = 0.0;
    for (var i = 0; i < layers.length; i++) {
      final l = layers[i];
      if (l.amount <= 0.001) continue;
      final from = unitStart, to = unitStart + l.amount;
      for (var j = from.floor(); j < to; j++) {
        final a = max(from, j.toDouble()), b = min(to, j + 1.0);
        if (b - a < 0.25) continue;
        final yb = level(a), yt = level(b);
        final r = Random(seed * 131 + j * 17 + 5);
        if (l.hidden) {
          _question(canvas, (left + right) / 2, (yb + yt) / 2, (yb - yt));
          continue;
        }
        final d = drinks[l.drink];
        if (d.pearls) {
          _pearls(canvas, r, minX, cupW, yt, yb);
        } else if (r.nextDouble() < 0.6) {
          _ice(canvas, r, minX, cupW, yt, yb, d);
        }
        _bubbles(canvas, r, minX, cupW, yt, yb);
      }
      unitStart = to;
    }
    // The top of the drink, seen a little from above.
    final top = level(total);
    final topLayer = layers.lastWhere((l) => l.amount > 0.001, orElse: () => layers.last);
    final shine = topLayer.hidden ? _hiddenLight : drinks[topLayer.drink].light;
    final sp = _span(rot, top);
    if (sp != null) {
      final w = sp.$2 - sp.$1;
      final eh = max(3.0, w * 0.13 * cos(tilt).abs().clamp(0.25, 1.0));
      final oval = Rect.fromCenter(center: Offset((sp.$1 + sp.$2) / 2, top), width: w + 2, height: eh);
      canvas.drawOval(oval, Paint()..color = Color.lerp(shine, Colors.white, 0.28)!);
      canvas.drawOval(
        oval.deflate(eh * 0.18),
        Paint()
          ..shader = RadialGradient(colors: [Colors.white.withValues(alpha: 0.45), Colors.white.withValues(alpha: 0)], center: const Alignment(-0.35, -0.2), radius: 0.8).createShader(oval),
      );
    }
    canvas.restore();
  }

  void _ice(Canvas canvas, Random r, double x0, double w, double yt, double yb, Drink d) {
    final h = yb - yt;
    final s = min(w * 0.3, h * 0.7);
    final cx = x0 + w * (0.28 + r.nextDouble() * 0.44);
    final cy = yt + h * (0.35 + r.nextDouble() * 0.35);
    canvas.save();
    canvas.translate(cx, cy);
    canvas.rotate((r.nextDouble() - 0.5) * 1.1);
    final cube = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: s, height: s * 0.9), Radius.circular(s * 0.22));
    canvas.drawRRect(cube, Paint()..color = Color.lerp(d.light, Colors.white, 0.5)!.withValues(alpha: 0.28));
    canvas.drawRRect(
      cube,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white.withValues(alpha: 0.55), Colors.white.withValues(alpha: 0.05), Colors.black.withValues(alpha: 0.10)],
        ).createShader(cube.outerRect),
    );
    canvas.drawRRect(
      cube,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1.0, s * 0.05)
        ..color = Colors.white.withValues(alpha: 0.5),
    );
    canvas.drawLine(Offset(-s * 0.28, -s * 0.22), Offset(s * 0.05, -s * 0.3), Paint()
      ..strokeWidth = max(1.0, s * 0.07)
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.85));
    canvas.restore();
    // Sometimes a second, smaller cube.
    if (r.nextDouble() < 0.25) {
      final s2 = s * 0.7;
      canvas.save();
      canvas.translate(x0 + w * (0.25 + r.nextDouble() * 0.5), yt + h * (0.2 + r.nextDouble() * 0.55));
      canvas.rotate((r.nextDouble() - 0.5) * 1.4);
      final c2 = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: s2, height: s2), Radius.circular(s2 * 0.24));
      canvas.drawRRect(c2, Paint()..color = Colors.white.withValues(alpha: 0.22));
      canvas.drawRRect(
        c2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(1.0, s2 * 0.05)
          ..color = Colors.white.withValues(alpha: 0.5),
      );
      canvas.restore();
    }
  }

  void _pearls(Canvas canvas, Random r, double x0, double w, double yt, double yb) {
    final dot = Paint()..color = const Color(0xFF1A0E07);
    final shine = Paint()..color = const Color(0x77FFFFFF);
    final rad = w * 0.06;
    final count = 5 + r.nextInt(3);
    for (var k = 0; k < count; k++) {
      final c = Offset(x0 + w * (0.14 + r.nextDouble() * 0.72), yt + rad + r.nextDouble() * max(1, yb - yt - rad * 2));
      canvas.drawCircle(c, rad, dot);
      canvas.drawCircle(c - Offset(rad * 0.35, rad * 0.35), rad * 0.32, shine);
    }
  }

  void _bubbles(Canvas canvas, Random r, double x0, double w, double yt, double yb) {
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = Colors.white.withValues(alpha: 0.55);
    for (var k = 0; k < 4; k++) {
      final c = Offset(x0 + w * (0.12 + r.nextDouble() * 0.76), yt + (yb - yt) * r.nextDouble());
      canvas.drawCircle(c, w * (0.012 + r.nextDouble() * 0.018), ring);
    }
  }

  void _question(Canvas canvas, double cx, double cy, double unit) {
    final tp = TextPainter(textDirection: TextDirection.ltr)
      ..text = TextSpan(
        text: '?',
        style: TextStyle(fontSize: unit * 0.62, fontWeight: FontWeight.w900, color: const Color(0xEEFFFFFF), fontFamily: 'Inter'),
      )
      ..layout();
    tp.paint(canvas, Offset(cx - tp.width / 2, cy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _LiquidPainter old) {
    if (old.style != style || old.tilt != tilt || old.seed != seed || old.layers.length != layers.length) return true;
    for (var i = 0; i < layers.length; i++) {
      final a = old.layers[i], b = layers[i];
      if (a.drink != b.drink || a.amount != b.amount || a.hidden != b.hidden) return true;
    }
    return false;
  }
}

/// Bright streaks of light on the glass.
class _GlassShine extends CustomPainter {
  _GlassShine(this.style);
  final int style;

  @override
  void paint(Canvas canvas, Size size) {
    final s = insideSpan(style, size);
    final pts = _insidePoints(style, size);
    final mid = (s.top + s.bottom) / 2;
    final sp = _span(pts, mid);
    if (sp == null) return;
    final w = sp.$2 - sp.$1;
    canvas.save();
    canvas.clipPath(cupInside(style, size));
    final a = Rect.fromLTRB(sp.$1 + w * 0.08, s.top + (s.bottom - s.top) * 0.06, sp.$1 + w * 0.17, s.bottom - (s.bottom - s.top) * 0.1);
    canvas.drawRRect(
      RRect.fromRectAndRadius(a, Radius.circular(a.width)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white.withValues(alpha: 0.0), Colors.white.withValues(alpha: 0.5), Colors.white.withValues(alpha: 0.1)],
        ).createShader(a),
    );
    final b = Rect.fromLTRB(sp.$2 - w * 0.13, s.top + (s.bottom - s.top) * 0.15, sp.$2 - w * 0.09, s.bottom - (s.bottom - s.top) * 0.25);
    canvas.drawRRect(RRect.fromRectAndRadius(b, Radius.circular(b.width)), Paint()..color = Colors.white.withValues(alpha: 0.22));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GlassShine old) => old.style != style;
}

/// What sits on a finished drink: a straw, and cream, a fruit slice or ice on top.
class _TopPainter extends CustomPainter {
  _TopPainter(this.style, this.drink, this.seed);
  final int style;
  final int drink;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final d = drinks[drink];
    final pts = _insidePoints(style, size);
    final top = surfaceY(style, size, cupSize.toDouble());
    final sp = _span(pts, top + 2) ?? (size.width * 0.1, size.width * 0.9);
    final w = sp.$2 - sp.$1;
    final cx = (sp.$1 + sp.$2) / 2;
    // Straw, leaning to the right.
    final strawColor = switch (d.id) {
      'matcha-latte' => const Color(0xFF3E8E2C),
      'strawberry-milk' => const Color(0xFFFF6E9C),
      'passionfruit-tea' => const Color(0xFFFFB800),
      'butterfly-pea-tea' => const Color(0xFFE9F3FF),
      'brown-sugar-boba' => const Color(0xFF5B3A22),
      'berry-latte' => const Color(0xFFB57BF0),
      'cold-brew' => const Color(0xFF1C1C1C),
      _ => const Color(0xFFE8B04A),
    };
    final sw = max(3.0, w * (d.pearls ? 0.13 : 0.09));
    final a = Offset(cx + w * 0.12, top + w * 0.6);
    final b = Offset(cx + w * 0.42, top - size.height * 0.2);
    canvas.drawLine(a, b, Paint()
      ..strokeWidth = sw
      ..strokeCap = StrokeCap.round
      ..color = strawColor);
    canvas.drawLine(a + Offset(-sw * 0.25, 0), b + Offset(-sw * 0.25, 0), Paint()
      ..strokeWidth = sw * 0.25
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.45));

    switch (d.id) {
      case 'passionfruit-tea':
      case 'butterfly-pea-tea':
        _slice(canvas, Offset(sp.$1 + w * 0.22, top - w * 0.08), w * 0.27, d.id == 'passionfruit-tea' ? const Color(0xFFFF9F1C) : const Color(0xFFFFE04A));
      case 'cold-brew':
        _iceTop(canvas, Offset(cx - w * 0.16, top - w * 0.03), w * 0.26, -0.3);
        _iceTop(canvas, Offset(cx + w * 0.14, top - w * 0.01), w * 0.22, 0.4);
      default:
        _cream(canvas, cx, top, w, d);
    }
  }

  void _cream(Canvas canvas, double cx, double top, double w, Drink d) {
    final h = w * 0.34;
    final dome = Path()
      ..moveTo(cx - w * 0.5, top + h * 0.12)
      ..cubicTo(cx - w * 0.52, top - h * 0.7, cx - w * 0.12, top - h * 1.05, cx, top - h)
      ..cubicTo(cx + w * 0.12, top - h * 1.05, cx + w * 0.52, top - h * 0.7, cx + w * 0.5, top + h * 0.12)
      ..close();
    canvas.drawPath(
      dome,
      Paint()
        ..shader = RadialGradient(
          colors: const [Color(0xFFFFFDF7), Color(0xFFF6E9D3), Color(0xFFDCC7A6)],
          stops: const [0, 0.65, 1],
          center: const Alignment(-0.3, -0.5),
          radius: 1.0,
        ).createShader(Rect.fromLTRB(cx - w * 0.5, top - h, cx + w * 0.5, top + h * 0.12)),
    );
    final r = Random(seed + 9);
    switch (d.id) {
      case 'matcha-latte':
        final dust = Paint()..color = const Color(0xFF5E9A2A);
        for (var k = 0; k < 26; k++) {
          canvas.drawCircle(Offset(cx + (r.nextDouble() - 0.5) * w * 0.6, top - h * (0.45 + r.nextDouble() * 0.45)), w * 0.012, dust);
        }
      case 'vanilla-latte':
        break;
      default:
        // A drizzle of syrup across the cream.
        final syrup = switch (d.id) {
          'strawberry-milk' => const Color(0xFFE8346B),
          'berry-latte' => const Color(0xFF7A2FB8),
          'brown-sugar-boba' => const Color(0xFF6B3A16),
          _ => const Color(0xFFC77412),
        };
        final path = Path()..moveTo(cx - w * 0.36, top - h * 0.35);
        for (var k = 0; k < 4; k++) {
          final x = cx - w * 0.36 + w * 0.18 * (k + 1);
          path.lineTo(x, top - h * (k.isEven ? 0.85 : 0.3));
        }
        canvas.drawPath(path, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.045
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = syrup);
    }
  }

  void _slice(Canvas canvas, Offset c, double r, Color fruit) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-0.35);
    final o = Rect.fromCenter(center: Offset.zero, width: r * 2, height: r * 2);
    canvas.drawOval(o, Paint()..color = Color.lerp(fruit, Colors.black, 0.08)!);
    canvas.drawOval(o.deflate(r * 0.14), Paint()..color = const Color(0xFFFFF8D8));
    canvas.drawOval(o.deflate(r * 0.22), Paint()..color = Color.lerp(fruit, Colors.white, 0.25)!);
    final line = Paint()
      ..color = const Color(0xFFFFF8D8)
      ..strokeWidth = max(1.0, r * 0.07);
    for (var k = 0; k < 8; k++) {
      final a = k * pi / 4;
      canvas.drawLine(Offset.zero, Offset(cos(a), sin(a)) * r * 0.76, line);
    }
    canvas.restore();
  }

  void _iceTop(Canvas canvas, Offset c, double s, double turn) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(turn);
    final cube = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: s, height: s), Radius.circular(s * 0.22));
    canvas.drawRRect(cube, Paint()..color = const Color(0xCCE8F4FF));
    canvas.drawRRect(
      cube,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1.0, s * 0.06)
        ..color = Colors.white,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TopPainter old) => old.drink != drink || old.style != style;
}
