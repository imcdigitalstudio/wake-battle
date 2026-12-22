import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'catalog.dart';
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
    WidgetsBinding.instance.addPostFrameCallback((_) => _dailyGift());
  }

  Future<void> _dailyGift() async {
    final got = await s.state.takeDailyGift(DateTime.now());
    if (!got || !mounted) return;
    final k = MediaQuery.sizeOf(context).shortestSide >= 600 ? 1.5 : 1.0;
    s.sfx.play('win', volume: 0.6);
    await showDialog<void>(
      context: context,
      barrierColor: const Color(0x99140F38),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        insetPadding: EdgeInsets.symmetric(horizontal: max(24.0, (MediaQuery.sizeOf(ctx).width - 340 * k) / 2)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28 * k)),
        child: SizedBox(width: 340 * k, child: FittedBox(child: SizedBox(width: 340, child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 26, 24, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.card_giftcard_rounded, size: 64, color: Palette.gold),
              const SizedBox(height: 8),
              const Text('Daily gift!', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: Palette.deep)),
              const SizedBox(height: 14),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _GiftItem(icon: Icons.lightbulb_rounded, text: '+1 Hint'),
                  SizedBox(width: 18),
                  _GiftItem(icon: Icons.shuffle_rounded, text: '+1 Shuffle'),
                ],
              ),
              const SizedBox(height: 14),
              const Text('Come back tomorrow for another gift.', textAlign: TextAlign.center, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF6B6490))),
              const SizedBox(height: 18),
              BigButton(key: const Key('gift_collect'), text: 'Collect', width: 220, onTap: () {
                s.sfx.play('button');
                Navigator.of(ctx).pop();
              }),
            ],
          ),
        )))),
      ),
    );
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

  Future<void> _play([int? n]) async {
    s.sfx.play('button');
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => GameScreen(services: s, levelNumber: n ?? s.state.level)));
    if (mounted) setState(() {});
  }

  void _shop() {
    s.sfx.play('button');
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => ShopScreen(services: s)));
  }

  @override
  Widget build(BuildContext context) {
    final st = s.state;
    final k = MediaQuery.sizeOf(context).shortestSide >= 600 ? 1.5 : 1.0;
    return Scaffold(
      backgroundColor: Palette.deep,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(st.backgroundData.image, fit: BoxFit.cover),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                  child: Row(
                    children: [
                      RoundIconButton(key: const Key('settings'), size: 48 * k, icon: Icons.settings_rounded, onTap: () => _settings(context)),
                      const Spacer(),
                      RoundIconButton(key: const Key('levels'), size: 48 * k, icon: Icons.grid_view_rounded, onTap: () => _levels(context)),
                    ],
                  ),
                ),
                const Spacer(flex: 2),
                OutlinedText('Launch Away', size: 52 * k),
                const SizedBox(height: 4),
                OutlinedText('Rocket Puzzle', size: 22 * k, weight: FontWeight.w700),
                const Spacer(),
                AnimatedBuilder(
                  animation: _float,
                  builder: (_, child) => Transform.translate(
                    offset: Offset(0, -14 * Curves.easeInOut.transform(_float.value)),
                    child: Transform.rotate(angle: 0.08 * sin(_float.value * pi), child: child),
                  ),
                  child: Image.asset(st.skinData.image(0), height: 190 * k),
                ),
                const Spacer(),
                BigButton(key: const Key('play'), scale: k, text: 'Play  Level ${st.level}', icon: Icons.rocket_launch_rounded, onTap: _play),
                const SizedBox(height: 16),
                BigButton(key: const Key('shop'), scale: k, text: 'Shop', icon: Icons.storefront_rounded, color: Colors.white, textColor: Palette.purple, onTap: _shop),
                const Spacer(flex: 2),
                const OutlinedText('by IMC DIGITAL STUDIO', size: 12, weight: FontWeight.w600),
                const SizedBox(height: 10),
              ],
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
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => SizedBox(
        height: MediaQuery.sizeOf(ctx).height * 0.75,
        child: Column(
          children: [
            const SizedBox(height: 18),
            const Text('Levels', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Palette.deep)),
            Text('$open of $levelCount open', style: const TextStyle(color: Color(0xFF6A6390), fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 72, mainAxisSpacing: 10, crossAxisSpacing: 10),
                itemCount: levelCount,
                itemBuilder: (_, i) {
                  final n = i + 1;
                  final ok = n <= open;
                  return GestureDetector(
                    onTap: ok
                        ? () {
                            Navigator.of(ctx).pop();
                            _play(n);
                          }
                        : null,
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: ok ? (n <= s.state.best ? Palette.purple : Palette.gold) : const Color(0xFFECE9F7), borderRadius: BorderRadius.circular(16)),
                      child: ok
                          ? Text('$n', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: n <= s.state.best ? Colors.white : Palette.deep))
                          : const Icon(Icons.lock_rounded, color: Color(0xFFB9B3D6), size: 20),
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
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Settings', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Palette.deep)),
                const SizedBox(height: 8),
                SwitchListTile(
                  key: const Key('sound_switch'),
                  title: const Text('Sound', style: TextStyle(fontWeight: FontWeight.w700)),
                  value: s.state.sound,
                  onChanged: (v) async {
                    await s.state.setSound(v);
                    set(() {});
                  },
                ),
                SwitchListTile(
                  title: const Text('Vibration', style: TextStyle(fontWeight: FontWeight.w700)),
                  value: s.state.haptics,
                  onChanged: (v) async {
                    await s.state.setHaptics(v);
                    set(() {});
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.restore_rounded, color: Palette.purple),
                  title: const Text('Restore purchases', style: TextStyle(fontWeight: FontWeight.w700)),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    s.store.restore();
                    _shop();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_rounded, color: Palette.purple),
                  title: const Text('Privacy policy', style: TextStyle(fontWeight: FontWeight.w700)),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PrivacyScreen()));
                  },
                ),
                const SizedBox(height: 6),
                const Text('Launch Away 1.0 · IMC DIGITAL STUDIO', style: TextStyle(color: Color(0xFF8C86AE), fontSize: 12)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GiftItem extends StatelessWidget {
  const _GiftItem({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: const Color(0xFFF1EEFF), borderRadius: BorderRadius.circular(18)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: Palette.deep, size: 24),
          const SizedBox(width: 6),
          Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Palette.deep)),
        ]),
      );
}
