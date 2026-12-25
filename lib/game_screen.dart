import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'catalog.dart';
import 'privacy.dart';
import 'painter.dart';
import 'services.dart';
import 'shop_screen.dart';
import 'sim.dart';
import 'widgets.dart';

enum Phase { hub, aim, roll, done }

/// The one game screen: upgrades, aim, roll and results.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.services, this.autoPlay = false});
  final Services services;
  final bool autoPlay;
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with SingleTickerProviderStateMixin {
  Services get s => widget.services;
  late Ticker _ticker;
  final _frame = ValueNotifier<int>(0);
  final images = ImageBank();
  final cam = Camera();
  final particles = <Particle>[];
  final texts = <FloatText>[];
  final rnd = Random();
  late RunSim sim;
  Phase phase = Phase.hub;
  Duration _last = Duration.zero;
  double time = 0;
  double meter = 0; // 0..1 needle
  double shakeT = 0;
  double doneDelay = 0;
  double launchFactor = 1;
  String launchWord = '';
  int earned = 0;
  bool newBest = false;
  bool doubled = false;
  bool finishedWorld = false;
  int runWorld = 1;
  bool holding = false;
  bool _savedRun = false;

  @override
  void initState() {
    super.initState();
    _newSim();
    images.load().then((_) => mounted ? setState(() {}) : null);
    _ticker = createTicker(_tick)..start();
    if (widget.autoPlay) WidgetsBinding.instance.addPostFrameCallback((_) => _play());
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  void _newSim() {
    runWorld = s.state.world;
    sim = RunSim(worldByNumber(runWorld), s.state.stats, seed: s.state.runs);
    particles.clear();
    texts.clear();
    cam.x = sim.x + 120;
    cam.y = sim.y + 60;
    cam.zoom = 1;
    holding = false;
    _savedRun = false;
  }

  void _tick(Duration now) {
    var dt = (now - _last).inMicroseconds / 1e6;
    _last = now;
    if (dt <= 0 || dt > 0.1) dt = 1 / 60;
    time += dt;
    if (phase == Phase.aim) {
      meter = 0.5 - 0.5 * cos(time * 3.6);
    }
    if (phase == Phase.roll) {
      final wasBoost = sim.boosting && sim.boostLeft > 0;
      sim.boosting = holding;
      sim.step(dt);
      if (!wasBoost && sim.boosting && sim.boostLeft > 0) s.sfx.play('whoosh', volume: 0.6);
      _handleEvents();
      _trail(dt);
      if (sim.over) {
        doneDelay += dt;
        if (doneDelay > 0.7 && !_savedRun) _finishRun();
      }
    }
    _updateCamera(dt);
    _updateParticles(dt);
    if (shakeT > 0) shakeT = max(0, shakeT - dt);
    _frame.value++;
  }

  void _updateCamera(double dt) {
    final size = MediaQuery.sizeOf(context);
    final narrow = size.width;
    final visible = 250 + sim.r * 5 + min(sim.speed, 1500) * 0.28;
    final targetZoom = (narrow / visible * (narrow > 600 ? 0.75 : 1)).clamp(0.32, 1.25);
    final k = 1 - exp(-dt * 3);
    cam.zoom += (targetZoom - cam.zoom) * k;
    final tx = sim.x + (phase == Phase.hub || phase == Phase.aim ? 70 : 50 + min(sim.speed, 1200) * 0.1);
    final ty = sim.y + (phase == Phase.hub ? 60 : 10);
    final kp = 1 - exp(-dt * (phase == Phase.roll ? 9 : 4));
    cam.x += (tx - cam.x) * kp;
    cam.y += (ty - cam.y) * kp;
  }

  void _updateParticles(double dt) {
    for (final p in particles) {
      p.age += dt;
      p.vy += 900 * p.gravity * dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.angle += p.spin * dt;
    }
    particles.removeWhere((p) => p.age >= p.life);
    for (final t in texts) {
      t.age += dt;
    }
    texts.removeWhere((t) => t.age >= 1);
  }

  void _trail(double dt) {
    if (!sim.grounded || sim.speed < 80 || particles.length > 260) return;
    final n = (sim.speed / 300).clamp(1, 4).toInt();
    for (var i = 0; i < n; i++) {
      particles.add(Particle(
        x: sim.x - sim.r * 0.6 + rnd.nextDouble() * 6,
        y: sim.y + sim.r * 0.85,
        vx: -sim.vx * 0.15 + rnd.nextDouble() * 40 - 20,
        vy: -80 - rnd.nextDouble() * 120,
        color: Colors.white,
        size: 3 + rnd.nextDouble() * sim.r * 0.12,
        life: 0.5 + rnd.nextDouble() * 0.3,
        gravity: 0.5,
      ));
    }
  }

  void _handleEvents() {
    for (final e in sim.events) {
      switch (e.type) {
        case RunEvent.smash:
          final k = e.kind!;
          s.sfx.play(k.sound);
          s.sfx.buzz(strong: k.strength >= 3);
          shakeT = 0.18 + min(0.2, k.strength * 0.03);
          for (var i = 0; i < 18; i++) {
            particles.add(Particle(
              x: e.x,
              y: e.y,
              vx: sim.vx * 0.4 + rnd.nextDouble() * 420 - 120,
              vy: -200 - rnd.nextDouble() * 420,
              color: Color(k.chip),
              size: 7 + rnd.nextDouble() * 9,
              life: 0.9 + rnd.nextDouble() * 0.5,
              spin: rnd.nextDouble() * 14 - 7,
              square: true,
            ));
          }
          for (var i = 0; i < 10; i++) {
            particles.add(Particle(x: e.x, y: e.y, vx: rnd.nextDouble() * 300 - 150, vy: -rnd.nextDouble() * 200, color: Colors.white.withValues(alpha: 0.9), size: 8 + rnd.nextDouble() * 10, life: 0.6, gravity: 0.15));
          }
          texts.add(FloatText('+${(k.reward * sim.stats.coinValue).round()}', e.x, e.y - 50, color: Palette.gold));
          if (e.power > k.strength * 2.5) texts.add(FloatText('SMASH!', e.x, e.y - 100, color: const Color(0xFFFF6B3D), size: 28));
        case RunEvent.bump:
          s.sfx.play('bump');
          s.sfx.buzz(strong: true);
          shakeT = 0.25;
          texts.add(FloatText('Too strong!', e.x, e.y - 80, color: const Color(0xFFFF4D4D), size: 22));
        case RunEvent.coin:
          s.sfx.play('coin', volume: 0.5);
        case RunEvent.gem:
          s.sfx.play('gem');
          texts.add(FloatText('+${(50 * sim.stats.coinValue).round()}', e.x, e.y - 30, color: const Color(0xFF7FE3FF)));
        case RunEvent.land:
          s.sfx.play('land', volume: (e.power / 600).clamp(0.3, 1.0));
          if (sim.airTime == 0 && sim.bestAir > 1.2) {
            texts.add(FloatText('BIG AIR!', sim.x, sim.y - 90, color: const Color(0xFF7FE3FF), size: 26));
          }
        case RunEvent.finish:
          s.sfx.play('win');
          s.sfx.buzz(strong: true);
          texts.add(FloatText('FINISH!', e.x, e.y - 140, color: Palette.gold, size: 40));
          for (var i = 0; i < 60; i++) {
            particles.add(Particle(
              x: e.x,
              y: e.y - 120,
              vx: rnd.nextDouble() * 700 - 350,
              vy: -300 - rnd.nextDouble() * 500,
              color: [Palette.gold, Palette.red, Palette.green, Palette.blue, Palette.purple][i % 5],
              size: 8,
              life: 1.6,
              spin: 8,
              square: true,
              gravity: 0.6,
            ));
          }
        case RunEvent.boostStart:
          break;
      }
    }
    sim.events.clear();
  }

  Offset get _shake {
    if (shakeT <= 0) return Offset.zero;
    final a = shakeT * 40;
    return Offset(sin(time * 90) * a, cos(time * 77) * a);
  }

  // --- the flow ---

  void _play() {
    if (phase != Phase.hub) return;
    s.sfx.play('button');
    _newSim();
    setState(() {
      phase = Phase.aim;
      time = 0;
    });
  }

  void _launch() {
    if (phase != Phase.aim) return;
    final m = meter;
    if (m >= 0.82) {
      launchFactor = 1.25;
      launchWord = 'PERFECT!';
      s.sfx.play('perfect');
    } else if (m >= 0.55) {
      launchFactor = 1.0;
      launchWord = 'GOOD!';
      s.sfx.play('launch');
    } else {
      launchFactor = 0.8;
      launchWord = 'OK';
      s.sfx.play('launch');
    }
    s.sfx.buzz();
    texts.add(FloatText(launchWord, sim.x + 60, sim.y - 70, color: launchFactor > 1.1 ? Palette.gold : Colors.white, size: 30));
    sim.launch(launchFactor);
    doneDelay = 0;
    setState(() => phase = Phase.roll);
  }

  Future<void> _finishRun() async {
    _savedRun = true;
    final metres = sim.metres.round();
    earned = sim.coinsEarned;
    finishedWorld = sim.finished;
    newBest = await s.state.saveRun(runWorld, metres, sim.finished);
    await s.state.addCoins(earned);
    if (!s.state.tutorialDone) await s.state.setTutorialDone();
    doubled = false;
    if (!mounted) return;
    setState(() => phase = Phase.done);
  }

  void _collect() {
    s.sfx.play('button');
    s.ads.afterRun(s.state.runs, () {
      if (!mounted) return;
      _newSim();
      setState(() => phase = Phase.hub);
    });
  }

  void _double() {
    final ok = s.ads.showReward(() async {
      await s.state.addCoins(earned);
      if (!mounted) return;
      s.sfx.play('coin');
      setState(() {
        doubled = true;
        earned *= 2;
      });
    });
    if (!ok) _toast('No video right now. Please try again soon.');
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text, style: const TextStyle(fontWeight: FontWeight.w700)), behavior: SnackBarBehavior.floating, duration: const Duration(seconds: 2)));
  }

  Future<void> _buyUpgrade(Upgrade u) async {
    if (await s.state.buyUpgrade(u)) {
      s.sfx.play('upgrade');
      s.sfx.buzz();
      setState(() => _newSim());
    } else {
      s.sfx.play('bump', volume: 0.5);
      _offerFree(u);
    }
  }

  void _offerFree(Upgrade u) {
    if (!s.ads.hasReward) {
      _toast('Not enough coins yet. Roll again to earn more!');
      return;
    }
    showPanel(context, (c) => Panel(
      title: 'Free upgrade?',
      onClose: () => Navigator.pop(c),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(u.image, width: 80, height: 80),
          const SizedBox(height: 8),
          Text('Watch a short video and get ${u.name} level ${s.state.level(u.id) + 1} for free.', textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Palette.navy)),
          const SizedBox(height: 14),
          ChunkyButton(
            width: 240,
            color: Palette.purple,
            onTap: () {
              Navigator.pop(c);
              final ok = s.ads.showReward(() async {
                await s.state.freeUpgrade(u);
                if (!mounted) return;
                s.sfx.play('upgrade');
                setState(() => _newSim());
              });
              if (!ok) _toast('No video right now. Please try again soon.');
            },
            child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.play_circle_fill, color: Colors.white), SizedBox(width: 8), OutlinedText('Watch video', size: 20)]),
          ),
        ],
      ),
    ));
  }

  Future<void> _daily() async {
    final now = DateTime.now();
    if (!s.state.dailyReady(now)) return;
    s.sfx.play('button');
    await showPanel(context, (c) => Panel(
      title: 'Daily gift',
      onClose: () => Navigator.pop(c),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset('assets/items/coin.png', width: 90, height: 90),
          const SizedBox(height: 6),
          OutlinedText('+${Coins.daily * s.state.world}', size: 34, color: Palette.gold),
          const SizedBox(height: 14),
          ChunkyButton(
            width: 240,
            onTap: () async {
              await s.state.claimDaily(now, Coins.daily * s.state.world);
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
                  await s.state.claimDaily(now, Coins.daily * s.state.world * 3);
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
    if (mounted) setState(() {});
  }

  void _openShop() async {
    s.sfx.play('button');
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ShopScreen(services: s)));
    if (mounted) setState(() => _newSim());
  }

  void _openBalls() async {
    s.sfx.play('button');
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ShopScreen(services: s, startOnBalls: true)));
    if (mounted) setState(() {});
  }

  void _openSettings() {
    s.sfx.play('button');
    showPanel(context, (c) => SettingsPanel(services: s));
  }

  void _pickWorld() {
    s.sfx.play('button');
    showPanel(context, (c) => Panel(
      title: 'Worlds',
      onClose: () => Navigator.pop(c),
      width: 360,
      child: SizedBox(
        height: 380,
        child: ListView(
          children: [
            for (final w in worlds)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: GestureDetector(
                  onTap: w.number <= s.state.topWorld
                      ? () async {
                          await s.state.setWorld(w.number);
                          if (c.mounted) Navigator.pop(c);
                          if (mounted) setState(() => _newSim());
                        }
                      : null,
                  child: Container(
                    height: 58,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: LinearGradient(colors: [w.skyTop, w.skyBottom]),
                      border: Border.all(color: w.number == s.state.world ? Palette.gold : Colors.white, width: 3),
                    ),
                    child: Row(
                      children: [
                        OutlinedText('${w.number}', size: 24),
                        const SizedBox(width: 12),
                        Expanded(child: OutlinedText(w.name, size: 19, align: TextAlign.left)),
                        if (w.number > s.state.topWorld)
                          const Icon(Icons.lock, color: Colors.white, size: 26)
                        else
                          OutlinedText(s.state.best(w.number) >= w.goal ? 'Done' : '${s.state.best(w.number)}/${w.goal} m', size: 15),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ));
  }

  // --- building ---

  @override
  Widget build(BuildContext context) {
    final st = s.state;
    return Scaffold(
      backgroundColor: Colors.black,
      body: ListenableBuilder(
        listenable: st,
        builder: (context, _) => Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (_) {
                  if (phase == Phase.aim) _launch();
                },
                onPanDown: (_) {
                  if (phase == Phase.roll) holding = true;
                },
                onPanEnd: (_) => holding = false,
                onPanCancel: () => holding = false,
                onLongPressStart: (_) {
                  if (phase == Phase.roll) holding = true;
                },
                onLongPressEnd: (_) => holding = false,
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: ScenePainter(
                      sim: sim,
                      cam: cam,
                      images: images,
                      skin: ballById(st.ball),
                      particles: particles,
                      texts: texts,
                      bestMetres: st.best(runWorld),
                      shake: _shake,
                      time: time,
                      repaint: _frame,
                    ),
                    size: Size.infinite,
                  ),
                ),
              ),
            ),
            SafeArea(child: _overlay(context)),
          ],
        ),
      ),
    );
  }

  Widget _overlay(BuildContext context) {
    switch (phase) {
      case Phase.hub:
        return _hub(context);
      case Phase.aim:
        return _aim(context);
      case Phase.roll:
        return _rollHud(context);
      case Phase.done:
        return _results(context);
    }
  }

  Widget _topBar() {
    final st = s.state;
    final w = MediaQuery.sizeOf(context).width;
    final b = w < 370 ? 38.0 : 46.0;
    final gap = w < 370 ? 5.0 : 8.0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
      child: Row(
        children: [
          Flexible(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: CoinPill(coins: st.coins, onTap: _openShop))),
          SizedBox(width: gap),
          RoundIconButton(image: 'assets/items/gift_box.png', onTap: _daily, color: Palette.orange, size: b, dot: st.dailyReady(DateTime.now())),
          SizedBox(width: gap),
          RoundIconButton(image: 'assets/items/snowflake.png', onTap: _openBalls, color: Palette.purple, size: b),
          SizedBox(width: gap),
          RoundIconButton(key: const ValueKey('shop'), image: 'assets/items/shopping_cart.png', onTap: _openShop, color: Palette.green, size: b),
          SizedBox(width: gap),
          RoundIconButton(icon: Icons.settings, onTap: _openSettings, color: const Color(0xFF5C6F8A), size: b),
        ],
      ),
    );
  }

  Widget _hub(BuildContext context) {
    final st = s.state;
    final w = worldByNumber(st.world);
    final k = sizeK(context);
    return Column(
      children: [
        _topBar(),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: _pickWorld,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(color: Palette.deep.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(20)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                OutlinedText('World ${w.number}: ${w.name}', size: 20 * k),
                const SizedBox(width: 6),
                const Icon(Icons.expand_more, color: Colors.white),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        _progress(st.best(w.number), w.goal),
        const Spacer(),
        if (!st.tutorialDone)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: OutlinedText('Roll the snowball as far as you can!', size: 18 * k),
          ),
        ChunkyButton(
          key: const ValueKey('play'),
          width: 240 * k,
          height: 70 * k,
          radius: 24,
          color: Palette.orange,
          onTap: _play,
          child: OutlinedText('PLAY', size: 36 * k),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 150 * k,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: upgrades.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) => _upgradeCard(upgrades[i], k),
          ),
        ),
        if (!s.state.noAds) const SizedBox(height: 4),
      ],
    );
  }

  Widget _progress(int best, int goal) {
    final f = (best / goal).clamp(0.0, 1.0);
    return Container(
      width: 260,
      height: 26,
      decoration: BoxDecoration(color: Palette.deep.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white, width: 2)),
      child: Stack(
        children: [
          FractionallySizedBox(
            widthFactor: max(0.06, f),
            child: Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), gradient: const LinearGradient(colors: [Color(0xFF55D6FF), Color(0xFF2F80ED)]))),
          ),
          Center(child: OutlinedText('Best $best m  /  Finish $goal m', size: 13)),
        ],
      ),
    );
  }

  Widget _upgradeCard(Upgrade u, double k) {
    final st = s.state;
    final lv = st.level(u.id);
    final max = lv >= Upgrade.maxLevel;
    final price = u.price(lv);
    final can = !max && st.coins >= price;
    return GestureDetector(
      key: ValueKey('up_${u.id}'),
      onTap: max ? null : () => _buyUpgrade(u),
      child: Container(
        width: 108 * k,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: can ? [const Color(0xFFFFFFFF), const Color(0xFFDDEFFF)] : [const Color(0xFFE6ECF3), const Color(0xFFC9D3DF)]),
          border: Border.all(color: can ? Palette.green : Colors.white, width: 3),
          boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 6, offset: Offset(0, 3))],
        ),
        child: Column(
          children: [
            Text(u.name, style: TextStyle(fontSize: 16 * k, fontWeight: FontWeight.w900, color: Palette.navy)),
            Text('Level ${lv + 1}', style: TextStyle(fontSize: 12 * k, fontWeight: FontWeight.w700, color: const Color(0xFF5B6B80))),
            Expanded(child: Padding(padding: const EdgeInsets.all(4), child: Image.asset(u.image))),
            Container(
              height: 28 * k,
              decoration: BoxDecoration(color: max ? const Color(0xFF8C9BB0) : (can ? Palette.green : const Color(0xFF8C9BB0)), borderRadius: BorderRadius.circular(10)),
              alignment: Alignment.center,
              child: max
                  ? OutlinedText('MAX', size: 15 * k)
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset('assets/items/coin.png', width: 18 * k),
                        const SizedBox(width: 3),
                        OutlinedText(shortNumber(price), size: 15 * k),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _aim(BuildContext context) {
    final k = sizeK(context);
    return Column(
      children: [
        const Spacer(),
        OutlinedText('Tap in the green!', size: 26 * k),
        const SizedBox(height: 12),
        IgnorePointer(
          child: SizedBox(
            width: 300 * k,
            height: 44 * k,
            child: CustomPaint(painter: _MeterPainter(meter)),
          ),
        ),
        SizedBox(height: 120 * k),
      ],
    );
  }

  Widget _rollHud(BuildContext context) {
    final k = sizeK(context);
    final goal = sim.world.goal;
    final f = (sim.metres / goal).clamp(0.0, 1.0);
    final boostF = sim.stats.boost <= 0 ? 0.0 : sim.boostLeft / sim.stats.boost;
    return IgnorePointer(
      child: Column(
        children: [
          const SizedBox(height: 10),
          ValueListenableBuilder<int>(
            valueListenable: _frame,
            builder: (_, _, _) => Column(
              children: [
                OutlinedText('${sim.metres.round()} m', size: 44 * k),
                const SizedBox(height: 6),
                Container(
                  width: 280,
                  height: 16,
                  decoration: BoxDecoration(color: Palette.deep.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white, width: 2)),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: max(0.04, (sim.metres / goal).clamp(0.0, 1.0)),
                      child: Container(decoration: BoxDecoration(color: f >= 1 ? Palette.gold : const Color(0xFF55D6FF), borderRadius: BorderRadius.circular(8))),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset('assets/items/coin.png', width: 24),
                    const SizedBox(width: 4),
                    OutlinedText('${sim.coinsEarned}', size: 20),
                  ],
                ),
              ],
            ),
          ),
          const Spacer(),
          ValueListenableBuilder<int>(
            valueListenable: _frame,
            builder: (_, _, _) => Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                children: [
                  if (boostF > 0 && !sim.over) OutlinedText(holding ? 'BOOST!' : 'Hold to boost', size: 20 * k, color: holding ? const Color(0xFF7FE3FF) : Colors.white),
                  const SizedBox(height: 6),
                  Container(
                    width: 200,
                    height: 18,
                    decoration: BoxDecoration(color: Palette.deep.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white, width: 2)),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: boostF.clamp(0.0, 1.0),
                        child: Container(decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFFFE066), Color(0xFFFF8A1F)]), borderRadius: BorderRadius.circular(8))),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _results(BuildContext context) {
    final metres = sim.metres.round();
    final w = sim.world;
    return Container(
      color: const Color(0x66061226),
      child: Panel(
        title: finishedWorld ? 'World complete!' : (newBest ? 'New best!' : 'Nice roll!'),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            OutlinedText('$metres m', size: 54, color: Colors.white, edge: Palette.navy),
            const SizedBox(height: 4),
            Text(finishedWorld ? 'You reached the finish of ${w.name}!' : '${max(0, w.goal - metres)} m to the finish', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF5B6B80))),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _stat('assets/items/package.png', '${sim.smashed}', 'smashed'),
                _stat('assets/items/gem_stone.png', '${sim.coinsPicked}', 'picked up'),
                _stat('assets/items/glowing_star.png', '${sim.bestAir.toStringAsFixed(1)}s', 'air time'),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset('assets/items/coin.png', width: 44),
                const SizedBox(width: 8),
                OutlinedText('+${shortNumber(earned)}', size: 38, color: Palette.gold, edge: Palette.navy),
              ],
            ),
            const SizedBox(height: 14),
            if (!doubled && s.ads.hasReward)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ChunkyButton(
                  key: const ValueKey('double'),
                  width: 260,
                  color: Palette.purple,
                  onTap: _double,
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.play_circle_fill, color: Colors.white), SizedBox(width: 8), OutlinedText('2x coins', size: 22)]),
                ),
              ),
            ChunkyButton(key: const ValueKey('collect'), width: 260, onTap: _collect, child: OutlinedText(finishedWorld ? 'Next world' : 'Continue', size: 22)),
          ],
        ),
      ),
    );
  }

  Widget _stat(String img, String value, String label) => Column(
    children: [
      Image.asset(img, width: 34, height: 34),
      Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Palette.navy)),
      Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF5B6B80))),
    ],
  );
}

