import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

enum PKind { flame, smoke, spark, star }

/// One bit of fire, smoke, spark or star.
class Particle {
  Particle(this.kind, this.pos, this.vel, this.life, this.size, [this.color = Colors.white]);
  final PKind kind;
  Offset pos;
  Offset vel;
  double age = 0;
  final double life;
  final double size;
  final Color color;
  double spin = 0;
  bool get dead => age >= life;
}

class Particles {
  final list = <Particle>[];
  final rnd = Random(7);

  double r(double a, double b) => a + rnd.nextDouble() * (b - a);

  void update(double dt) {
    for (final p in list) {
      p.age += dt;
      p.pos += p.vel * dt;
      switch (p.kind) {
        case PKind.flame:
          p.vel *= pow(0.02, dt).toDouble();
        case PKind.smoke:
          p.vel = p.vel * pow(0.25, dt).toDouble() + const Offset(0, -12) * dt;
        case PKind.spark:
          p.vel = p.vel * pow(0.1, dt).toDouble();
        case PKind.star:
          p.vel = p.vel * pow(0.4, dt).toDouble() + const Offset(0, 260) * dt;
          p.spin += dt * 6;
      }
    }
    list.removeWhere((p) => p.dead);
  }

  /// Fire and smoke behind a rocket that is flying [dir] (a unit vector).
  void exhaust(Offset tail, Offset dir, double cell, double dt) {
    final back = -dir;
    final side = Offset(-dir.dy, dir.dx);
    final n = max(1, (dt * 90).round());
    for (var i = 0; i < n; i++) {
      list.add(Particle(PKind.flame, tail + side * r(-0.06, 0.06) * cell, back * r(140, 320) + side * r(-40, 40), r(0.18, 0.32), cell * r(0.10, 0.16)));
    }
    final m = max(1, (dt * 45).round());
    for (var i = 0; i < m; i++) {
      list.add(Particle(PKind.smoke, tail + back * cell * 0.1 + side * r(-0.08, 0.08) * cell, back * r(20, 70) + side * r(-25, 25), r(0.8, 1.4), cell * r(0.12, 0.2)));
    }
  }

  void blast(Offset at, double cell) {
    for (var i = 0; i < 26; i++) {
      final a = r(0, 2 * pi);
      list.add(Particle(PKind.spark, at, Offset(cos(a), sin(a)) * r(120, 420), r(0.25, 0.5), cell * r(0.04, 0.08)));
    }
    for (var i = 0; i < 8; i++) {
      final a = r(0, 2 * pi);
      list.add(Particle(PKind.smoke, at, Offset(cos(a), sin(a)) * r(20, 80), r(0.5, 0.9), cell * r(0.12, 0.22)));
    }
  }

  void stars(Size screen) {
    const colors = [Color(0xFFFFD34D), Color(0xFFFF6B8B), Color(0xFF6BE3FF), Color(0xFF8CFF7A), Color(0xFFC58BFF)];
    for (var i = 0; i < 70; i++) {
      final a = r(-pi * 0.95, -pi * 0.05);
      list.add(Particle(PKind.star, Offset(screen.width / 2, screen.height * 0.45), Offset(cos(a), sin(a)) * r(250, 900), r(1.2, 2.2), r(7, 14), colors[i % colors.length]));
    }
  }

  void paint(Canvas canvas) {
    final paint = Paint();
    for (final p in list) {
      final t = (p.age / p.life).clamp(0.0, 1.0);
      switch (p.kind) {
        case PKind.smoke:
          final s = p.size * (1 + t * 2.2);
          paint
            ..color = Color.fromRGBO(225, 225, 235, 0.38 * (1 - t))
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6)
            ..blendMode = BlendMode.srcOver;
          canvas.drawCircle(p.pos, s, paint);
        case PKind.flame:
          final s = p.size * (1 - t * 0.7);
          final c = Color.lerp(const Color(0xFFFFF3B0), const Color(0xFFFF5A1F), t)!;
          paint
            ..color = c.withValues(alpha: 0.9 * (1 - t))
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3)
            ..blendMode = BlendMode.plus;
          canvas.drawCircle(p.pos, s, paint);
        case PKind.spark:
          paint
            ..color = Color.lerp(const Color(0xFFFFF6C0), const Color(0xFFFF7A2A), t)!.withValues(alpha: 1 - t)
            ..maskFilter = null
            ..blendMode = BlendMode.plus;
          canvas.drawCircle(p.pos, p.size * (1 - t * 0.5), paint);
        case PKind.star:
          paint
            ..color = p.color.withValues(alpha: (1 - t).clamp(0, 1))
            ..maskFilter = null
            ..blendMode = BlendMode.srcOver;
          canvas.save();
          canvas.translate(p.pos.dx, p.pos.dy);
          canvas.rotate(p.spin);
          canvas.drawPath(starPath(p.size), paint);
          canvas.restore();
      }
    }
    paint.blendMode = BlendMode.srcOver;
  }
}

Path starPath(double s) {
  final path = Path();
  for (var k = 0; k < 10; k++) {
    final rr = k.isEven ? s : s * 0.45;
    final a = -pi / 2 + k * pi / 5;
    final pt = Offset(cos(a) * rr, sin(a) * rr);
    k == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
  }
  return path..close();
}

/// A soft glow behind a flying rocket's engine.
void paintEngineGlow(Canvas canvas, Offset at, double cell) {
  final shader = ui.Gradient.radial(at, cell * 0.45, [const Color(0xCCFFB347), const Color(0x00FF7A00)]);
  canvas.drawCircle(at, cell * 0.45, Paint()..shader = shader..blendMode = BlendMode.plus);
}
