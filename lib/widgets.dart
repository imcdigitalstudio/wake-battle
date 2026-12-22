import 'package:material_ui/material_ui.dart';

import 'catalog.dart';
import 'fx.dart';

/// White text with a soft dark edge, so it reads on light and dark skies.
class OutlinedText extends StatelessWidget {
  const OutlinedText(this.text, {super.key, this.size = 18, this.color = Colors.white, this.weight = FontWeight.w800, this.align = TextAlign.center});
  final String text;
  final double size;
  final Color color;
  final FontWeight weight;
  final TextAlign align;
  @override
  Widget build(BuildContext context) {
    TextStyle style(Paint? fg) => TextStyle(
          fontSize: size,
          fontWeight: weight,
          color: fg == null ? color : null,
          foreground: fg,
          letterSpacing: 0.3,
          shadows: fg == null ? null : const [Shadow(color: Color(0x88241B5C), blurRadius: 6, offset: Offset(0, 2))],
        );
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size * 0.16
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xE6241B5C);
    return Stack(
      alignment: Alignment.center,
      children: [
        Text(text, textAlign: align, style: style(edge)),
        Text(text, textAlign: align, style: style(null)),
      ],
    );
  }
}

class RoundIconButton extends StatelessWidget {
  const RoundIconButton({super.key, required this.icon, required this.onTap, this.size = 48});
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        shape: const CircleBorder(),
        elevation: 3,
        shadowColor: const Color(0x55000000),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(width: size, height: size, child: Icon(icon, color: Palette.purple, size: size * 0.56)),
        ),
      );
}

class Hearts extends StatelessWidget {
  const Hearts({super.key, required this.count, this.size = 28});
  final int count;
  final double size;
  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Padding(
              padding: const EdgeInsets.only(left: 2),
              child: AnimatedScale(
                scale: i < count ? 1 : 0.8,
                duration: const Duration(milliseconds: 250),
                child: Icon(
                  Icons.favorite_rounded,
                  size: size,
                  color: i < count ? Palette.pink : const Color(0x66FFFFFF),
                  shadows: const [Shadow(color: Color(0x55000000), blurRadius: 4)],
                ),
              ),
            ),
        ],
      );
}

class ToolButton extends StatelessWidget {
  const ToolButton({super.key, required this.icon, required this.label, required this.count, required this.onTap, this.active = false});
  final IconData icon;
  final String label;
  final int count;
  final VoidCallback onTap;
  final bool active;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: active ? Palette.gold : Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 8, offset: Offset(0, 3))],
                  ),
                  child: Icon(icon, color: Palette.purple, size: 32),
                ),
                Positioned(
                  right: -4,
                  top: -4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(color: count > 0 ? Palette.pink : Palette.green, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white, width: 2)),
                    child: count > 0
                        ? Text('$count', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13))
                        : const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 15),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
              child: Text(label, style: const TextStyle(color: Palette.purple, fontWeight: FontWeight.w800, fontSize: 14)),
            ),
          ],
        ),
      );
}

class BigButton extends StatelessWidget {
  const BigButton({super.key, required this.text, required this.onTap, this.color = Palette.gold, this.textColor = Palette.deep, this.icon, this.width = 260, this.scale = 1});
  final double scale;
  final String text;
  final VoidCallback onTap;
  final Color color;
  final Color textColor;
  final IconData? icon;
  final double width;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: width * scale,
        height: 60 * scale,
        child: Material(
          color: color,
          borderRadius: BorderRadius.circular(30 * scale),
          elevation: 4,
          shadowColor: const Color(0x66000000),
          child: InkWell(
            borderRadius: BorderRadius.circular(30 * scale),
            onTap: onTap,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[Icon(icon, color: textColor, size: 26 * scale), SizedBox(width: 8 * scale)],
                Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 21 * scale, fontWeight: FontWeight.w900, color: textColor))),
              ],
            ),
          ),
        ),
      );
}

class ResultCard extends StatelessWidget {
  const ResultCard({super.key, required this.title, required this.subtitle, required this.stars, required this.primary, required this.onPrimary, this.secondary, this.onSecondary});
  final String title, subtitle, primary;
  final String? secondary;
  final int stars;
  final VoidCallback onPrimary;
  final VoidCallback? onSecondary;
  @override
  Widget build(BuildContext context) => Container(
        color: const Color(0x88140F38),
        alignment: Alignment.center,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.7, end: 1),
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutBack,
          // Bigger on tablets, like the rest of the screen.
          builder: (context, s, child) => Transform.scale(scale: s * (MediaQuery.sizeOf(context).shortestSide >= 600 ? 1.5 : 1.0), child: child),
          child: Container(
            width: 320,
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28), boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 24)]),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (stars > 0)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < 3; i++)
                        Padding(
                          padding: EdgeInsets.only(bottom: i == 1 ? 10 : 0, left: 4, right: 4),
                          child: CustomPaint(size: Size.square(i == 1 ? 50 : 40), painter: _StarPainter(i < stars)),
                        ),
                    ],
                  ),
                if (stars == 0) const Icon(Icons.heart_broken_rounded, color: Palette.pink, size: 56),
                const SizedBox(height: 12),
                Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Palette.deep)),
                const SizedBox(height: 6),
                Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, color: Color(0xFF6A6390), fontWeight: FontWeight.w600)),
                const SizedBox(height: 20),
                BigButton(key: const Key('result_primary'), text: primary, onTap: onPrimary, width: 260),
                if (secondary != null) ...[
                  const SizedBox(height: 12),
                  BigButton(key: const Key('result_secondary'), text: secondary!, onTap: onSecondary ?? () {}, color: Palette.purple, textColor: Colors.white, icon: Icons.play_circle_fill_rounded, width: 260),
                ],
              ],
            ),
          ),
        ),
      );
}

class _StarPainter extends CustomPainter {
  _StarPainter(this.on);
  final bool on;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    final path = starPath(size.width / 2);
    canvas.drawPath(path, Paint()..color = on ? Palette.gold : const Color(0xFFE2DEF2));
    canvas.drawPath(path, Paint()
      ..color = on ? const Color(0xFFE09A00) : const Color(0xFFCBC5E3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(covariant _StarPainter old) => old.on != on;
}