class _MeterPainter extends CustomPainter {
  _MeterPainter(this.v);
  final double v;
  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(size.height / 2));
    canvas.drawRRect(r, Paint()..color = const Color(0xCC0D1F40));
    final inner = Rect.fromLTWH(4, 4, size.width - 8, size.height - 8);
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(inner, Radius.circular(size.height / 2)));
    canvas.drawRect(Rect.fromLTWH(inner.left, inner.top, inner.width * 0.55, inner.height), Paint()..color = const Color(0xFFFF6B5B));
    canvas.drawRect(Rect.fromLTWH(inner.left + inner.width * 0.55, inner.top, inner.width * 0.27, inner.height), Paint()..color = const Color(0xFFFFC53D));
    canvas.drawRect(Rect.fromLTWH(inner.left + inner.width * 0.82, inner.top, inner.width * 0.18, inner.height), Paint()..color = const Color(0xFF2DBE6C));
    canvas.restore();
    canvas.drawRRect(r, Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = Colors.white);
    final x = inner.left + inner.width * v;
    final needle = Path()
      ..moveTo(x - 9, -8)
      ..lineTo(x + 9, -8)
      ..lineTo(x + 3, size.height + 6)
      ..lineTo(x - 3, size.height + 6)
      ..close();
    canvas.drawPath(needle, Paint()..color = Colors.white);
    canvas.drawPath(needle, Paint()..style = PaintingStyle.stroke..strokeWidth = 2.5..color = const Color(0xFF0D1F40));
  }

  @override
  bool shouldRepaint(covariant _MeterPainter old) => old.v != v;
}

