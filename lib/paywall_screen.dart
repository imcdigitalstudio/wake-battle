import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'purchases.dart';
import 'theme.dart';

class PaywallScreen extends StatefulWidget {
  const PaywallScreen({super.key, required this.onClose});

  final VoidCallback onClose;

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
    if (msg != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  Widget _link(String t, VoidCallback onTap, {Key? key}) => TextButton(
    key: key,
    onPressed: onTap,
    style: TextButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      minimumSize: const Size(0, 32),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    child: Text(t, style: TextStyle(fontSize: 12, color: WB.muted)),
  );

  Widget _benefit(String t) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: WB.gradient,
          ),
          child: const Icon(Icons.check, size: 16, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            t,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );

  Widget _planCard(
    String id,
    String name,
    String sub,
    String price, {
    String? badge,
  }) {
    final sel = _plan == id;
    return GestureDetector(
      onTap: () => setState(() => _plan = id),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        decoration: WB.cardBox(radius: 20, selected: sel),
        child: Row(
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: sel ? WB.gradient : null,
                border: sel ? null : Border.all(color: WB.line, width: 2),
              ),
              child: sel
                  ? const Icon(Icons.check, size: 14, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (badge != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: WB.orange.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(100),
                          ),
                          child: Text(
                            badge,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: WB.orange,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  Text(sub, style: TextStyle(fontSize: 13, color: WB.muted)),
                ],
              ),
            ),
            Text(
              price,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = Purchases.instance;
    final yearly = p.price(yearlyId, r'$29.99');
    final monthly = p.price(monthlyId, r'$7.99');
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: WB.orange.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Text(
                          '3 DAYS FREE',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: WB.orange,
                          ),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        key: const Key('paywall_close'),
                        tooltip: 'Close',
                        onPressed: widget.onClose,
                        icon: Icon(Icons.close, color: WB.muted),
                        style: IconButton.styleFrom(backgroundColor: WB.card),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Win every morning',
                              style: TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w800,
                                height: 1.15,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Free for 3 days. Cancel anytime.',
                              style: TextStyle(fontSize: 15, color: WB.muted),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Mascot(size: 110),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: WB.cardBox(),
                    child: Column(
                      children: [
                        _benefit('All 7 wake-up moves'),
                        _benefit('Squats, push-ups, walk and stretch'),
                        _benefit('Are-you-awake check after 5 minutes'),
                        _benefit('No ads, ever'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  _planCard(
                    yearlyId,
                    'Yearly',
                    r'Only $2.50 a month, billed yearly',
                    yearly,
                    badge: 'Save 69%',
                  ),
                  _planCard(
                    monthlyId,
                    'Monthly',
                    'Billed every month',
                    monthly,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Payment is charged to your account when the free trial ends. The plan renews automatically unless you cancel at least 24 hours before the end of the period.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: WB.muted),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
              child: Column(
                children: [
                  GradientButton(
                    label: _busy ? 'Opening store...' : 'Start 3 days free',
                    onTap: _busy ? null : _start,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Then ${_plan == yearlyId ? '$yearly a year' : '$monthly a month'}. Auto-renews. Cancel anytime in your store settings.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: WB.muted),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _link('Restore', () => Purchases.instance.restore()),
                      _link(
                        'Terms of Use',
                        () => launchUrl(Uri.parse(termsUrl)),
                        key: const Key('terms_link'),
                      ),
                      _link(
                        'Privacy Policy',
                        () => launchUrl(Uri.parse(privacyUrl)),
                        key: const Key('privacy_link'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Apple's standard terms of use and our privacy policy page.
const termsUrl =
    'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/';
const privacyUrl =
    'https://github.com/imcdigitalstudio/wake-battle/blob/main/PRIVACY.md';
