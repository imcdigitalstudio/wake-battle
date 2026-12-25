import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'catalog.dart';
import 'game_screen.dart';
import 'services.dart';
import 'widgets.dart';

/// The first screen: the picture, the name and a big Play button.
class TitleScreen extends StatefulWidget {
  const TitleScreen({super.key, required this.services});
  final Services services;
  @override
  State<TitleScreen> createState() => _TitleScreenState();
}

class _TitleScreenState extends State<TitleScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _bob = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat(reverse: true);

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  void _go() {
    widget.services.sfx.play('button');
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 350),
      pageBuilder: (_, _, _) => GameScreen(services: widget.services),
      transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final k = sizeK(context);
    return Scaffold(
      body: GestureDetector(
        onTap: _go,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset('assets/art/title.jpg', fit: BoxFit.cover),
            const DecoratedBox(
              decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x99000F2E), Color(0x00000000), Color(0x00000000), Color(0x99000F2E)], stops: [0, 0.3, 0.6, 1])),
            ),
            SafeArea(
              child: Column(
                children: [
                  SizedBox(height: 30 * k),
                  AnimatedBuilder(
                    animation: _bob,
                    builder: (_, child) => Transform.translate(offset: Offset(0, sin(_bob.value * pi) * 6), child: child),
                    child: Column(
                      children: [
                        OutlinedText('SNOWBALL', size: 58 * k, edge: Palette.navy),
                        Transform.translate(offset: const Offset(0, -6), child: OutlinedText('SMASH', size: 72 * k, color: Palette.gold, edge: Palette.navy)),
                      ],
                    ),
                  ),
                  OutlinedText('Roll it. Grow it. Smash it all!', size: 18 * k),
                  const Spacer(),
                  ChunkyButton(key: const ValueKey('start'), width: 250 * k, height: 72 * k, radius: 26, color: Palette.orange, onTap: _go, child: OutlinedText('PLAY', size: 38 * k)),
                  SizedBox(height: 48 * k),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
