import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'ads.dart';
import 'catalog.dart';
import 'fx.dart';
import 'levels.dart';
import 'reel_render.dart';
import 'services.dart';
import 'state.dart';
import 'widgets.dart';

/// Plays itself, for Reels and test phones.
const bool autoplay = bool.fromEnvironment('AUTOPLAY');

/// Reel mode: plays slowly like a person, makes a few moves and mistakes,
/// then stops with 1 heart left, so viewers want to solve it themselves.
const bool tease = bool.fromEnvironment('TEASE');

/// Desktop Reel recorder: steps the game 1/30 s per saved frame into this file.
const String renderOut = String.fromEnvironment('RENDER');
const bool renderMode = renderOut != '';

/// Record only this one level of the playlist (-1: all of them).
const int demoOnly = int.fromEnvironment('DEMO_ONLY', defaultValue: -1);

/// Hard levels the game plays by itself when recording Reels:
/// level, rocket, background.
const demoPlaylist = [
  (450, 'r02_gold', 'bg08_galaxy'),
  (380, 'r05_silver', 'bg01_night'),
  (420, 'r04_candy', 'bg04_candy'),
  (300, 'r07_ice', 'bg05_snow'),
  (480, 'r06_firered', 'bg06_desert'),
  (350, 'r02_gold', 'bg10_moon'),
  (400, 'r10_neon', 'bg02_sunset'),
  (460, 'r09_wood', 'bg07_hills'),
  (330, 'r03_shuttle', 'bg03_ocean'),
  (500, 'r01_classic', 'bg09_garden'),
];

class _Flight {
  _Flight(this.rocket, this.pos);
  final Rocket rocket;
  Offset pos;
  double speed = 380;
  double age = 0;
}

class _Bump {
  _Bump(this.rocket, this.blocker, this.reach);
  final Rocket rocket;
  final Rocket blocker;
  final double reach; // how far it moves before it hits, in pixels
  double t = 0;
  bool hit = false;
}

