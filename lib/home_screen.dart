import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'catalog.dart';
import 'game_screen.dart';
import 'privacy.dart';
import 'services.dart';
import 'widgets.dart';

/// The first screen: the fridge picture, the level and a big Play button.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.services});
  final Services services;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  Services get s => widget.services;
  late final AnimationController _bob = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat(reverse: true);

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  Future<void> _play() async {
    s.sfx.play('button');
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => GameScreen(services: s, level: s.state.level)));
    if (mounted) setState(() {});
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text, style: const TextStyle(fontWeight: FontWeight.w700)), behavior: SnackBarBehavior.floating));
  }

  Future<void> _daily() async {
    final now = DateTime.now();
    if (!s.state.dailyReady(now)) {
      _toast('Come back tomorrow for a new gift!');
      return;
    }
    s.sfx.play('button');
    await showPanel(context, (c) => Panel(
      title: 'Daily gift',
      onClose: () => Navigator.pop(c),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset('assets/items/coin.png', width: 90, height: 90),
          const OutlinedText('+${Coins.daily}', size: 34, color: Palette.gold),
          const SizedBox(height: 14),
          ChunkyButton(
            width: 240,
            onTap: () async {
              await s.state.claimDaily(now, Coins.daily);
              s.sfx.play('coin');
              if (c.mounted) Navigator.pop(c);
            },
            child: const OutlinedText('Collect', size: 22),
          ),
          if (s.ads.hasReward) ...[
            const SizedBox(height: 8),
            ChunkyButton(
              width: 240,
              color: Palette.purple,
              onTap: () {
                Navigator.pop(c);
                final ok = s.ads.showReward(() async {
                  await s.state.claimDaily(now, Coins.daily * 3);
                  s.sfx.play('coin');
                });
                if (!ok) _toast('No video right now. Please try again soon.');
              },
              child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.play_circle_fill, color: Colors.white), SizedBox(width: 8), OutlinedText('Get 3x with video', size: 19)]),
            ),
          ],
        ],
      ),
    ));
  }

  void _settings() {
    s.sfx.play('button');
    showPanel(context, (c) => ListenableBuilder(
      listenable: s.state,
      builder: (context, _) => Panel(
        title: 'Settings',
        onClose: () => Navigator.pop(c),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _switch('Sound', s.state.sound, s.state.setSound),
            _switch('Vibration', s.state.haptics, s.state.setHaptics),
            const SizedBox(height: 10),
            ChunkyButton(width: 260, height: 48, color: Palette.blue, onTap: () => s.store.restore(), child: const OutlinedText('Restore purchases', size: 18)),
            const SizedBox(height: 8),
            ChunkyButton(
              width: 260,
              height: 48,
              color: const Color(0xFF6E86A6),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PrivacyScreen())),
              child: const OutlinedText('Privacy policy', size: 18),
            ),
            const SizedBox(height: 10),
            const Text('Fridge Restock by IMC DIGITAL STUDIO', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF5B6B80))),
          ],
        ),
      ),
    ));
  }

  Widget _switch(String label, bool v, Future<void> Function(bool) set) => Row(
    children: [
      Expanded(child: Text(label, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: Palette.navy))),
      Switch(value: v, activeThumbColor: Colors.white, activeTrackColor: Palette.green, onChanged: set),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final k = sizeK(context);
    return Scaffold(
      body: ListenableBuilder(
        listenable: s.state,
        builder: (context, _) => Stack(
          fit: StackFit.expand,
          children: [
            Image.asset('assets/art/title.jpg', fit: BoxFit.cover),
            const DecoratedBox(
              decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xCC10233F), Color(0x0010233F), Color(0x0010233F), Color(0xCC10233F)], stops: [0, 0.32, 0.55, 1])),
            ),
            SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                    child: Row(
                      children: [
                        CoinPill(coins: s.state.coins, onTap: () => openShop(context, s)),
                        const Spacer(),
                        RoundIconButton(image: 'assets/items/wrapped_gift.png', onTap: _daily, color: Palette.orange, dot: s.state.dailyReady(DateTime.now())),
                        const SizedBox(width: 8),
                        RoundIconButton(icon: Icons.settings, onTap: _settings, color: const Color(0xFF6E86A6)),
                      ],
                    ),
                  ),
                  SizedBox(height: 16 * k),
                  AnimatedBuilder(
                    animation: _bob,
                    builder: (_, child) => Transform.translate(offset: Offset(0, sin(_bob.value * pi) * 5), child: child),
                    child: Column(
                      children: [
                        OutlinedText('FRIDGE', size: 60 * k, edge: Palette.navy),
                        Transform.translate(offset: const Offset(0, -6), child: OutlinedText('RESTOCK', size: 60 * k, color: const Color(0xFF7CE0A8), edge: Palette.navy)),
                        OutlinedText('Sort & Fill', size: 24 * k, color: Palette.gold, edge: Palette.navy),
                      ],
                    ),
                  ),
                  const Spacer(),
                  ChunkyButton(
                    key: const ValueKey('play'),
                    width: 260 * k,
                    height: 74 * k,
                    radius: 26,
                    onTap: _play,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [OutlinedText('PLAY', size: 32 * k), OutlinedText('Level ${s.state.level}', size: 16 * k, color: const Color(0xFFFFF3C4))],
                    ),
                  ),
                  SizedBox(height: 16 * k),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ChunkyButton(key: const ValueKey('shop'), width: 120 * k, height: 50, color: Palette.orange, onTap: () => openShop(context, s), child: OutlinedText('Shop', size: 20 * k)),
                      const SizedBox(width: 14),
                      ChunkyButton(width: 120 * k, height: 50, color: Palette.purple, onTap: () => openShop(context, s, themes: true), child: OutlinedText('Fridges', size: 20 * k)),
                    ],
                  ),
                  SizedBox(height: 30 * k),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
