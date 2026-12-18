import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'counters.dart';
import 'store.dart';
import 'theme.dart';

/// Your week of wake-ups, and a way to bring friends in.
class WeekScreen extends StatelessWidget {
  const WeekScreen({super.key, required this.store});

  final Store store;

  static const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = dayNumber(now);
    final monday = today - (now.weekday - 1);
    final wins = store.winDays;
    final weekWins = [for (var i = 0; i < 7; i++) wins.contains(monday + i)];
    final count = weekWins.where((w) => w).length;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            const Text(
              'Your week',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              '$count of 7 mornings won',
              style: const TextStyle(fontSize: 15, color: WB.muted),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 18, 14, 18),
              decoration: WB.cardBox(),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 0; i < 7; i++)
                    Column(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: weekWins[i] ? WB.gradient : null,
                            color: weekWins[i]
                                ? null
                                : (monday + i > today
                                      ? WB.bg
                                      : const Color(0xFFF3ECE3)),
                            border: monday + i == today
                                ? Border.all(color: WB.orange, width: 2)
                                : null,
                          ),
                          child: weekWins[i]
                              ? const Icon(
                                  Icons.local_fire_department,
                                  color: Colors.white,
                                  size: 20,
                                )
                              : null,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _letters[i],
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: monday + i == today ? WB.orange : WB.muted,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFF1C7), Color(0xFFFFE0CC)],
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Wake up together',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Friends who wake up together keep their streaks longer.',
                              style: TextStyle(
                                fontSize: 14,
                                color: WB.muted,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Mascot(size: 78),
                    ],
                  ),
                  const SizedBox(height: 16),
                  GradientButton(
                    key: const Key('invite'),
                    label: 'Invite a friend',
                    onTap: () => SharePlus.instance.share(
                      ShareParams(
                        text:
                            'I wake up with Wake Battle. The alarm stops only when you move. '
                            'My streak is ${store.streakToday(now)} days. Can you beat me?',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'Tips',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            const _Tip(
              icon: Icons.bedtime_outlined,
              text: 'Go to bed at the same time each night.',
            ),
            const _Tip(
              icon: Icons.wb_sunny_outlined,
              text: 'Open the curtains right after the alarm.',
            ),
            const _Tip(
              icon: Icons.water_drop_outlined,
              text: 'Drink a glass of water when you wake up.',
            ),
          ],
        ),
      ),
    );
  }
}

class _Tip extends StatelessWidget {
  const _Tip({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: WB.cardBox(radius: 18),
    child: Row(
      children: [
        Icon(icon, color: WB.orange),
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
