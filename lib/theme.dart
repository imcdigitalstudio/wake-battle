import 'package:material_ui/material_ui.dart';

/// LabelLight colors and shapes: fresh green, warm white, clear verdict colors.
class PP {
  static const green = Color(0xFF12A150);
  static const greenDark = Color(0xFF0B7A3B);
  static const mint = Color(0xFFE6F6EC);
  static const bg = Color(0xFFF7F8F4);
  static const ink = Color(0xFF14211A);
  static const muted = Color(0xFF66736B);
  static const line = Color(0xFFE2E6DF);
  static const red = Color(0xFFE5484D);
  static const redSoft = Color(0xFFFDECEC);
  static const amber = Color(0xFFF2A516);
  static const amberSoft = Color(0xFFFFF4DC);
  static const blue = Color(0xFF2F7BEF);
  static const blueSoft = Color(0xFFE8F0FE);
  static const gray = Color(0xFF8A948E);
  static const graySoft = Color(0xFFF0F2EF);

  static const gradient = LinearGradient(
    colors: [Color(0xFF1DBF63), Color(0xFF0B8F46)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static BoxDecoration card({double radius = 22, Color color = Colors.white, bool selected = false}) => BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: selected ? green : line, width: selected ? 2 : 1),
    boxShadow: const [BoxShadow(color: Color(0x0F000000), blurRadius: 18, offset: Offset(0, 6))],
  );

  static ThemeData theme() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: green, primary: green, surface: bg),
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
    );
  }
}

/// The big green button used across the app.
class BigButton extends StatelessWidget {
  const BigButton({super.key, required this.label, required this.onTap, this.icon, this.busy = false});
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: busy ? null : onTap,
      child: Container(
        height: 58,
        decoration: BoxDecoration(
          gradient: PP.gradient,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [BoxShadow(color: Color(0x4012A150), blurRadius: 16, offset: Offset(0, 6))],
        ),
        alignment: Alignment.center,
        child: busy
            ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[Icon(icon, color: Colors.white, size: 22), const SizedBox(width: 10)],
                  Text(label, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                ],
              ),
      ),
    );
  }
}