/// Sound, vibration and the privacy policy.
class SettingsPanel extends StatelessWidget {
  const SettingsPanel({super.key, required this.services});
  final Services services;
  @override
  Widget build(BuildContext context) {
    final st = services.state;
    return ListenableBuilder(
      listenable: st,
      builder: (context, _) => Panel(
        title: 'Settings',
        onClose: () => Navigator.pop(context),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _row('Sound', st.sound, st.setSound),
            _row('Vibration', st.haptics, st.setHaptics),
            const SizedBox(height: 10),
            ChunkyButton(
              width: 260,
              height: 48,
              color: Palette.blue,
              onTap: () => services.store.restore(),
              child: const OutlinedText('Restore purchases', size: 18),
            ),
            const SizedBox(height: 8),
            ChunkyButton(
              width: 260,
              height: 48,
              color: const Color(0xFF5C6F8A),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PrivacyScreen())),
              child: const OutlinedText('Privacy policy', size: 18),
            ),
            const SizedBox(height: 10),
            const Text('Snowball Smash by IMC DIGITAL STUDIO', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF5B6B80))),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, bool v, Future<void> Function(bool) set) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(child: Text(label, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: Palette.navy))),
        Switch(value: v, activeThumbColor: Colors.white, activeTrackColor: Palette.green, onChanged: set),
      ],
    ),
  );
}
