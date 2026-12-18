import 'package:material_ui/material_ui.dart';

/// Colors and styles from the bright design in Figma:
/// cream background, white cards, sunny orange and a clock mascot.
class WB {
  static const bg = Color(0xFFFFF8F0);
  static const card = Color(0xFFFFFFFF);
  static const line = Color(0xFFEFE6DA);
  static const text = Color(0xFF1D1B26);
  static const muted = Color(0xFF7A7585);
  static const orange = Color(0xFFFF6A1F);
  static const yellow = Color(0xFFFFB21E);
  static const red = Color(0xFFFF5E3A);
  static const purple = Color(0xFF8B5CF6);

  static const gradient = LinearGradient(colors: [yellow, red]);

  static const shadow = [
    BoxShadow(color: Color(0x148C4D1A), offset: Offset(0, 6), blurRadius: 18),
  ];

  static ThemeData theme() => ThemeData(
    brightness: Brightness.light,
    scaffoldBackgroundColor: bg,
    colorScheme: const ColorScheme.light(
      primary: orange,
      secondary: yellow,
      surface: card,
      onSurface: text,
    ),
    useMaterial3: true,
  );

  /// A white rounded card with a soft warm shadow.
  static BoxDecoration cardBox({double radius = 22, bool selected = false}) =>
      BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: shadow,
        border: selected ? Border.all(color: orange, width: 2) : null,
      );
}

/// The round alarm-clock mascot.
class Mascot extends StatelessWidget {
  const Mascot({super.key, this.size = 104});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: Image.asset(
        'assets/mascot.jpg',
        width: size,
        height: size,
        fit: BoxFit.cover,
      ),
    );
  }
}

/// The wide rounded yellow-to-orange button.
class GradientButton extends StatelessWidget {
  const GradientButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onTap == null ? 0.4 : 1,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: onTap,
          child: Ink(
            height: 58,
            decoration: BoxDecoration(
              gradient: WB.gradient,
              borderRadius: BorderRadius.circular(30),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x59FF661A),
                  offset: Offset(0, 8),
                  blurRadius: 20,
                ),
              ],
            ),
            child: Center(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
