import 'package:material_ui/material_ui.dart';

/// Spoonly colors: clean white, soft grey cards, black for actions,
/// and a warm orange only for the calorie flame.
class SP {
  static const orange = Color(0xFFFF6A3D);
  static const orangeDark = Color(0xFFE8501F);
  static const peach = Color(0xFFFFEDE5);
  static const bg = Color(0xFFF6F6F8);
  static const ink = Color(0xFF111114);
  static const muted = Color(0xFF8A8A93);
  static const line = Color(0xFFECECEF);
  static const soft = Color(0xFFF0F0F3);

  static const protein = Color(0xFFEF5B5B);
  static const carbs = Color(0xFFF2A516);
  static const fat = Color(0xFF4C8DF6);

  static const green = Color(0xFF1FA35B);
  static const greenSoft = Color(0xFFE5F6EC);
  static const amber = Color(0xFFE59A0C);
  static const amberSoft = Color(0xFFFFF3DB);
  static const red = Color(0xFFE5484D);
  static const redSoft = Color(0xFFFDECEC);

  /// Buttons and highlights are solid black.
  static const gradient = LinearGradient(
    colors: [Color(0xFF1C1C21), Color(0xFF111114)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static BoxDecoration card({double radius = 22, Color color = Colors.white, bool selected = false}) => BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: selected ? ink : const Color(0xFFF1F1F4), width: selected ? 2 : 1),
    boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 24, offset: Offset(0, 8))],
  );

  static ThemeData theme() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: ink, primary: ink, surface: bg),
      scaffoldBackgroundColor: bg,
      fontFamily: 'Inter',
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink),
      appBarTheme: const AppBarTheme(
        backgroundColor: bg,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(fontFamily: 'Inter', fontSize: 20, fontWeight: FontWeight.w800, color: ink),
      ),
      sliderTheme: const SliderThemeData(activeTrackColor: ink, thumbColor: ink, inactiveTrackColor: line),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : null),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? ink : null),
      ),
    );
  }
}

/// The big orange button used across the app.
class BigButton extends StatelessWidget {
  const BigButton({super.key, required this.label, required this.onTap, this.icon, this.busy = false, this.dark = false});
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool busy;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final off = onTap == null;
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: busy ? null : onTap,
        child: Container(
          height: 58,
          decoration: BoxDecoration(
            gradient: dark || off ? null : SP.gradient,
            color: off ? SP.line : (dark ? SP.ink : null),
            borderRadius: BorderRadius.circular(100),
            boxShadow: off ? null : [BoxShadow(color: SP.ink.withValues(alpha: 0.18), blurRadius: 16, offset: const Offset(0, 6))],
          ),
          alignment: Alignment.center,
          child: busy
              ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[Icon(icon, color: off ? SP.muted : Colors.white, size: 22), const SizedBox(width: 10)],
                    Text(label, style: TextStyle(color: off ? SP.muted : Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                  ],
                ),
        ),
      ),
    );
  }
}

String kcalText(num v) => v.round().toString();
String gText(num v) => '${v.round()}g';
