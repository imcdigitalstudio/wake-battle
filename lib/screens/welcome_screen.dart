import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../theme.dart';
import 'paywall_screen.dart';

/// First open: what the app does, then what to check.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  int _page = 0;
  final Set<String> _checks = {'halal', 'health'};

  Future<void> _next() async {
    if (_page < 2) {
      setState(() => _page++);
      return;
    }
    final app = AppScope.of(context);
    app.store.checks = _checks;
    if (!app.isPro) {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PaywallScreen(reason: PaywallReason.welcome)));
    }
    app.store.onboarded = true;
    app.changed();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      const _Intro(
        icon: Icons.verified_rounded,
        title: 'Is it halal?\nKnow in seconds.',
        text: 'Scan a barcode or snap the label. We find pork, alcohol, gelatin, E120, E471 and more, and tell you why.',
      ),
      const _Intro(
        icon: Icons.favorite_rounded,
        title: 'Is it good\nfor your family?',
        text: 'See sugar, salt, fat and calories in simple colors. Pick better snacks for your kids.',
      ),
      _Choose(
        checks: _checks,
        onChanged: (k, on) => setState(() => on ? _checks.add(k) : _checks.remove(k)),
      ),
    ];
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
          child: Column(
            children: [
              Row(
                children: [
                  for (var i = 0; i < 3; i++)
                    Expanded(
                      child: Container(
                        height: 5,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(color: i <= _page ? PP.green : PP.line, borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                ],
              ),
              Expanded(child: AnimatedSwitcher(duration: const Duration(milliseconds: 300), child: KeyedSubtree(key: ValueKey(_page), child: pages[_page]))),
              BigButton(key: const Key('welcome_next'), label: _page < 2 ? 'Continue' : 'Start scanning', onTap: _next),
            ],
          ),
        ),
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro({required this.icon, required this.title, required this.text});
  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 170,
          height: 170,
          decoration: BoxDecoration(gradient: PP.gradient, borderRadius: BorderRadius.circular(48),
              boxShadow: const [BoxShadow(color: Color(0x4412A150), blurRadius: 30, offset: Offset(0, 14))]),
          child: Icon(icon, size: 96, color: Colors.white),
        ),
        const SizedBox(height: 36),
        Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, height: 1.12)),
        const SizedBox(height: 14),
        Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16.5, color: PP.muted, height: 1.4)),
      ],
    );
  }
}

class _Choose extends StatelessWidget {
  const _Choose({required this.checks, required this.onChanged});
  final Set<String> checks;
  final void Function(String, bool) onChanged;

  @override
  Widget build(BuildContext context) {
    Widget tile(String k, IconData icon, String title, String sub, {bool locked = false}) {
      final on = locked || checks.contains(k);
      return GestureDetector(
        key: Key('choose_$k'),
        onTap: locked ? null : () => onChanged(k, !on),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: PP.card(selected: on),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(color: PP.mint, borderRadius: BorderRadius.circular(14)),
                child: Icon(icon, color: PP.green),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    Text(sub, style: const TextStyle(fontSize: 13.5, color: PP.muted)),
                  ],
                ),
              ),
              Icon(on ? Icons.check_circle_rounded : Icons.circle_outlined, color: on ? PP.green : PP.line, size: 28),
            ],
          ),
        ),
      );
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('What should we check?', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
        const SizedBox(height: 6),
        const Text('You can change this later.', style: TextStyle(fontSize: 15.5, color: PP.muted)),
        const SizedBox(height: 22),
        tile('halal', Icons.verified_rounded, 'Halal', 'Pork, alcohol, gelatin and more', locked: true),
        tile('health', Icons.favorite_rounded, 'Health', 'Sugar, salt, fat, calories'),
        tile('vegetarian', Icons.egg_alt_rounded, 'Vegetarian', 'No meat, fish or gelatin'),
        tile('vegan', Icons.eco_rounded, 'Vegan', 'No animal products'),
      ],
    );
  }
}
