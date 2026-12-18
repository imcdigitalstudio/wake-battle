import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// First screen a new person sees.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key, required this.onNext});

  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight - 52),
              child: IntrinsicHeight(
                child: Column(
                  children: [
                    const Spacer(),
                    Container(
                      width: 230,
                      height: 230,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [Color(0xE6FFD38A), Color(0x00FFD38A)],
                        ),
                      ),
                      alignment: Alignment.center,
                      child: const Mascot(size: 180),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Wake Battle',
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.w800,
                        color: WB.text,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'The alarm stops only when you move.\nWake up with friends and see who gets up first.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        color: WB.muted,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 24),
                    const _Point(
                      icon: Icons.accessibility_new,
                      text: 'Easy moves: smile, arms up, walk',
                    ),
                    const _Point(
                      icon: Icons.groups_outlined,
                      text: 'Invite friends and compare streaks',
                    ),
                    const _Point(
                      icon: Icons.local_fire_department,
                      text: 'Build your wake-up streak',
                    ),
                    const Spacer(),
                    GradientButton(
                      key: const Key('welcome_next'),
                      label: "Let's start",
                      onTap: onNext,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Point extends StatelessWidget {
  const _Point({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: const Color(0xFFFFE7D3),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: WB.orange, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}
