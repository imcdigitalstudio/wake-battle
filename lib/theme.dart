import 'package:material_ui/material_ui.dart';

/// Spoonly colors: warm cream, deep ink and a fresh tangerine.
class SP {
  static const orange = Color(0xFFFF6A3D);
  static const orangeDark = Color(0xFFE8501F);
  static const peach = Color(0xFFFFEDE5);
  static const bg = Color(0xFFFBF8F3);
  static const ink = Color(0xFF17171C);
  static const muted = Color(0xFF6E6E78);
  static const line = Color(0xFFEAE5DC);
  static const soft = Color(0xFFF3EFE8);

  static const protein = Color(0xFFEF5B5B);
  static const carbs = Color(0xFFF2A516);
  static const fat = Color(0xFF4C8DF6);

  static const green = Color(0xFF1FA35B);
  static const greenSoft = Color(0xFFE5F6EC);
  static const amber = Color(0xFFE59A0C);
  static const amberSoft = Color(0xFFFFF3DB);
  static const red = Color(0xFFE5484D);
  static const redSoft = Color(0xFFFDECEC);

  static const gradient = LinearGradient(
    colors: [Color(0xFFFF8A4C), Color(0xFFFF5A36)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static BoxDecoration card({double radius = 22, Color color = Colors.white, bool selected = false}) => BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: selected ? orange : line, width: selected ? 2 : 1),
    boxShadow: const [BoxShadow(color: Color(0x0D000000), blurRadius: 18, offset: Offset(0, 6))],
  );

  static ThemeData theme() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: orange, primary: orange, surface: bg),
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
      sliderTheme: const SliderThemeData(activeTrackColor: orange, thumbColor: orange, inactiveTrackColor: line),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : null),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? orange : null),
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
            borderRadius: BorderRadius.circular(18),
            boxShadow: off ? null : [BoxShadow(color: (dark ? SP.ink : SP.orange).withValues(alpha: 0.25), blurRadius: 16, offset: const Offset(0, 6))],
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
