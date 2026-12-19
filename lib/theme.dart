import 'package:material_ui/material_ui.dart';

/// Goes up by one each time the colour style changes, so the app redraws.
final styleChanged = ValueNotifier<int>(0);

/// Switches the whole app to [s].
void switchStyle(AppStyle s) {
  WB.use(s);
  styleChanged.value++;
}

/// The two colour styles a person can pick: blue or pink.
enum AppStyle { blue, pink }

/// Colours of the current style. Call [WB.use] to switch.
/// The names (orange, yellow, red) are the main, light and deep accents.
class WB {
  static AppStyle style = AppStyle.blue;

  static Color bg = const Color(0xFFF2F6FF);
  static Color card = const Color(0xFFFFFFFF);
  static Color line = const Color(0xFFDDE6F7);
  static Color text = const Color(0xFF14213D);
  static Color muted = const Color(0xFF6B7896);
  static Color orange = const Color(0xFF2F6BFF);
  static Color yellow = const Color(0xFF3EC5FF);
  static Color red = const Color(0xFF3D4BFF);
  static Color purple = const Color(0xFF8B5CF6);
  static Color tint = const Color(0xFFE1EBFF);
  static Color tint2 = const Color(0xFFDDF5FF);
  static Color emptyDay = const Color(0xFFE6ECF7);
  static Color glow = const Color(0x592F6BFF);

  static LinearGradient get gradient => LinearGradient(colors: [yellow, red]);

  static List<BoxShadow> get shadow => [
    BoxShadow(
      color: text.withValues(alpha: 0.07),
      offset: const Offset(0, 6),
      blurRadius: 18,
    ),
  ];

  static void use(AppStyle s) {
    style = s;
    if (s == AppStyle.blue) {
      bg = const Color(0xFFF2F6FF);
      line = const Color(0xFFDDE6F7);
      text = const Color(0xFF14213D);
      muted = const Color(0xFF6B7896);
      orange = const Color(0xFF2F6BFF);
      yellow = const Color(0xFF3EC5FF);
      red = const Color(0xFF3D4BFF);
      tint = const Color(0xFFE1EBFF);
      tint2 = const Color(0xFFDDF5FF);
      emptyDay = const Color(0xFFE6ECF7);
      glow = const Color(0x592F6BFF);
    } else {
      bg = const Color(0xFFFFF4F8);
      line = const Color(0xFFF6DDE7);
      text = const Color(0xFF2B1B24);
      muted = const Color(0xFF8A6B79);
      orange = const Color(0xFFFF4F9A);
      yellow = const Color(0xFFFF9AC8);
      red = const Color(0xFFE6337F);
      tint = const Color(0xFFFFE1EE);
      tint2 = const Color(0xFFFFEAF3);
      emptyDay = const Color(0xFFF7E6EE);
      glow = const Color(0x59FF4F9A);
    }
  }

  static ThemeData theme() => ThemeData(
    brightness: Brightness.light,
    scaffoldBackgroundColor: bg,
    colorScheme: ColorScheme.light(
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

/// The Wake Battle logo: the boxing alarm clock.
class Mascot extends StatelessWidget {
  const Mascot({super.key, this.size = 104});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.24),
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
