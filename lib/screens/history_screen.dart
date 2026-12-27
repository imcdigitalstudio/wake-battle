import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../theme.dart';
import 'paywall_screen.dart';
import 'widgets.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  static const freeShown = 10;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final all = app.store.history;
        final shown = app.isPro ? all : all.take(freeShown).toList();
        return Scaffold(
          appBar: AppBar(
            title: const Text('Scan history'),
            actions: [
              if (all.isNotEmpty)
                TextButton(
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (c) => AlertDialog(
                        title: const Text('Clear history?'),
                        content: const Text('This removes all your past scans from this phone.'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
                          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Clear')),
                        ],
                      ),
                    );
                    if (ok == true) {
                      app.store.clearHistory();
                      app.changed();
                    }
                  },
                  child: const Text('Clear'),
                ),
            ],
          ),
          body: all.isEmpty
              ? const Center(child: Text('No scans yet.', style: TextStyle(color: PP.muted, fontSize: 16)))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 30),
                  children: [
                    for (final h in shown)
                      HistoryRow(
                        product: h.product,
                        subtitle: '${h.product.brand.isEmpty ? '' : '${h.product.brand} · '}${_date(h.at)}',
                        onTap: () => app.showResult(context, h.product),
                      ),
                    if (!app.isPro && all.length > freeShown)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: BigButton(
                          label: 'See all ${all.length} scans with Pro',
                          icon: Icons.workspace_premium_rounded,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const PaywallScreen(reason: PaywallReason.button)),
                          ),
                        ),
                      ),
                  ],
                ),
        );
      },
    );
  }

  static String _date(DateTime d) {
    const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${m[d.month - 1]} ${d.day}';
  }
}
