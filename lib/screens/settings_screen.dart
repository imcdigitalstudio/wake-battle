import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../models.dart';
import '../plan.dart';
import '../theme.dart';
import 'onboarding_screen.dart';
import 'paywall_screen.dart';
import 'widgets.dart';

const supportUrl = 'https://github.com/imcdigitalstudio/wake-battle/blob/spoonly/store/support.md';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _editTargets(BuildContext context) async {
    final app = AppScope.of(context);
    final t = app.targets;
    final c = [
      TextEditingController(text: '${t.kcal}'),
      TextEditingController(text: '${t.protein}'),
      TextEditingController(text: '${t.carbs}'),
      TextEditingController(text: '${t.fat}'),
    ];
    const labels = ['Calories (kcal)', 'Protein (g)', 'Carbs (g)', 'Fat (g)'];
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Daily goals'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 4; i++)
              TextField(
                key: Key('target_$i'),
                controller: c[i],
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: labels[i]),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              app.store.resetTargets();
              Navigator.pop(d, true);
            },
            child: const Text('Use my plan'),
          ),
          TextButton(key: const Key('targets_save'), onPressed: () => Navigator.pop(d, false), child: const Text('Save')),
        ],
      ),
    );
    if (ok == null) return;
    if (ok == false) {
      int v(int i, int lo, int hi, int fb) => Units.clampInt(int.tryParse(c[i].text) ?? fb, lo, hi);
      app.store.targets = Targets(kcal: v(0, 1000, 6000, t.kcal), protein: v(1, 0, 500, t.protein), carbs: v(2, 0, 900, t.carbs), fat: v(3, 0, 400, t.fat));
    }
    app.changed();
  }

  Future<void> _wipe(BuildContext context) async {
    final app = AppScope.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Delete all my data?'),
        content: const Text('This removes your meals, weights and plan from this phone. It cannot be undone. Your subscription is not changed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Delete', style: TextStyle(color: SP.red))),
        ],
      ),
    );
    if (ok != true) return;
    app.store.wipeAll();
    app.changed();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final p = app.store.profile;
        final t = app.targets;
        return SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 110),
            children: [
              const Text('Settings', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              GestureDetector(
                onTap: app.isPro
                    ? null
                    : () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PaywallScreen(reason: PaywallReason.button))),
                child: Container(
                  key: const Key('pro_card'),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(gradient: app.isPro ? null : SP.gradient, color: app.isPro ? SP.ink : null, borderRadius: BorderRadius.circular(24)),
                  child: Row(
                    children: [
                      const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 30),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(app.isPro ? 'Spoonly Pro is on' : 'Try Spoonly Pro free',
                                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                            Text(app.isPro ? 'Unlimited photo scans. Thank you!' : 'Unlimited photo scans, 3 days free',
                                style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                      if (!app.isPro) const Icon(Icons.chevron_right_rounded, color: Colors.white),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              _Group([
                _Row(
                  k: 'set_targets',
                  icon: Icons.flag_rounded,
                  title: 'Daily goals',
                  value: '${t.kcal} kcal · P ${t.protein}g',
                  onTap: () => _editTargets(context),
                ),
                _Row(
                  k: 'set_plan',
                  icon: Icons.person_outline_rounded,
                  title: 'My plan',
                  value: '${Units.weight(p.weightKg, p.imperial, digits: 0)} → ${Units.weight(p.goalWeightKg, p.imperial, digits: 0)}',
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const OnboardingScreen(startStep: 1, editing: true))),
                ),
                _SwitchRow(
                  k: 'set_units',
                  icon: Icons.straighten_rounded,
                  title: 'Pounds and feet',
                  value: p.imperial,
                  onChanged: (v) {
                    p.imperial = v;
                    app.store.profile = p;
                    app.changed();
                  },
                ),
                if (app.ai.url.isNotEmpty)
                  _SwitchRow(
                    k: 'set_online_ai',
                    icon: Icons.auto_awesome_rounded,
                    title: 'Online AI scan (Google Gemini)',
                    value: app.store.onlineAi != false,
                    onChanged: (v) => app.setOnlineAi(v),
                  ),
                _SwitchRow(
                  k: 'set_halal',
                  icon: Icons.verified_rounded,
                  title: 'Halal check on packaged food',
                  value: app.store.halalCheck,
                  onChanged: (v) {
                    app.store.halalCheck = v;
                    app.changed();
                  },
                ),
              ]),
              const SizedBox(height: 14),
              _Group([
                _Row(icon: Icons.restore_rounded, title: 'Restore purchases', onTap: () async {
                  await app.purchases.restore();
                  if (context.mounted) toast(context, app.isPro ? 'Spoonly Pro is on' : 'No subscription found');
                }),
                _Row(icon: Icons.help_outline_rounded, title: 'Help and contact', onTap: () => launchUrl(Uri.parse(supportUrl))),
                _Row(icon: Icons.lock_outline_rounded, title: 'Privacy Policy', onTap: () => launchUrl(Uri.parse(privacyUrl))),
                _Row(icon: Icons.description_outlined, title: 'Terms of Use', onTap: () => launchUrl(Uri.parse(termsUrl))),
                _Row(icon: Icons.delete_outline_rounded, title: 'Delete all my data', danger: true, onTap: () => _wipe(context)),
              ]),
              const SizedBox(height: 16),
              Text(
                'Calories are estimates from photos and food data. Spoonly is not medical advice. '
                'Your plan uses about ${Plan.maintenanceKcal(p).round()} kcal a day to stay the same weight.',
                style: const TextStyle(fontSize: 12.5, color: SP.muted, height: 1.4),
              ),
              const SizedBox(height: 8),
              const Text('Spoonly 1.0 · IMC DIGITAL STUDIO', style: TextStyle(fontSize: 12.5, color: SP.muted)),
            ],
          ),
        );
      },
    );
  }
}

class _Group extends StatelessWidget {
  const _Group(this.children);
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: const BorderSide(color: SP.line)),
    child: Column(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          children[i],
          if (i < children.length - 1) const Divider(height: 1, indent: 56, color: SP.line),
        ],
      ],
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.title, required this.onTap, this.value, this.danger = false, this.k});
  final IconData icon;
  final String title;
  final String? value;
  final VoidCallback onTap;
  final bool danger;
  final String? k;

  @override
  Widget build(BuildContext context) => ListTile(
    key: k == null ? null : Key(k!),
    leading: Icon(icon, color: danger ? SP.red : SP.ink),
    title: Text(title, style: TextStyle(fontWeight: FontWeight.w700, color: danger ? SP.red : SP.ink)),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (value != null) Text(value!, style: const TextStyle(color: SP.muted, fontSize: 13.5)),
        const Icon(Icons.chevron_right_rounded, color: SP.muted),
      ],
    ),
    onTap: onTap,
  );
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({required this.icon, required this.title, required this.value, required this.onChanged, required this.k});
  final IconData icon;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;
  final String k;

  @override
  Widget build(BuildContext context) => SwitchListTile(
    key: Key(k),
    secondary: Icon(icon, color: SP.ink),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
    value: value,
    onChanged: onChanged,
  );
}
