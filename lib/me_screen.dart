import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'purchases.dart';
import 'store.dart';
import 'style_picker.dart';
import 'system_alarm.dart';
import 'theme.dart';

class MeScreen extends StatelessWidget {
  const MeScreen({
    super.key,
    required this.store,
    required this.isPro,
    required this.onUpgrade,
  });

  final Store store;
  final bool isPro;
  final VoidCallback onUpgrade;

  Widget _stat(String value, String label, IconData icon) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: WB.cardBox(),
      child: Column(
        children: [
          Icon(icon, color: WB.orange),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          ),
          Text(label, style: TextStyle(fontSize: 13, color: WB.muted)),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final streak = store.streakToday(now);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            const Text(
              'Me',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 18),
            Center(child: const Mascot(size: 120)),
            const SizedBox(height: 18),
            Row(
              children: [
                _stat('$streak', 'Day streak', Icons.local_fire_department),
                const SizedBox(width: 12),
                _stat(
                  '${store.bestStreak}',
                  'Best streak',
                  Icons.emoji_events_outlined,
                ),
                const SizedBox(width: 12),
                _stat(
                  '${store.winDays.length}',
                  'Mornings won',
                  Icons.wb_sunny_outlined,
                ),
              ],
            ),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: WB.cardBox(),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: WB.gradient,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.workspace_premium,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isPro ? 'Wake Battle Pro' : 'Free plan',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          isPro
                              ? 'All moves unlocked'
                              : '2 moves. Pro unlocks all 7.',
                          style: TextStyle(fontSize: 13, color: WB.muted),
                        ),
                      ],
                    ),
                  ),
                  if (!isPro)
                    FilledButton(
                      key: const Key('me_upgrade'),
                      onPressed: onUpgrade,
                      style: FilledButton.styleFrom(backgroundColor: WB.orange),
                      child: const Text('Try free'),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Colour',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: WB.muted,
              ),
            ),
            const SizedBox(height: 8),
            StylePicker(store: store),
            const SizedBox(height: 16),
            _row(Icons.restore, 'Restore purchase', () async {
              await Purchases.instance.restore();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Checking your purchases...')),
                );
              }
            }),
            if (SystemAlarm.on)
              _row(Icons.bug_report_outlined, 'Send crash report', () async {
                final path = await SystemAlarm.crashReportPath();
                if (path == null) return;
                if (!context.mounted) return;
                final size = MediaQuery.of(context).size;
                await SharePlus.instance.share(
                  ShareParams(
                    files: [XFile(path, mimeType: 'text/plain')],
                    subject: 'Wake Battle crash report',
                    // iPad needs a place to show the share box.
                    sharePositionOrigin: Rect.fromLTWH(
                      size.width / 2,
                      size.height / 2,
                      1,
                      1,
                    ),
                  ),
                );
              }),
            _row(Icons.privacy_tip_outlined, 'Privacy', () {
              showDialog<void>(
                context: context,
                builder: (c) => AlertDialog(
                  title: const Text('Privacy'),
                  content: const Text(
                    'The camera checks your move on this phone only. No video or photo is saved or sent anywhere. '
                    'Your alarm and streak stay on this phone.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(c),
                      child: const Text('OK'),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _row(IconData icon, String text, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: WB.cardBox(radius: 18),
          child: Row(
            children: [
              Icon(icon, color: WB.muted),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  text,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(Icons.chevron_right, color: WB.muted),
            ],
          ),
        ),
      ),
    ),
  );
}
