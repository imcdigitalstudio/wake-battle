import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../demo.dart';
import '../theme.dart';
import 'history_screen.dart';
import 'paywall_screen.dart';
import 'photo_screen.dart';
import 'scan_screen.dart';
import 'settings_screen.dart';
import 'type_screen.dart';
import 'widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _open(BuildContext context, Widget screen) async {
    final app = AppScope.of(context);
    if (!await app.canScan(context)) return;
    if (!context.mounted) return;
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final history = app.store.history;
        return Scaffold(
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(gradient: PP.gradient, borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.eco_rounded, color: Colors.white, size: 24),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text('LabelLight', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (app.isPro)
                      const Pill('PRO', icon: Icons.workspace_premium_rounded)
                    else
                      GestureDetector(
                        key: const Key('free_left'),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const PaywallScreen(reason: PaywallReason.button)),
                        ),
                        child: Pill('${app.store.freeLeft} free today', color: PP.greenDark, icon: Icons.bolt_rounded),
                      ),
                    IconButton(
                      key: const Key('settings'),
                      onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
                      icon: const Icon(Icons.settings_rounded, color: PP.muted),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Text('Is it halal?\nIs it healthy?', style: TextStyle(fontSize: 32, height: 1.12, fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                const Text('Scan any food and know in seconds.', style: TextStyle(fontSize: 16, color: PP.muted)),
                const SizedBox(height: 22),
                GestureDetector(
                  key: const Key('scan_barcode'),
                  onTap: () => _open(context, const ScanScreen()),
                  child: Container(
                    height: 168,
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      gradient: PP.gradient,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: const [BoxShadow(color: Color(0x4412A150), blurRadius: 24, offset: Offset(0, 10))],
                    ),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('Scan barcode', style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
                              SizedBox(height: 6),
                              Text('Halal check, sugar, salt and calories', style: TextStyle(color: Color(0xE6FFFFFF), fontSize: 15, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                        Container(
                          width: 84,
                          height: 84,
                          decoration: BoxDecoration(color: const Color(0x33FFFFFF), borderRadius: BorderRadius.circular(24)),
                          child: const Icon(Icons.qr_code_scanner_rounded, color: Colors.white, size: 50),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _SmallAction(
                        key: const Key('photo_label'),
                        icon: Icons.photo_camera_rounded,
                        title: 'Photo of label',
                        sub: 'No barcode? Snap the ingredients',
                        onTap: () => _open(context, const PhotoScreen()),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _SmallAction(
                        key: const Key('type_ingredients'),
                        icon: Icons.edit_note_rounded,
                        title: 'Type it',
                        sub: 'Paste or type the ingredients',
                        onTap: () => _open(context, const TypeScreen()),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 26),
                Row(
                  children: [
                    Text(history.isEmpty ? 'Try an example' : 'Recent scans',
                        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                    const Spacer(),
                    if (history.isNotEmpty)
                      TextButton(
                        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HistoryScreen())),
                        child: const Text('See all', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                if (history.isEmpty)
                  for (final p in demoProducts.take(5))
                    HistoryRow(
                      key: Key('demo_${p.barcode}'),
                      product: p,
                      subtitle: 'Example: tap to see the check',
                      onTap: () => app.showResult(context, p),
                    )
                else
                  for (final h in history.take(6))
                    HistoryRow(product: h.product, onTap: () => app.showResult(context, h.product)),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SmallAction extends StatelessWidget {
  const _SmallAction({super.key, required this.icon, required this.title, required this.sub, required this.onTap});
  final IconData icon;
  final String title;
  final String sub;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 140,
        padding: const EdgeInsets.all(16),
        decoration: PP.card(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: PP.mint, borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: PP.green),
            ),
            const Spacer(),
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(sub, maxLines: 2, style: const TextStyle(fontSize: 12.5, color: PP.muted, height: 1.25)),
          ],
        ),
      ),
    );
  }
}
