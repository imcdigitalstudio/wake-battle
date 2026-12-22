import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'catalog.dart';
import 'cup_view.dart';
import 'game_screen.dart';
import 'levels.dart';
import 'privacy.dart';
import 'services.dart';
import 'shop_screen.dart';
import 'widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.services});
  final Services services;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _float = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat(reverse: true);

  Services get s => widget.services;

  @override
  void initState() {
    super.initState();
    s.state.addListener(_changed);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    s.state.removeListener(_changed);
    _float.dispose();
    super.dispose();
  }

  /// The weekly drink goal: serve drinks all week, then open the prize box.
  Widget _weekly(double k) {
    final st = s.state;
    final served = min(st.weekServed, Coins.weeklyGoal);
    final ready = st.weekReady;
    final done = st.weekClaimed;
    return Container(
      key: const Key('weekly'),
      width: 300 * k,
      padding: EdgeInsets.fromLTRB(14 * k, 10 * k, 14 * k, 12 * k),
      decoration: BoxDecoration(
        color: const Color(0xE6FFF6EA),
        borderRadius: BorderRadius.circular(18 * k),
        boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 10, offset: Offset(0, 4))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(done ? Icons.check_circle_rounded : Icons.card_giftcard_rounded, color: Palette.brown, size: 22 * k),
              SizedBox(width: 8 * k),
              Expanded(
                child: Text(
                  done ? 'Weekly prize opened! New goal on Monday.' : 'Weekly goal: serve ${Coins.weeklyGoal} drinks',
                  style: TextStyle(fontSize: 14 * k, fontWeight: FontWeight.w900, color: Palette.deep),
                ),
              ),
              if (!done) Text('$served / ${Coins.weeklyGoal}', key: const Key('weekly_count'), style: TextStyle(fontSize: 13 * k, fontWeight: FontWeight.w800, color: Palette.brown)),
            ],
          ),
          if (!done) ...[
            SizedBox(height: 8 * k),
            if (ready)
              BigButton(key: const Key('open_prize'), scale: k * 0.85, width: 240, text: 'Open prize  +${Coins.weeklyPrize}', icon: Icons.redeem_rounded, color: Palette.green, onTap: _claimWeekly)
            else
              ClipRRect(
                borderRadius: BorderRadius.circular(8 * k),
                child: LinearProgressIndicator(value: served / Coins.weeklyGoal, minHeight: 10 * k, color: const Color(0xFFE09A2B), backgroundColor: const Color(0x33000000)),
              ),
          ],
        ],
      ),
    );
  }

  Future<void> _claimWeekly() async {
    final got = await s.state.claimWeekly();
    if (got > 0) s.sfx.play('coin');
  }

  Future<void> _play([int? n]) async {
    s.sfx.play('button');
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GameScreen(services: s, levelNumber: n ?? s.state.level),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _daily() async {
    s.sfx.play('button');
    if (s.state.dailyDoneToday(DateTime.now())) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('You finished today\'s puzzle. A new one comes tomorrow!', textAlign: TextAlign.center),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => GameScreen(services: s, levelNumber: 0, daily: true)));
    if (mounted) setState(() {});
  }

  void _shop() {
    s.sfx.play('button');
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => ShopScreen(services: s)));
  }

  @override
  Widget build(BuildContext context) {
    final st = s.state;
    final k = sizeK(context);
    final world = worldFor(st.level);
    final inWorld = (st.level - 1) % levelsPerWorld + 1;
    final dailyDone = st.dailyDoneToday(DateTime.now());
    final style = st.cupData.number;
    return Scaffold(
      backgroundColor: Palette.deep,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(world.image, fit: BoxFit.cover),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x55FFF4E2), Color(0x00FFF4E2), Color(0x55201008)]),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              // On short screens, shrink everything a little so it all fits.
              builder: (context, c) => FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(
                  width: c.maxWidth,
                  height: max(c.maxHeight, 720 * k),
                  child: Column(
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(12 * k, 8 * k, 12 * k, 0),
                        child: Row(
                          children: [
                            PictureButton(key: const Key('settings'), image: 'assets/ui/btn-settings.png', size: 50 * k, onTap: () => _settings(context)),
                            SizedBox(width: 8 * k),
                            Pill(key: const Key('levels'), text: '', icon: Icons.grid_view_rounded, k: k, onTap: () => _levels(context)),
                            const Spacer(),
                            CoinPill(coins: st.coins, k: k),
                          ],
                        ),
                      ),
                      const Spacer(),
                      AnimatedBuilder(
                        animation: _float,
                        builder: (_, child) => Transform.translate(offset: Offset(0, -6 * Curves.easeInOut.transform(_float.value)), child: child),
                        child: Image.asset('assets/ui/logo.png', width: min(min(MediaQuery.sizeOf(context).width * 0.92, 560 * k), c.maxHeight * 0.3 * 1.75)),
                      ),

                      const Spacer(),
                      SizedBox(
                        height: 150 * k,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            for (final (i, cup) in const [
                              [0, 1, 0, 1],
                              [3, 4, 3],
                              [7, 7, 5, 5],
                            ].indexed)
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: 10 * k),
                                child: CupView(style: style, layers: layersOf(cup, 0), width: min(150 * k * cupAspect(style), 72 * k), seed: i),
                              ),
                          ],
                        ),
                      ),
                      SizedBox(height: 4 * k),
                      OutlinedText('${world.name}  ·  $inWorld / $levelsPerWorld', size: 16 * k, weight: FontWeight.w800),
                      SizedBox(height: 14 * k),
                      BigButton(key: const Key('play'), scale: k, text: 'Play  Level ${st.level}', icon: Icons.local_cafe_rounded, onTap: _play),
                      SizedBox(height: 14 * k),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          PictureButton(
                            key: const Key('daily'),
                            image: 'assets/ui/btn-daily.png',
                            size: 66 * k,
                            label: dailyDone ? 'Done today' : 'Daily',
                            badgeIcon: dailyDone ? const Icon(Icons.check_rounded, color: Colors.white, size: 16) : null,
                            onTap: _daily,
                          ),
                          SizedBox(width: 40 * k),
                          PictureButton(key: const Key('shop'), image: 'assets/ui/btn-shop.png', size: 66 * k, label: 'Shop', onTap: _shop),
                        ],
                      ),
                      SizedBox(height: 14 * k),
                      _weekly(k),
                      const Spacer(),
                      const OutlinedText('by IMC DIGITAL STUDIO', size: 12, weight: FontWeight.w600),
                      const SizedBox(height: 10),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _levels(BuildContext context) {
    s.sfx.play('button');
    final open = min(levelCount, max(s.state.best + 1, s.state.level));
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Palette.cream,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => SizedBox(
        height: MediaQuery.sizeOf(ctx).height * 0.75,
        child: Column(
          children: [
            const SizedBox(height: 18),
            const Text(
              'Levels',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Palette.deep),
            ),
            Text(
              '$open of $levelCount open',
              style: const TextStyle(color: Palette.soft, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 72, mainAxisSpacing: 10, crossAxisSpacing: 10),
                itemCount: levelCount,
                itemBuilder: (_, i) {
                  final n = i + 1;
                  final ok = n <= open;
                  final done = n <= s.state.best;
                  return GestureDetector(
                    onTap: ok
                        ? () {
                            Navigator.of(ctx).pop();
                            _play(n);
                          }
                        : null,
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: ok ? (done ? Palette.brown : Palette.caramel) : const Color(0xFFEADCC8), borderRadius: BorderRadius.circular(16)),
                      child: ok
                          ? Text(
                              '$n',
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.white),
                            )
                          : const Icon(Icons.lock_rounded, color: Color(0xFFC2AE95), size: 20),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _settings(BuildContext context) {
    s.sfx.play('button');
    showModalBottomSheet(
      context: context,
      backgroundColor: Palette.cream,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Settings',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Palette.deep),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  key: const Key('sound_switch'),
                  activeThumbColor: Palette.caramel,
                  title: const Text(
                    'Sound',
                    style: TextStyle(fontWeight: FontWeight.w700, color: Palette.deep),
                  ),
                  value: s.state.sound,
                  onChanged: (v) async {
                    await s.state.setSound(v);
                    set(() {});
                  },
                ),
                SwitchListTile(
                  activeThumbColor: Palette.caramel,
                  title: const Text(
                    'Vibration',
                    style: TextStyle(fontWeight: FontWeight.w700, color: Palette.deep),
                  ),
                  value: s.state.haptics,
                  onChanged: (v) async {
                    await s.state.setHaptics(v);
                    set(() {});
                  },
                ),
                ListTile(
                  key: const Key('how_to_play'),
                  leading: const Icon(Icons.help_rounded, color: Palette.brown),
                  title: const Text(
                    'How to play',
                    style: TextStyle(fontWeight: FontWeight.w700, color: Palette.deep),
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _howTo(context);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.restore_rounded, color: Palette.brown),
                  title: const Text(
                    'Restore purchases',
                    style: TextStyle(fontWeight: FontWeight.w700, color: Palette.deep),
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    s.store.restore();
                    _shop();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_rounded, color: Palette.brown),
                  title: const Text(
                    'Privacy policy',
                    style: TextStyle(fontWeight: FontWeight.w700, color: Palette.deep),
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PrivacyScreen()));
                  },
                ),
                const SizedBox(height: 6),
                const Text('Pour Café 1.0 · IMC DIGITAL STUDIO', style: TextStyle(color: Palette.soft, fontSize: 12)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _howTo(BuildContext context) {
    showDialog<void>(
      context: context,
      barrierColor: const Color(0x99201008),
      builder: (ctx) => Dialog(
        backgroundColor: Palette.cream,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(
                child: Text(
                  'How to play',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Palette.deep),
                ),
              ),
              const SizedBox(height: 12),
              for (final line in const [
                'Tap a cup, then tap another cup to pour.',
                'You can pour onto the same drink, or into an empty cup.',
                'Fill a cup with 4 layers of one drink to serve it.',
                'Serve every drink to win the level.',
                'A "?" layer shows its drink when the layer above it is poured out.',
                'A frozen cup melts after you serve other drinks.',
                'A locked cup opens when you serve the drink shown on its lock.',
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 3),
                        child: Icon(Icons.local_cafe_rounded, size: 18, color: Palette.caramel),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          line,
                          style: const TextStyle(fontSize: 16, color: Palette.deep, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text(
                    'Got it',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Palette.brown),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
