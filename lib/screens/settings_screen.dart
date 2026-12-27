import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../theme.dart';
import 'history_screen.dart';
import 'paywall_screen.dart';

const supportEmail = 'imcdigitalstudio@gmail.com';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final checks = app.store.checks;
        void toggle(String k, bool on) {
          final c = {...checks};
          on ? c.add(k) : c.remove(k);
          app.store.checks = c;
          app.changed();
        }

        return Scaffold(
          appBar: AppBar(title: const Text('Settings')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 30),
            children: [
              if (!app.isPro)
                GestureDetector(
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PaywallScreen(reason: PaywallReason.button))),
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(gradient: PP.gradient, borderRadius: BorderRadius.circular(22)),
                    child: const Row(
                      children: [
                        Icon(Icons.workspace_premium_rounded, color: Colors.white, size: 34),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text('Get Pro: unlimited scans\n3 days free', style: TextStyle(color: Colors.white, fontSize: 16.5, fontWeight: FontWeight.w800, height: 1.3)),
                        ),
                        Icon(Icons.chevron_right_rounded, color: Colors.white),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 18),
              const _Head('What to check'),
              _Card(children: [
                _Switch('Halal', 'Always on', true, null),
                _Switch('Vegetarian', 'No meat, fish or gelatin', checks.contains('vegetarian'), (v) => toggle('vegetarian', v)),
                _Switch('Vegan', 'No animal products at all', checks.contains('vegan'), (v) => toggle('vegan', v)),
                _Switch('Health', 'Sugar, salt, fat and calories', checks.contains('health'), (v) => toggle('health', v)),
              ]),
              const SizedBox(height: 18),
              const _Head('Account'),
              _Card(children: [
                _Link('Scan history', Icons.history_rounded, () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HistoryScreen()))),
                _Link('Restore purchases', Icons.restore_rounded, () async {
                  await app.purchases.restore();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(app.isPro ? 'Pro is on.' : 'No active plan found.')),
                    );
                  }
                }),
                _Link('Manage subscription', Icons.credit_card_rounded,
                    () => launchUrl(Uri.parse('https://apps.apple.com/account/subscriptions'), mode: LaunchMode.externalApplication)),
              ]),
              const SizedBox(height: 18),
              const _Head('About'),
              _Card(children: [
                _Link('Contact us', Icons.mail_rounded, () => launchUrl(Uri.parse('mailto:$supportEmail?subject=LabelLight'))),
                _Link('Privacy Policy', Icons.lock_rounded, () => launchUrl(Uri.parse(privacyUrl))),
                _Link('Terms of Use', Icons.description_rounded, () => launchUrl(Uri.parse(termsUrl))),
              ]),
              const SizedBox(height: 18),
              const Text(
                'How the halal check works: LabelLight reads the ingredients and looks for pork, alcohol, blood and items that '
                'can come from them, like gelatin, E471 or carmine. "Doubtful" means scholars differ or the label does not say '
                'where it came from. This is a help for shopping, not a fatwa.\n\n'
                'Barcode data comes from Open Food Facts (openfoodfacts.org), a free food database made by volunteers, shared '
                'under the Open Database License. Photos of labels are read on your phone and never sent.\n\n'
                'Made by IMC DIGITAL STUDIO.',
                style: TextStyle(fontSize: 13, color: PP.muted, height: 1.45),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Head extends StatelessWidget {
  const _Head(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 8),
    child: Text(text.toUpperCase(), style: const TextStyle(fontSize: 12.5, letterSpacing: 1.1, fontWeight: FontWeight.w800, color: PP.muted)),
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    decoration: PP.card(radius: 20),
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    ),
  );
}

class _Switch extends StatelessWidget {
  const _Switch(this.title, this.sub, this.value, this.onChanged);
  final String title;
  final String sub;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile(
    value: value,
    onChanged: onChanged,
    activeThumbColor: Colors.white,
    activeTrackColor: PP.green,
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
    subtitle: Text(sub, style: const TextStyle(color: PP.muted, fontSize: 13)),
  );
}

class _Link extends StatelessWidget {
  const _Link(this.title, this.icon, this.onTap);
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon, color: PP.green),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
    trailing: const Icon(Icons.chevron_right_rounded, color: PP.muted),
    onTap: onTap,
  );
}
