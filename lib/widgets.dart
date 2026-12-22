import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'catalog.dart';

/// Size factor: bigger on tablets.
double sizeK(BuildContext context) {
  final s = MediaQuery.sizeOf(context).shortestSide;
  if (s >= 900) return 1.75;
  return s >= 600 ? 1.45 : 1.0;
}

/// Cream text with a soft brown edge, so it reads on light and dark pictures.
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
      letterSpacing: 0.2,
      shadows: fg == null ? null : const [Shadow(color: Color(0x883E2316), blurRadius: 6, offset: Offset(0, 2))],
    );
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size * 0.16
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xE63E2316);
    return Stack(
      alignment: Alignment.center,
      children: [
        Text(text, textAlign: align, style: style(edge)),
        Text(text, textAlign: align, style: style(null)),
      ],
    );
  }
}

/// A picture button, like the glossy Undo or Shop buttons.
class PictureButton extends StatefulWidget {
  const PictureButton({super.key, required this.image, required this.onTap, this.size = 56, this.label, this.badge, this.badgeIcon, this.dim = false});
  final String image;
  final VoidCallback onTap;
  final double size;
  final String? label;
  final String? badge;
  final Widget? badgeIcon;
  final bool dim;
  @override
  State<PictureButton> createState() => _PictureButtonState();
}

class _PictureButtonState extends State<PictureButton> {
  bool down = false;
  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return GestureDetector(
      onTapDown: (_) => setState(() => down = true),
      onTapCancel: () => setState(() => down = false),
      onTapUp: (_) => setState(() => down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: down ? 0.9 : 1,
        duration: const Duration(milliseconds: 90),
        child: Opacity(
          opacity: widget.dim ? 0.55 : 1,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Image.asset(widget.image, width: s, height: s, fit: BoxFit.contain),
                  if (widget.badge != null || widget.badgeIcon != null)
                    Positioned(
                      right: -s * 0.12,
                      top: -s * 0.08,
                      child: Container(
                        padding: EdgeInsets.symmetric(horizontal: s * 0.1, vertical: s * 0.03),
                        decoration: BoxDecoration(
                          color: Palette.pink,
                          borderRadius: BorderRadius.circular(s * 0.25),
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child:
                            widget.badgeIcon ??
                            Text(
                              widget.badge!,
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: s * 0.22),
                            ),
                      ),
                    ),
                ],
              ),
              if (widget.label != null) ...[
                SizedBox(height: s * 0.06),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: s * 0.16, vertical: s * 0.04),
                  decoration: BoxDecoration(
                    color: Palette.cream,
                    borderRadius: BorderRadius.circular(s * 0.3),
                    boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 4, offset: Offset(0, 2))],
                  ),
                  child: Text(
                    widget.label!,
                    maxLines: 1,
                    style: TextStyle(color: Palette.deep, fontWeight: FontWeight.w800, fontSize: s * 0.22),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Coin count in a cream pill.
class CoinPill extends StatelessWidget {
  const CoinPill({super.key, required this.coins, this.k = 1});
  final int coins;
  final double k;
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.fromLTRB(5 * k, 4 * k, 14 * k, 4 * k),
    decoration: BoxDecoration(
      color: Palette.cream,
      borderRadius: BorderRadius.circular(24 * k),
      boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 6, offset: Offset(0, 2))],
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset('assets/ui/coin.png', width: 30 * k, height: 30 * k),
        SizedBox(width: 6 * k),
        Text(
          '$coins',
          key: const Key('coins'),
          style: TextStyle(fontSize: 18 * k, fontWeight: FontWeight.w900, color: Palette.deep),
        ),
      ],
    ),
  );
}

class Pill extends StatelessWidget {
  const Pill({super.key, required this.text, this.k = 1, this.icon, this.onTap});
  final String text;
  final double k;
  final IconData? icon;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      height: 38 * k,
      padding: EdgeInsets.symmetric(horizontal: (icon == null ? 16 : 10) * k),
      decoration: BoxDecoration(
        color: Palette.cream,
        borderRadius: BorderRadius.circular(24 * k),
        boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) Icon(icon, color: Palette.brown, size: 24 * k),
          if (icon != null && text.isNotEmpty) SizedBox(width: 4 * k),
          if (text.isNotEmpty)
            Text(
              text,
              style: TextStyle(fontSize: 18 * k, fontWeight: FontWeight.w900, color: Palette.deep),
            ),
        ],
      ),
    ),
  );
}

class BigButton extends StatelessWidget {
  const BigButton({super.key, required this.text, required this.onTap, this.color = Palette.caramel, this.textColor = Colors.white, this.image, this.icon, this.width = 260, this.scale = 1});
  final double scale;
  final String text;
  final VoidCallback onTap;
  final Color color;
  final Color textColor;
  final String? image;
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
            if (image != null) ...[Image.asset(image!, width: 38 * scale, height: 38 * scale), SizedBox(width: 8 * scale)],
            if (icon != null) ...[Icon(icon, color: textColor, size: 28 * scale), SizedBox(width: 8 * scale)],
            Flexible(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 21 * scale,
                  fontWeight: FontWeight.w900,
                  color: textColor,
                  shadows: textColor == Colors.white ? const [Shadow(color: Color(0x55000000), blurRadius: 3, offset: Offset(0, 1))] : null,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// A cream card in the middle of the screen, on a dark veil.
class CenterCard extends StatelessWidget {
  const CenterCard({super.key, required this.children, this.width = 330});
  final List<Widget> children;
  final double width;
  @override
  Widget build(BuildContext context) {
    final k = sizeK(context);
    return Container(
      color: const Color(0x99201008),
      alignment: Alignment.center,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.7, end: 1),
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutBack,
        builder: (_, s, child) => Transform.scale(scale: s * k, child: child),
        child: Container(
          width: width,
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
          decoration: BoxDecoration(
            color: Palette.cream,
            borderRadius: BorderRadius.circular(28),
            boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 24)],
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: children),
        ),
      ),
    );
  }
}

class Stars extends StatelessWidget {
  const Stars({super.key, required this.count, this.size = 44});
  final int count;
  final double size;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < 3; i++)
        Padding(
          padding: EdgeInsets.only(bottom: i == 1 ? size * 0.25 : 0, left: 3, right: 3),
          child: CustomPaint(size: Size.square(i == 1 ? size * 1.25 : size), painter: _StarPainter(i < count)),
        ),
    ],
  );
}

Path starPath(double r) {
  final p = Path();
  for (var i = 0; i < 10; i++) {
    final rr = i.isEven ? r : r * 0.48;
    final a = -pi / 2 + i * pi / 5;
    final pt = Offset(cos(a) * rr, sin(a) * rr);
    i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
  }
  return p..close();
}

class _StarPainter extends CustomPainter {
  _StarPainter(this.on);
  final bool on;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    final path = starPath(size.width / 2);
    canvas.drawPath(path, Paint()..color = on ? Palette.gold : const Color(0xFFE9DCCB));
    canvas.drawPath(
      path,
      Paint()
        ..color = on ? const Color(0xFFD08A00) : const Color(0xFFD4C3AE)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _StarPainter old) => old.on != on;
}
