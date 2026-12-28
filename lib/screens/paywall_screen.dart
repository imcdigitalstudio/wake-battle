import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../purchases.dart';
import '../theme.dart';

enum PaywallReason { welcome, limit, button, recipes, saved }

const termsUrl = 'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/';
const privacyUrl = 'https://github.com/imcdigitalstudio/wake-battle/blob/spoonly/store/privacy.md';

class PaywallScreen extends StatefulWidget {
  const PaywallScreen({super.key, required this.reason});
  final PaywallReason reason;

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  String _plan = yearlyId;
  bool _busy = false;

  Future<void> _start() async {
    setState(() => _busy = true);
    final msg = await Purchases.instance.buy(_plan);
    if (!mounted) return;
    setState(() => _busy = false);
    if (msg != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _close() => Navigator.of(context).maybePop();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        if (app.isPro) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && Navigator.of(context).canPop()) Navigator.of(context).pop();
          });
        }
        final p = Purchases.instance;
        final yearly = p.price(yearlyId, r'$29.99');
        final monthly = p.price(monthlyId, r'$4.99');
        return Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(key: const Key('paywall_close'), onPressed: _close, icon: const Icon(Icons.close_rounded, color: SP.muted)),
                    const Spacer(),
                    TextButton(onPressed: () => p.restore(), child: const Text('Restore')),
                  ],
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(22, 0, 22, 10),
                    children: [
                      Center(
                        child: Container(
                          width: 86,
                          height: 86,
                          decoration: BoxDecoration(gradient: SP.gradient, borderRadius: BorderRadius.circular(26)),
                          child: const Icon(Icons.restaurant_rounded, color: Colors.white, size: 50),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        switch (widget.reason) {
                          PaywallReason.limit => 'You used your 3 free photo scans today',
                          PaywallReason.recipes => 'Unlock all recipes',
                          PaywallReason.saved => 'Save meals with Pro',
                          _ => 'Spoonly Pro',
                        },
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w800, height: 1.15),
                      ),
                      const SizedBox(height: 8),
                      const Text('Reach your goal faster. Just snap your food.',
                          textAlign: TextAlign.center, style: TextStyle(fontSize: 15.5, color: SP.muted)),
                      const SizedBox(height: 20),
                      const _Benefit('Unlimited photo scans, every day'),
                      const _Benefit('All recipes, with calories counted'),
                      const _Benefit('Save meals and log them again in one tap'),
                      const _Benefit('Photos stay on your iPhone, never uploaded'),
                                                                  const SizedBox(height: 18),
                      _PlanCard(
                        key: const Key('plan_yearly'),
                        selected: _plan == yearlyId,
                        name: 'Yearly',
                        sub: '3 days free, then $yearly a year',
                        price: yearly,
                        badge: 'BEST VALUE',
                        onTap: () => setState(() => _plan = yearlyId),
                      ),
                      _PlanCard(
                        key: const Key('plan_monthly'),
                        selected: _plan == monthlyId,
                        name: 'Monthly',
                        sub: '3 days free, then $monthly a month',
                        price: monthly,
                        onTap: () => setState(() => _plan = monthlyId),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 6, 22, 4),
                  child: BigButton(key: const Key('start_trial'), label: 'Start 3-day free trial', busy: _busy, onTap: _start),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 26, vertical: 6),
                  child: Text(
                    'Free for 3 days, then the price above. It renews by itself until you cancel. '
                    'Cancel any time in Settings > Apple ID > Subscriptions, at least 24 hours before the trial ends.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11.5, color: SP.muted, height: 1.35),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton(onPressed: () => launchUrl(Uri.parse(termsUrl)), child: const Text('Terms of Use', style: TextStyle(fontSize: 12.5))),
                    const Text('·', style: TextStyle(color: SP.muted)),
                    TextButton(onPressed: () => launchUrl(Uri.parse(privacyUrl)), child: const Text('Privacy Policy', style: TextStyle(fontSize: 12.5))),
                    if (widget.reason != PaywallReason.limit) ...[
                      const Text('·', style: TextStyle(color: SP.muted)),
                      TextButton(key: const Key('paywall_later'), onPressed: _close, child: const Text('Not now', style: TextStyle(fontSize: 12.5))),
                    ],
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: const BoxDecoration(shape: BoxShape.circle, gradient: SP.gradient),
          child: const Icon(Icons.check_rounded, size: 17, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600))),
      ],
    ),
  );
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    super.key,
    required this.selected,
    required this.name,
    required this.sub,
    required this.price,
    required this.onTap,
    this.badge,
  });
  final bool selected;
  final String name;
  final String sub;
  final String price;
  final String? badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        decoration: SP.card(radius: 20, selected: selected),
        child: Row(
          children: [
            Icon(selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, color: selected ? SP.ink : SP.line),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                      if (badge != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: SP.amberSoft, borderRadius: BorderRadius.circular(100)),
                          child: Text(badge!, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFFB57200))),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(sub, style: const TextStyle(fontSize: 13, color: SP.muted)),
                ],
              ),
            ),
            Text(price, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }
}
