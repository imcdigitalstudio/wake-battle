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

/// A glass cup with its drink layers.
class CupView extends StatelessWidget {
  const CupView({super.key, required this.style, required this.layers, required this.width, this.seed = 0});
  final int style;
  final List<Layer> layers;
  final double width;
  final int seed;

  @override
  Widget build(BuildContext context) {
    final h = width / cupAspect(style);
    return SizedBox(
      width: width,
      height: h,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: _LiquidPainter(style, layers, seed)),
          Image.asset('assets/cups/cup${style.toString().padLeft(2, '0')}.png', fit: BoxFit.fill, filterQuality: FilterQuality.medium),
        ],
      ),
    );
  }
}

class _LiquidPainter extends CustomPainter {
  _LiquidPainter(this.style, this.layers, this.seed);
  final int style;
  final List<Layer> layers;
  final int seed;

  static const _hiddenColor = Color(0xFF6D5F66);
  static const _hiddenLight = Color(0xFF8A7B82);

  @override
  void paint(Canvas canvas, Size size) {
    if (layers.isEmpty) return;
    final inside = cupInside(style, size);
    final span = insideSpan(style, size);
    final unit = (span.bottom - span.top) * 0.96 / cupSize;
    canvas.save();
    canvas.clipPath(inside);
    var acc = 0.0;
    for (var i = 0; i < layers.length; i++) {
      final l = layers[i];
      if (l.amount <= 0.001) continue;
      final yBottom = span.bottom - acc * unit;
      final yTop = span.bottom - (acc + l.amount) * unit;
      // Let each layer go a little under the one above, so there are no gaps.
      final rect = Rect.fromLTRB(0, yTop, size.width, yBottom + (i == 0 ? unit : 1.5));
      final d = drinks[l.drink];
      final base = l.hidden ? _hiddenColor : d.color;
      final light = l.hidden ? _hiddenLight : d.light;
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [Color.lerp(base, Colors.black, 0.12)!, light, base, Color.lerp(base, Colors.black, 0.18)!],
            stops: const [0, 0.32, 0.7, 1],
          ).createShader(rect),
      );
      if (!l.hidden && d.pearls) _pearls(canvas, size, yTop, yBottom, i);
      if (l.hidden) _question(canvas, size, yTop, yBottom, l.amount, unit);
      acc += l.amount;
    }
    // A shiny line on top of the drink.
    final top = span.bottom - acc * unit;
    final topLayer = layers.lastWhere((l) => l.amount > 0.001, orElse: () => layers.last);
    final shine = topLayer.hidden ? _hiddenLight : drinks[topLayer.drink].light;
    canvas.drawRect(Rect.fromLTRB(0, top, size.width, top + max(2.0, unit * 0.09)), Paint()..color = Color.lerp(shine, Colors.white, 0.35)!.withValues(alpha: 0.9));
    canvas.restore();
  }

  void _pearls(Canvas canvas, Size size, double yTop, double yBottom, int layer) {
    final r = Random(seed * 31 + layer * 7 + 3);
    final dot = Paint()..color = const Color(0xFF1E120B);
    final shine = Paint()..color = const Color(0x66FFFFFF);
    final rad = size.width * 0.05;
    final count = ((yBottom - yTop) / (rad * 2.6) * (size.width / (rad * 3))).clamp(2, 14).toInt();
    for (var k = 0; k < count; k++) {
      final c = Offset(size.width * (0.12 + r.nextDouble() * 0.76), yTop + rad + r.nextDouble() * max(1, yBottom - yTop - rad * 2));
      canvas.drawCircle(c, rad, dot);
      canvas.drawCircle(c - Offset(rad * 0.35, rad * 0.35), rad * 0.3, shine);
    }
  }

  void _question(Canvas canvas, Size size, double yTop, double yBottom, double amount, double unit) {
    final tp = TextPainter(textDirection: TextDirection.ltr);
    for (var k = 0; k < amount.floor(); k++) {
      final cy = yBottom - unit * (k + 0.5);
      tp.text = TextSpan(
        text: '?',
        style: TextStyle(fontSize: unit * 0.62, fontWeight: FontWeight.w900, color: const Color(0xDDFFFFFF), fontFamily: 'Inter'),
      );
      tp.layout();
      tp.paint(canvas, Offset(size.width / 2 - tp.width / 2, cy - tp.height / 2));
      if (k > 0) {
        canvas.drawLine(
          Offset(size.width * 0.1, yBottom - unit * k),
          Offset(size.width * 0.9, yBottom - unit * k),
          Paint()
            ..color = const Color(0x55000000)
            ..strokeWidth = 1.2,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LiquidPainter old) {
    if (old.style != style || old.layers.length != layers.length) return true;
    for (var i = 0; i < layers.length; i++) {
      final a = old.layers[i], b = layers[i];
      if (a.drink != b.drink || a.amount != b.amount || a.hidden != b.hidden) return true;
    }
    return false;
  }
}
