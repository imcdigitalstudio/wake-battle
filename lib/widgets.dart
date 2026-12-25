import 'package:material_ui/material_ui.dart';

import 'catalog.dart';

/// Size factor: bigger on tablets.
double sizeK(BuildContext context) {
  final s = MediaQuery.sizeOf(context).shortestSide;
  if (s >= 900) return 1.6;
  return s >= 600 ? 1.35 : 1.0;
}

String shortNumber(int n) {
  if (n >= 1000000000) return '${(n / 1000000000).toStringAsFixed(n >= 10000000000 ? 0 : 1)}B';
  if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(n >= 10000000 ? 0 : 1)}M';
  if (n >= 10000) return '${(n / 1000).toStringAsFixed(n >= 100000 ? 0 : 1)}K';
  if (n >= 1000) {
    final s = n.toString();
    return '${s.substring(0, s.length - 3)},${s.substring(s.length - 3)}';
  }
  return '$n';
}

/// White text with a dark navy edge, so it reads on snow and sky.
class OutlinedText extends StatelessWidget {
  const OutlinedText(this.text, {super.key, this.size = 18, this.color = Colors.white, this.edge = Palette.deep, this.weight = FontWeight.w900, this.align = TextAlign.center});
  final String text;
  final double size;
  final Color color;
  final Color edge;
  final FontWeight weight;
  final TextAlign align;
  @override
  Widget build(BuildContext context) {
    TextStyle style(Paint? fg) => TextStyle(
      fontSize: size,
      fontWeight: weight,
      color: fg == null ? color : null,
      foreground: fg,
      height: 1.1,
      shadows: fg == null ? null : [Shadow(color: edge.withValues(alpha: 0.5), blurRadius: 6, offset: const Offset(0, 3))],
    );
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size * 0.18
      ..strokeJoin = StrokeJoin.round
      ..color = edge;
    return Stack(
      alignment: Alignment.center,
      children: [
        Text(text, textAlign: align, style: style(p)),
        Text(text, textAlign: align, style: style(null)),
      ],
    );
  }
}

/// A big, round, bouncy button.
class ChunkyButton extends StatefulWidget {
  const ChunkyButton({super.key, required this.child, required this.onTap, this.color = Palette.green, this.shade, this.width, this.height = 56, this.radius = 18, this.enabled = true});
  final Widget child;
  final VoidCallback? onTap;
  final Color color;
  final Color? shade;
  final double? width;
  final double height;
  final double radius;
  final bool enabled;
  @override
  State<ChunkyButton> createState() => _ChunkyButtonState();
}

class _ChunkyButtonState extends State<ChunkyButton> {
  bool down = false;
  @override
  Widget build(BuildContext context) {
    final on = widget.enabled && widget.onTap != null;
    final c = on ? widget.color : const Color(0xFF9AA7B8);
    final shade = on ? (widget.shade ?? Color.lerp(c, Colors.black, 0.32)!) : const Color(0xFF6E7A8A);
    const depth = 5.0;
    return GestureDetector(
      onTapDown: on ? (_) => setState(() => down = true) : null,
      onTapCancel: () => setState(() => down = false),
      onTapUp: (_) => setState(() => down = false),
      onTap: on ? widget.onTap : null,
      child: SizedBox(
        width: widget.width,
        height: widget.height + depth,
        child: Stack(
          children: [
            Positioned.fill(
              top: depth,
              child: DecoratedBox(decoration: BoxDecoration(color: shade, borderRadius: BorderRadius.circular(widget.radius))),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 70),
              left: 0,
              right: 0,
              top: down ? depth - 1 : 0,
              height: widget.height,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(widget.radius),
                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color.lerp(c, Colors.white, 0.25)!, c]),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.55), width: 2),
                ),
                alignment: Alignment.center,
                child: widget.child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The coin count at the top.
class CoinPill extends StatelessWidget {
  const CoinPill({super.key, required this.coins, this.onTap});
  final int coins;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      height: 40,
      padding: const EdgeInsets.only(left: 4, right: 10),
      decoration: BoxDecoration(
        color: Palette.deep.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset('assets/items/coin.png', width: 32, height: 32),
          const SizedBox(width: 6),
          OutlinedText(shortNumber(coins), size: 19),
          if (onTap != null) ...[
            const SizedBox(width: 6),
            Container(
              width: 22,
              height: 22,
              decoration: const BoxDecoration(color: Palette.green, shape: BoxShape.circle),
              child: const Icon(Icons.add, size: 18, color: Colors.white),
            ),
          ],
        ],
      ),
    ),
  );
}

/// A round icon button for the top bar.
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({super.key, this.icon, this.image, required this.onTap, this.color = Palette.blue, this.size = 46, this.dot = false});
  final IconData? icon;
  final String? image;
  final VoidCallback onTap;
  final Color color;
  final double size;
  final bool dot;
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color.lerp(color, Colors.white, 0.3)!, color]),
            border: Border.all(color: Colors.white, width: 2.5),
            boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 6, offset: Offset(0, 3))],
          ),
          alignment: Alignment.center,
          child: image != null
              ? Padding(padding: EdgeInsets.all(size * 0.14), child: Image.asset(image!))
              : Icon(icon, color: Colors.white, size: size * 0.55),
        ),
        if (dot)
          Positioned(
            right: -2,
            top: -2,
            child: Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(color: Palette.red, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
            ),
          ),
      ],
    ),
  );
}

/// A white card with a title, used by the shop and the pop-ups.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.title, this.onClose, this.width = 340});
  final Widget child;
  final String? title;
  final VoidCallback? onClose;
  final double width;
  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: width,
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F9FF),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white, width: 4),
        boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 24, offset: Offset(0, 10))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 44),
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [Color(0xFF3D8BFF), Color(0xFF2361D8)]),
                borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
              ),
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  OutlinedText(title!, size: 24),
                  if (onClose != null)
                    Positioned(
                      right: -36,
                      child: GestureDetector(
                        onTap: onClose,
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(color: Palette.red, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2.5)),
                          child: const Icon(Icons.close, color: Colors.white, size: 20),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          Padding(padding: const EdgeInsets.all(16), child: child),
        ],
      ),
    ),
  );
}

/// Shows a pop-up panel over the screen.
Future<T?> showPanel<T>(BuildContext context, Widget Function(BuildContext) builder) => showGeneralDialog<T>(
  context: context,
  barrierDismissible: true,
  barrierLabel: 'close',
  barrierColor: const Color(0x99061226),
  transitionDuration: const Duration(milliseconds: 220),
  pageBuilder: (c, _, _) => Material(type: MaterialType.transparency, child: builder(c)),
  transitionBuilder: (c, a, _, child) => ScaleTransition(
    scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack),
    child: FadeTransition(opacity: a, child: child),
  ),
);
