import 'dart:io';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../theme.dart';

/// A ring that fills as the day's calories go up.
class Ring extends StatelessWidget {
  const Ring({super.key, required this.value, required this.color, this.size = 128, this.stroke = 13, this.child});
  final double value;
  final Color color;
  final double size;
  final double stroke;
  final Widget? child;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(
      painter: _RingPainter(value.clamp(0, 1.0), color, stroke),
      child: Center(child: child),
    ),
  );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.color, this.stroke);
  final double value;
  final Color color;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    final bg = Paint()
      ..color = SP.soft
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(r, 0, math.pi * 2, false, bg);
    if (value <= 0) return;
    final fg = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke;
    canvas.drawArc(r, -math.pi / 2, math.pi * 2 * value, false, fg);
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.value != value || o.color != color;
}

/// One macro: name, grams left and a small bar.
class MacroCard extends StatelessWidget {
  const MacroCard({super.key, required this.name, required this.eaten, required this.target, required this.color, required this.icon});
  final String name;
  final double eaten;
  final int target;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final left = target - eaten;
    final over = left < 0;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: SP.card(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 5),
              Flexible(child: Text(name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: SP.muted))),
            ],
          ),
          const SizedBox(height: 8),
          Text('${left.abs().round()}g', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          Text(over ? 'over' : 'left', style: TextStyle(fontSize: 12.5, color: over ? SP.red : SP.muted, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: target <= 0 ? 0 : (eaten / target).clamp(0, 1).toDouble(),
              minHeight: 7,
              color: color,
              backgroundColor: SP.soft,
            ),
          ),
        ],
      ),
    );
  }
}

/// Picture for a meal: its photo, or a colored icon.
class MealThumb extends StatelessWidget {
  const MealThumb({super.key, required this.meal, this.size = 64});
  final Meal meal;
  final double size;

  static IconData iconFor(String title) {
    final t = title.toLowerCase();
    bool has(List<String> w) => w.any(t.contains);
    if (has(['coffee', 'latte', 'tea', 'juice', 'smoothie', 'soda', 'milk', 'shake', 'water'])) return Icons.local_cafe_rounded;
    if (has(['pizza'])) return Icons.local_pizza_rounded;
    if (has(['burger', 'fries', 'sandwich'])) return Icons.lunch_dining_rounded;
    if (has(['egg', 'toast', 'pancake', 'breakfast', 'oat', 'bagel', 'cereal'])) return Icons.egg_alt_rounded;
    if (has(['salad', 'veg', 'broccoli'])) return Icons.eco_rounded;
    if (has(['ice cream', 'cookie', 'cake', 'donut', 'chocolate', 'dessert'])) return Icons.icecream_rounded;
    if (has(['yogurt', 'berries', 'fruit', 'apple', 'banana'])) return Icons.breakfast_dining_rounded;
    if (has(['soup', 'ramen', 'noodle'])) return Icons.ramen_dining_rounded;
    if (has(['rice', 'bowl', 'curry', 'biryani'])) return Icons.rice_bowl_rounded;
    return Icons.restaurant_rounded;
  }

  static Color colorFor(String title) {
    const colors = [Color(0xFFFF8A4C), Color(0xFF36B37E), Color(0xFF4C8DF6), Color(0xFFF2A516), Color(0xFFB667F1), Color(0xFFEF5B5B)];
    return colors[title.codeUnits.fold<int>(0, (s, c) => s + c) % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(size * 0.28);
    final path = meal.imagePath;
    if (path.startsWith('asset:')) {
      return ClipRRect(
        borderRadius: r,
        child: Image.asset(path.substring(6), width: size, height: size, fit: BoxFit.cover, cacheWidth: (size * 3).round()),
      );
    }
    if (path.isNotEmpty && File(path).existsSync()) {
      return ClipRRect(
        borderRadius: r,
        child: Image.file(File(path), width: size, height: size, fit: BoxFit.cover, cacheWidth: (size * 3).round()),
      );
    }
    final c = colorFor(meal.title);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(borderRadius: r, color: c.withValues(alpha: 0.12)),
      child: Icon(iconFor(meal.title), color: c, size: size * 0.46),
    );
  }
}

/// A meal row on the home screen.
class MealTile extends StatelessWidget {
  const MealTile({super.key, required this.meal, required this.onTap});
  final Meal meal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = TimeOfDay.fromDateTime(meal.at).format(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(10),
        decoration: SP.card(radius: 22),
        child: Row(
          children: [
            MealThumb(meal: meal),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(meal.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      ),
                      Text(t, style: const TextStyle(fontSize: 12, color: SP.muted)),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(Icons.local_fire_department_rounded, size: 16, color: SP.orange),
                      const SizedBox(width: 3),
                      Text('${meal.kcal.round()} kcal', style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
                      if (meal.halal.isNotEmpty) ...[const SizedBox(width: 8), HalalChip(code: meal.halal, small: true)],
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      _Mini('P', meal.protein, SP.protein),
                      _Mini('C', meal.carbs, SP.carbs),
                      _Mini('F', meal.fat, SP.fat),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Mini extends StatelessWidget {
  const _Mini(this.letter, this.g, this.color);
  final String letter;
  final double g;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 12),
    child: Row(
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text('$letter ${g.round()}g', style: const TextStyle(fontSize: 12.5, color: SP.muted, fontWeight: FontWeight.w600)),
      ],
    ),
  );
}

class HalalChip extends StatelessWidget {
  const HalalChip({super.key, required this.code, this.small = false});
  final String code;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final (label, fg, bg) = switch (code) {
      'mark' => ('Halal mark', SP.green, SP.greenSoft),
      'ok' => ('No haram found', SP.green, SP.greenSoft),
      'doubtful' => ('Halal: doubtful', SP.amber, SP.amberSoft),
      'no' => ('Not halal', SP.red, SP.redSoft),
      _ => ('', SP.muted, SP.soft),
    };
    if (label.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: EdgeInsets.symmetric(horizontal: small ? 7 : 10, vertical: small ? 2 : 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(100)),
      child: Text(label, style: TextStyle(fontSize: small ? 11 : 13, fontWeight: FontWeight.w800, color: fg)),
    );
  }
}

/// A rounded choice used in the first screens.
class ChoiceCard extends StatelessWidget {
  const ChoiceCard({super.key, required this.title, this.sub, this.icon, required this.selected, required this.onTap});
  final String title;
  final String? sub;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
      decoration: BoxDecoration(
        color: selected ? SP.ink : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: selected ? SP.ink : SP.line),
      ),
      child: Row(
        children: [
          if (icon != null) ...[Icon(icon, color: selected ? Colors.white : SP.ink, size: 24), const SizedBox(width: 14)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: selected ? Colors.white : SP.ink)),
                if (sub != null) ...[
                  const SizedBox(height: 2),
                  Text(sub!, style: TextStyle(fontSize: 13.5, color: selected ? Colors.white70 : SP.muted)),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Shows a short message at the bottom.
void toast(BuildContext context, String msg) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));