enum _Tool { hint, remove, shuffle }

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.services, required this.levelNumber});
  final Services services;
  final int levelNumber;
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with SingleTickerProviderStateMixin {
  GameState get state => widget.services.state;
  late Level level;
  late List<Rocket> rockets;
  final flights = <_Flight>[];
  _Bump? bump;
  final fx = Particles();
  final shakes = <int, double>{}; // rocket id -> time left
  final taps = <(Offset, double)>[]; // tap rings: where, age
  final images = <int, ui.Image>{};
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  final _shotKey = GlobalKey();
  ReelRecorder? _rec;
  final _timers = <(double, void Function())>[]; // game-time timers
  void _after(double sec, void Function() fn) => _timers.add((time + sec, fn));
  double time = 0;
  int hearts = 3;
  int? hintId;
  bool removeMode = false;
  bool won = false;
  bool lost = false;
  bool _winShown = false;
  Rect board = Rect.zero;
  double cell = 60;
  Size screen = Size.zero;
  double _autoWait = 1.2;
  bool _autoBumped = false;
  int _teaseMoves = 0;
  bool _teaseDone = false;
  int _bumpsInLevel = 0;
  int _demoIndex = 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
    if (renderMode) {
      _rec = ReelRecorder(renderOut);
      _rec!.start();
    }
    if (autoplay && demoMode) {
      _startDemo(demoOnly >= 0 ? demoOnly : 0);
    } else {
      _startLevel(widget.levelNumber);
      _loadImages();
    }
  }

  Future<void> _startDemo(int i) async {
    final item = demoPlaylist[i % demoPlaylist.length];
    _demoIndex = i;
    images.clear();
    _startLevel(item.$1);
    _autoWait = 99;
    await state.useSkin(item.$2);
    await state.useBackground(item.$3);
    await _loadImages();
    _autoWait = tease ? 3.5 : 2.6; // show the full board first
    _reelLog('start $i ${item.$1} ${level.rockets.length}');
  }

  void _startLevel(int n) {
    level = makeLevel(n);
    rockets = level.rockets.toList();
    flights.clear();
    bump = null;
    hearts = 3;
    hintId = null;
    removeMode = false;
    won = false;
    lost = false;
    _winShown = false;
    _autoWait = 1.4;
    _autoBumped = false;
    _teaseMoves = 0;
    _teaseDone = false;
    _bumpsInLevel = 0;
    if (n == 1 && !state.tutorialDone) {
      final free = rockets.where((r) => canFly(level.rows, level.cols, rockets, r));
      if (free.isNotEmpty) hintId = free.first.id;
    }
  }

  Future<void> _loadImages() async {
    final skin = state.skinData;
    for (var c = 0; c < colorCount; c++) {
      final data = await rootBundle.load(skin.image(c));
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      images[c] = (await codec.getNextFrame()).image;
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  Offset centerOf(Rocket r) => board.topLeft + Offset((r.c + 0.5) * cell, (r.r + 0.5) * cell);
  Offset dirVec(Dir d) => Offset(d.dc.toDouble(), d.dr.toDouble());

  void _tick(Duration now) {
    var dt = (now - _last).inMicroseconds / 1e6;
    _last = now;
    if (dt <= 0 || dt > 0.1) dt = 1 / 60;
    if (renderMode) {
      final rec = _rec;
      if (rec == null || rec.busy) return;
      dt = 1 / 30;
      WidgetsBinding.instance.addPostFrameCallback((_) => rec.capture(_shotKey));
      rec.busy = true;
    }
    time += dt;
    final due = _timers.where((t) => t.$1 <= time).toList();
    _timers.removeWhere((t) => t.$1 <= time);
    for (final t in due) {
      t.$2();
    }

    for (final f in flights) {
      f.age += dt;
      f.speed += (tease ? 2400 : 5200) * dt;
      final v = dirVec(f.rocket.dir);
      f.pos += v * f.speed * dt;
      fx.exhaust(f.pos - v * cell * 0.42, v, cell, dt);
    }
    flights.removeWhere((f) => !_onScreen(f.pos, cell * 3));

    final b = bump;
    if (b != null) {
      b.t += dt;
      if (!b.hit && b.t >= 0.16) {
        b.hit = true;
        _onHit(b);
      }
      if (b.t >= 0.5) bump = null;
    }
    shakes.updateAll((_, v) => v - dt);
    shakes.removeWhere((_, v) => v <= 0);
    for (var i = 0; i < taps.length; i++) {
      taps[i] = (taps[i].$1, taps[i].$2 + dt);
    }
    taps.removeWhere((t) => t.$2 > 0.45);
    fx.update(dt);

    if (!won && !lost && rockets.isEmpty && flights.isEmpty) {
      won = true;
      _onWin();
    }
    if (autoplay && !won && !lost) _autoStep(dt);
    if (mounted) setState(() {});
  }

  /// Times for cutting Reels from the recording.
  void _reelLog(String what) {
    if (autoplay && demoMode) {
      final ms = renderMode ? (time * 1000).round() : DateTime.now().millisecondsSinceEpoch;
      debugPrint('REEL $ms $what');
    }
  }

  bool _onScreen(Offset p, double margin) => p.dx > -margin && p.dy > -margin && p.dx < screen.width + margin && p.dy < screen.height + margin;

  void _autoStep(double dt) {
    if (bump != null) return;
    _autoWait -= dt;
    if (_autoWait > 0 || rockets.isEmpty || images.length < colorCount) return;
    if (tease) {
      _teaseStep();
      return;
    }
    final free = rockets.where((r) => canFly(level.rows, level.cols, rockets, r)).toList();
    final blocked = rockets.where((r) => !canFly(level.rows, level.cols, rockets, r)).toList();
    // One mistake per level makes the Reel feel real.
    if (!_autoBumped && blocked.isNotEmpty && rockets.length < level.rockets.length * 0.6) {
      _autoBumped = true;
      _tapRocket(blocked[fx.rnd.nextInt(blocked.length)]);
      _autoWait = 0.9;
      return;
    }
    if (free.isEmpty) return;
    free.sort((a, b) => (a.r * 10 + a.c).compareTo(b.r * 10 + b.c));
    _tapRocket(free[fx.rnd.nextInt(free.length)]);
    _autoWait = rockets.length > 30 ? 0.28 : 0.42;
  }

  /// Slow, person-like play that never finishes the level.
  void _teaseStep() {
    if (_teaseDone) return;
    final free = rockets.where((r) => canFly(level.rows, level.cols, rockets, r)).toList();
    final blocked = rockets.where((r) => !canFly(level.rows, level.cols, rockets, r)).toList();
    _teaseMoves++;
    // Moves: 4 good ones, a bump, 2 good ones, a bump, then stop at 1 heart.
    final bumpNow = (_teaseMoves == 5 || _teaseMoves == 8) && blocked.isNotEmpty;
    if (_teaseMoves > 8 || hearts <= 1) {
      _teaseDone = true;
      _reelLog('tease_end');
      _after(4.5, () {
        if (renderMode && (demoOnly >= 0 || _demoIndex + 1 >= demoPlaylist.length)) {
          _rec?.finish();
          return;
        }
        if (mounted) _startDemo(_demoIndex + 1);
      });
      return;
    }
    if (bumpNow) {
      // Pick a blocked rocket near the middle, like a real guess.
      blocked.sort(
        (a, b) => ((a.r - level.rows / 2).abs() + (a.c - level.cols / 2).abs()).compareTo((b.r - level.rows / 2).abs() + (b.c - level.cols / 2).abs()),
      );
      _tapRocket(blocked[fx.rnd.nextInt(min(3, blocked.length))]);
      _autoWait = 2.6 + fx.rnd.nextDouble() * 0.8;
      return;
    }
    if (free.isEmpty) return;
    // Prefer rockets with a long way to fly, so the fire and smoke show well.
    int path(Rocket r) => r.dir.dr < 0
        ? r.r
        : r.dir.dr > 0
        ? level.rows - 1 - r.r
        : r.dir.dc < 0
        ? r.c
        : level.cols - 1 - r.c;
    free.sort((a, b) => path(b).compareTo(path(a)));
    _tapRocket(free[fx.rnd.nextInt(min(3, free.length))]);
    // Think between taps, sometimes longer.
    _autoWait = 1.5 + fx.rnd.nextDouble() * 1.0 + (fx.rnd.nextInt(4) == 0 ? 1.2 : 0);
  }

  void _onTapUp(TapUpDetails d) {
    if (won || lost || bump != null || images.length < colorCount) return;
    final p = d.localPosition - board.topLeft;
    final c = (p.dx / cell).floor(), r = (p.dy / cell).floor();
    if (r < 0 || c < 0 || r >= level.rows || c >= level.cols) return;
    final hit = rockets.where((x) => x.r == r && x.c == c);
    if (hit.isEmpty) return;
    _tapRocket(hit.first);
  }

  void _tapRocket(Rocket r) {
    final s = widget.services;
    taps.add((centerOf(r), 0));
    if (removeMode) {
      removeMode = false;
      state.setRemoves(state.removes - 1);
      rockets.remove(r);
      fx.blast(centerOf(r), cell);
      s.sfx.play('blast', volume: 0.6);
      s.sfx.buzz();
      if (hintId == r.id) hintId = null;
      return;
    }
    if (hintId == r.id) {
      hintId = null;
      if (level.number == 1) state.setTutorialDone();
    }
    final blocker = blockerOf(level.rows, level.cols, rockets, r);
    if (blocker == null) {
      rockets.remove(r);
      flights.add(_Flight(r, centerOf(r)));
      _reelLog('fly');
      s.sfx.play('whoosh');
      s.sfx.buzz();
    } else {
      final gap = (max((blocker.r - r.r).abs(), (blocker.c - r.c).abs()) - 1) * cell;
      bump = _Bump(r, blocker, gap + cell * 0.18);
      s.sfx.play('tap', volume: 0.7);
    }
  }

  void _onHit(_Bump b) {
    final s = widget.services;
    final v = dirVec(b.rocket.dir);
    fx.blast(centerOf(b.rocket) + v * (b.reach + cell * 0.35), cell);
    shakes[b.blocker.id] = 0.35;
    s.sfx.play('blast');
    s.sfx.buzz(strong: true);
    hearts--;
    _bumpsInLevel++;
    _reelLog('bump');
    if (hearts <= 0) {
      lost = true;
      Future.delayed(const Duration(milliseconds: 500), () => s.sfx.play('lose'));
    }
  }

  Future<void> _onWin() async {
    final s = widget.services;
    _reelLog('win');
    s.sfx.play('win');
    s.sfx.buzz(strong: true);
    fx.stars(screen);
    await state.finishLevel(level.number);
    await Future.delayed(const Duration(milliseconds: 900));
    if (mounted) setState(() => _winShown = true);
    _reelLog('card');
    if (autoplay && demoMode) {
      await Future.delayed(const Duration(milliseconds: 2200));
      if (mounted) _startDemo(_demoIndex + 1);
    }
  }

  void _next() {
    final s = widget.services;
    s.sfx.play('button');
    final n = min(level.number + 1, levelCount);
    s.ads.afterWin(level.number, () {
      if (!mounted) return;
      setState(() => _startLevel(n));
    });
  }

  void _retry() {
    widget.services.sfx.play('button');
    setState(() => _startLevel(level.number));
  }

  void _extraHeart() {
    final ok = widget.services.ads.showReward(() {
      if (!mounted) return;
      setState(() {
        hearts = 1;
        lost = false;
      });
    });
    if (!ok) _toast('No video is ready right now. Please try again soon.');
  }

  int _count(_Tool t) => switch (t) {
    _Tool.hint => state.hints,
    _Tool.remove => state.removes,
    _Tool.shuffle => state.shuffles,
  };

  void _useTool(_Tool t) {
    if (won || lost || bump != null) return;
    final s = widget.services;
    s.sfx.play('button');
    if (_count(t) <= 0) {
      final ok = s.ads.showReward(() {
        switch (t) {
          case _Tool.hint:
            state.setHints(state.hints + 1);
          case _Tool.remove:
            state.setRemoves(state.removes + 1);
          case _Tool.shuffle:
            state.setShuffles(state.shuffles + 1);
        }
        _toast('You got 1 more!');
      });
      if (!ok) _toast(demoMode ? 'All used up.' : 'Watch a short video to get 1 more. No video is ready right now.');
      return;
    }
    switch (t) {
      case _Tool.hint:
        final free = rockets.where((r) => canFly(level.rows, level.cols, rockets, r)).toList();
        if (free.isEmpty) return;
        hintId = free[fx.rnd.nextInt(free.length)].id;
        state.setHints(state.hints - 1);
      case _Tool.remove:
        removeMode = !removeMode;
        if (removeMode) _toast('Tap any rocket to remove it.');
      case _Tool.shuffle:
        if (rockets.length < 2) return;
        rockets = shuffleDirs(level.rows, level.cols, rockets, fx.rnd);
        hintId = null;
        for (final r in rockets) {
          shakes[r.id] = 0.25;
        }
        state.setShuffles(state.shuffles - 1);
    }
    setState(() {});
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(msg, textAlign: TextAlign.center),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final bg = state.backgroundData;
    final textColor = Colors.white;
    final k = MediaQuery.sizeOf(context).shortestSide >= 600 ? 1.5 : 1.0;
    return RepaintBoundary(
      key: _shotKey,
      child: Scaffold(
        backgroundColor: Palette.deep,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(bg.image, fit: BoxFit.cover),
            SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                    child: Row(
                      children: [
                        RoundIconButton(
                          key: const Key('back'),
                          size: 48 * k,
                          icon: Icons.home_rounded,
                          onTap: () {
                            widget.services.sfx.play('button');
                            Navigator.of(context).pop();
                          },
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              OutlinedText('Level ${level.number}', size: 30 * k, color: textColor),
                              const SizedBox(height: 2),
                              OutlinedText(
                                removeMode ? 'Tap a rocket to remove it' : 'Tap a rocket to fly it out',
                                size: 14 * k,
                                color: textColor.withValues(alpha: 0.92),
                                weight: FontWeight.w600,
                              ),
                            ],
                          ),
                        ),
                        Hearts(count: hearts, size: 28 * k),
                      ],
                    ),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, c) {
                        screen = MediaQuery.sizeOf(context);
                        final pad = c.maxWidth > 600 ? 40.0 : 16.0;
                        final w = c.maxWidth - pad * 2, h = c.maxHeight - pad * 2;
                        cell = min(min(w / level.cols, h / level.rows), 130.0);
                        final bw = cell * level.cols, bh = cell * level.rows;
                        board = Rect.fromLTWH((c.maxWidth - bw) / 2, (c.maxHeight - bh) / 2, bw, bh);
                        return GestureDetector(
                          key: const Key('board'),
                          behavior: HitTestBehavior.opaque,
                          onTapUp: _onTapUp,
                          child: CustomPaint(size: Size(c.maxWidth, c.maxHeight), painter: _BoardPainter(this)),
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        SizedBox(
                          width: 86 * k,
                          height: 96 * k,
                          child: FittedBox(
                            child: ToolButton(
                              key: const Key('tool_hint'),
                              icon: Icons.lightbulb_rounded,
                              label: 'Hint',
                              count: state.hints,
                              onTap: () => _useTool(_Tool.hint),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 86 * k,
                          height: 96 * k,
                          child: FittedBox(
                            child: ToolButton(
                              key: const Key('tool_remove'),
                              icon: Icons.auto_fix_high_rounded,
                              label: 'Remove',
                              count: state.removes,
                              active: removeMode,
                              onTap: () => _useTool(_Tool.remove),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 86 * k,
                          height: 96 * k,
                          child: FittedBox(
                            child: ToolButton(
                              key: const Key('tool_shuffle'),
                              icon: Icons.shuffle_rounded,
                              label: 'Shuffle',
                              count: state.shuffles,
                              onTap: () => _useTool(_Tool.shuffle),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  BannerSlot(ads: widget.services.ads),
                ],
              ),
            ),
            if (_winShown)
              ResultCard(
                key: const Key('win_card'),
                title: level.number >= levelCount ? 'You finished all levels!' : 'Level ${level.number} complete!',
                subtitle: _bumpsInLevel == 0 ? 'Perfect, no bumps!' : 'Great flying!',
                stars: hearts,
                primary: level.number >= levelCount ? 'Play again' : 'Next level',
                onPrimary: _next,
              ),
            if (lost)
              ResultCard(
                key: const Key('lose_card'),
                title: 'Out of hearts',
                subtitle: 'Rockets bumped 3 times. Try again?',
                stars: 0,
                primary: 'Try again',
                onPrimary: _retry,
                secondary: demoMode ? null : 'Watch video: +1 heart',
                onSecondary: _extraHeart,
              ),
          ],
        ),
      ),
    );
  }
}

class _BoardPainter extends CustomPainter {
  _BoardPainter(this.g);
  final _GameScreenState g;

  @override
  void paint(Canvas canvas, Size size) {
    final b = g.board, cell = g.cell;
    // Board panel: soft shadow, tinted glass, thick frame with a thin inner line,
    // so the board stands out on every background. Dark backgrounds get dark glass
    // with a white frame; light backgrounds get white glass with a dark frame.
    final dark = g.state.backgroundData.dark;
    final panel = RRect.fromRectAndRadius(b.inflate(cell * 0.14), Radius.circular(cell * 0.3));
    final frameW = max(4.0, cell * 0.07);
    canvas.drawRRect(
      panel.shift(Offset(0, cell * 0.06)),
      Paint()
        ..color = const Color(0x55000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.drawRRect(panel, Paint()..color = dark ? const Color(0x8C140F38) : const Color(0x73FFFFFF));
    canvas.drawRRect(
      panel,
      Paint()
        ..color = dark ? const Color(0xE6FFFFFF) : const Color(0xFF2E2266)
        ..style = PaintingStyle.stroke
        ..strokeWidth = frameW,
    );
    canvas.drawRRect(
      panel.deflate(frameW * 0.9),
      Paint()
        ..color = dark ? const Color(0x66A99BFF) : const Color(0xCCFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1.5, frameW * 0.35),
    );
    final cellPaint = Paint()..color = dark ? const Color(0x1FFFFFFF) : const Color(0x40FFFFFF);
    final cellLine = Paint()
      ..color = dark ? const Color(0x26FFFFFF) : const Color(0x332E2266)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (var r = 0; r < g.level.rows; r++) {
      for (var c = 0; c < g.level.cols; c++) {
        final rect = Rect.fromLTWH(b.left + c * cell, b.top + r * cell, cell, cell).deflate(cell * 0.05);
        final rr = RRect.fromRectAndRadius(rect, Radius.circular(cell * 0.16));
        canvas.drawRRect(rr, cellPaint);
        canvas.drawRRect(rr, cellLine);
      }
    }
    if (g.images.length < colorCount) return;

    final bump = g.bump;
    for (final r in g.rockets) {
      var center = g.centerOf(r);
      final shake = g.shakes[r.id];
      if (shake != null) center += Offset(sin(g.time * 60) * cell * 0.05 * (shake / 0.35), 0);
      if (bump != null && bump.rocket.id == r.id) {
        final t = bump.t;
        final k = t < 0.16 ? Curves.easeIn.transform(t / 0.16) : 1 - Curves.easeOut.transform(((t - 0.16) / 0.34).clamp(0, 1));
        center += g.dirVec(r.dir) * bump.reach * k;
      }
      if (g.hintId == r.id) {
        final pulse = 0.5 + 0.5 * sin(g.time * 6);
        canvas.drawCircle(
          center,
          cell * (0.5 + 0.06 * pulse),
          Paint()
            ..color = Color.fromRGBO(255, 230, 90, 0.35 + 0.35 * pulse)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
        );
      }
      if (g.removeMode) {
        canvas.drawCircle(
          center,
          cell * 0.46,
          Paint()
            ..color = const Color(0x55FF5A7A)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        );
      }
      _rocket(canvas, r, center, cell);
    }
    for (final f in g.flights) {
      final v = g.dirVec(f.rocket.dir);
      paintEngineGlow(canvas, f.pos - v * cell * 0.4, cell);
    }
    g.fx.paint(canvas);
    for (final t in g.taps) {
      final k = t.$2 / 0.45;
      canvas.drawCircle(
        t.$1,
        cell * (0.25 + 0.35 * k),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.85 * (1 - k))
          ..style = PaintingStyle.stroke
          ..strokeWidth = cell * 0.07 * (1 - k) + 1,
      );
    }
    for (final f in g.flights) {
      _rocket(canvas, f.rocket, f.pos, cell);
    }
  }

  void _rocket(Canvas canvas, Rocket r, Offset center, double cell) {
    final img = g.images[r.color]!;
    final h = cell * 0.86;
    final w = h * img.width / img.height;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(r.dir.angle);
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      Rect.fromCenter(center: Offset.zero, width: w, height: h),
      Paint()..filterQuality = FilterQuality.medium,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
