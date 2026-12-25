import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'ads.dart';
import 'catalog.dart';
import 'logic.dart';
import 'services.dart';
import 'shop_screen.dart';
import 'widgets.dart';

/// One level: sort the fridge before the time runs out, or restock it.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.services, required this.level});
  final Services services;
  final int level;
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _Pop {
  _Pop(this.box, this.food, this.combo);
  final int box;
  final String food;
  final int combo;
  double age = 0;
}

class _GameScreenState extends State<GameScreen> with SingleTickerProviderStateMixin {
  Services get s => widget.services;
  late LevelSpec spec;
  late Board board;
  Restock? restock;
  final history = <Board>[];
  late Ticker _ticker;
  Duration _last = Duration.zero;
  double timeLeft = 0;
  double total = 1;
  bool paused = false;
  bool over = false;
  bool won = false;
  (int, int)? selected;
  (int, int)? hintFrom;
  int? hintTo;
  final pops = <_Pop>[];
  double lastClear = -10;
  double clock = 0;
  int combo = 0;
  int earned = 0;
  int starCount = 0;
  int lastTick = -1;
  int coinsThisLevel = 0;
  bool doubled = false;
  final rnd = Random();

  @override
  void initState() {
    super.initState();
    _start();
    _ticker = createTicker(_tick)..start();
  }

  void _start() {
    spec = LevelSpec.of(widget.level);
    board = buildLevel(widget.level);
    restock = spec.restock ? Restock.of(widget.level) : null;
    history.clear();
    total = spec.seconds.toDouble();
    timeLeft = total;
    over = false;
    won = false;
    paused = false;
    selected = null;
    hintFrom = null;
    hintTo = null;
    pops.clear();
    combo = 0;
    coinsThisLevel = 0;
    doubled = false;
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _tick(Duration now) {
    var dt = (now - _last).inMicroseconds / 1e6;
    _last = now;
    if (dt <= 0 || dt > 0.1) dt = 1 / 60;
    clock += dt;
    var changed = false;
    if (pops.isNotEmpty) {
      for (final p in pops) {
        p.age += dt;
      }
      pops.removeWhere((p) => p.age > 0.9);
      changed = true;
    }
    if (!over && !paused && restock == null) {
      timeLeft = max(0, timeLeft - dt);
      final sec = timeLeft.ceil();
      if (sec <= 10 && sec != lastTick && sec > 0) {
        lastTick = sec;
        s.sfx.play('tick');
      }
      if (timeLeft <= 0) _lose('Time is up!');
      changed = true;
    }
    if (changed && mounted) setState(() {});
  }

  // --- moves ---

  void _tryMove(int fromBox, int fromSlot, int toBox) {
    if (over || fromBox == toBox) return;
    final slot = board.freeSlot(toBox);
    if (slot < 0) {
      s.sfx.play('nope');
      return;
    }
    final m = Move(fromBox, fromSlot, toBox, slot);
    if (!board.canMove(m)) return;
    history.add(board.copy());
    if (history.length > 30) history.removeAt(0);
    final r = board.apply(m);
    selected = null;
    hintFrom = null;
    hintTo = null;
    if (r.cleared != null) {
      final quick = clock - lastClear < 3.5;
      combo = quick ? combo + 1 : 1;
      lastClear = clock;
      pops.add(_Pop(r.clearedBox!, r.cleared!, combo));
      coinsThisLevel += combo >= 2 ? 2 + combo : 2;
      s.sfx.play(combo >= 2 ? 'combo' : 'pop');
      s.sfx.buzz(strong: combo >= 3);
    } else {
      s.sfx.play('drop');
      s.sfx.buzz();
    }
    if (board.won) {
      _win();
    } else if (board.freeFront == 0) {
      _lose('The fridge is full!');
    }
    setState(() {});
  }

  void _tapItem(int box, int slot) {
    if (over) return;
    final sel = selected;
    if (sel != null && sel.$1 != box) {
      // a food is picked: tapping another box's food means "put it in that box"
      _tryMove(sel.$1, sel.$2, box);
      return;
    }
    if (selected == (box, slot)) {
      setState(() => selected = null);
      return;
    }
    s.sfx.play('pick');
    setState(() => selected = (box, slot));
  }

  void _tapBox(int box) {
    final sel = selected;
    if (sel == null || over) return;
    _tryMove(sel.$1, sel.$2, box);
  }

  // --- helpers ---

  Future<bool> _pay(int coins, String what) async {
    if (await s.state.spend(coins)) return true;
    if (!mounted) return false;
    if (s.ads.hasReward) {
      final watch = await showPanel<bool>(context, (c) => Panel(
        title: 'Free $what?',
        onClose: () => Navigator.pop(c, false),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('You need more coins. Watch a short video to use it for free.', textAlign: TextAlign.center, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Palette.navy)),
            const SizedBox(height: 14),
            ChunkyButton(
              width: 240,
              color: Palette.purple,
              onTap: () => Navigator.pop(c, true),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.play_circle_fill, color: Colors.white), SizedBox(width: 8), OutlinedText('Watch video', size: 20)]),
            ),
          ],
        ),
      ));
      if (watch != true) return false;
      var got = false;
      paused = true;
      final shown = s.ads.showReward(() => got = true);
      if (!shown) {
        paused = false;
        _toast('No video right now. Please try again soon.');
        return false;
      }
      // wait until the video closes
      for (var i = 0; i < 600 && !got; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        if (!s.ads.hasReward && i > 20 && !got) break;
      }
      paused = false;
      return got;
    }
    _toast('Not enough coins. Win levels to earn more!');
    return false;
  }

  void _toast(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text, style: const TextStyle(fontWeight: FontWeight.w700)), behavior: SnackBarBehavior.floating, duration: const Duration(seconds: 2)));
  }

  Future<void> _undo() async {
    if (history.isEmpty || over) return;
    if (!await _pay(Coins.undo, 'undo')) return;
    s.sfx.play('pick');
    setState(() {
      board = history.removeLast();
      selected = null;
    });
  }

  Future<void> _hint() async {
    if (over) return;
    final m = board.hint(rnd: rnd);
    if (m == null) return;
    if (!await _pay(Coins.hint, 'hint')) return;
    s.sfx.play('combo', volume: 0.5);
    setState(() {
      hintFrom = (m.fromBox, m.fromSlot);
      hintTo = m.toBox;
    });
  }

  Future<void> _shuffle() async {
    if (over) return;
    if (!await _pay(Coins.shuffle, 'shuffle')) return;
    s.sfx.play('pop');
    setState(() {
      history.add(board.copy());
      board.shuffleFront(rnd);
      selected = null;
    });
  }

  Future<void> _addTime() async {
    if (over) return;
    if (!await _pay(Coins.time, 'time')) return;
    s.sfx.play('coin');
    setState(() {
      timeLeft += Coins.extraSeconds;
      total = max(total, timeLeft);
    });
  }

  // --- end of level ---

  Future<void> _win() async {
    over = true;
    won = true;
    final f = restock != null ? 1.0 : timeLeft / total;
    starCount = f > 0.5 ? 3 : (f > 0.25 ? 2 : 1);
    earned = (restock != null ? Coins.restock : Coins.win) + coinsThisLevel + starCount * 5;
    await s.state.addCoins(earned);
    await s.state.finishLevel(widget.level, starCount);
    s.sfx.play('win');
    s.sfx.buzz(strong: true);
    if (mounted) setState(() {});
  }

  void _lose(String why) {
    if (over) return;
    over = true;
    won = false;
    s.sfx.play('lose');
    if (mounted) {
      setState(() {});
      Future<void>.delayed(const Duration(milliseconds: 400), () => _showLose(why));
    }
  }

  Future<void> _showLose(String why) async {
    if (!mounted) return;
    final again = await showPanel<String>(context, (c) => Panel(
      title: why,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(why.startsWith('Time') ? 'assets/items/hourglass_done.png' : 'assets/items/ice.png', width: 80, height: 80),
          const SizedBox(height: 10),
          Text(why.startsWith('Time') ? 'Get ${Coins.extraSeconds} more seconds and keep going?' : 'Take back your last moves and keep going?', textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Palette.navy)),
          const SizedBox(height: 14),
          ChunkyButton(
            key: const ValueKey('continue'),
            width: 250,
            onTap: () => Navigator.pop(c, 'coins'),
            child: Row(mainAxisSize: MainAxisSize.min, children: [const OutlinedText('Continue', size: 20), const SizedBox(width: 8), Image.asset('assets/items/coin.png', width: 22), const OutlinedText(' ${Coins.time}', size: 18)]),
          ),
          if (s.ads.hasReward) ...[
            const SizedBox(height: 8),
            ChunkyButton(
              width: 250,
              color: Palette.purple,
              onTap: () => Navigator.pop(c, 'video'),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.play_circle_fill, color: Colors.white), SizedBox(width: 8), OutlinedText('Continue free', size: 20)]),
            ),
          ],
          const SizedBox(height: 8),
          ChunkyButton(key: const ValueKey('retry'), width: 250, color: const Color(0xFF8FA6C4), onTap: () => Navigator.pop(c, 'retry'), child: const OutlinedText('Try again', size: 20)),
        ],
      ),
    ));
    if (!mounted) return;
    var go = false;
    if (again == 'coins') {
      go = await s.state.spend(Coins.time);
      if (!go) _toast('Not enough coins.');
    } else if (again == 'video') {
      final done = s.ads.showReward(() => go = true);
      if (!done) _toast('No video right now. Please try again soon.');
      for (var i = 0; i < 600 && done && !go; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        if (!s.ads.hasReward && i > 20 && !go) break;
      }
    }
    if (go) {
      setState(() {
        over = false;
        if (timeLeft <= 0) {
          timeLeft = Coins.extraSeconds.toDouble();
          total = max(total, timeLeft);
        }
        for (var i = 0; i < 3 && history.isNotEmpty && board.freeFront < 3; i++) {
          board = history.removeLast();
        }
      });
      return;
    }
    if (again == 'retry') {
      setState(_start);
    } else if (again == null || again == 'coins' || again == 'video') {
      // closed, or the paid continue did not happen: show the panel again
      if (over && !won) _showLose(why);
    }
  }

  void _next() {
    s.sfx.play('button');
    s.ads.afterWin(s.state.wins, () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => GameScreen(services: s, level: widget.level + 1)));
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

  // --- building ---

  @override
  Widget build(BuildContext context) {
    final theme = themeById(s.state.theme);
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFF4E6), Color(0xFFFFE0C2)])),
        child: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  _top(),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
                      child: LayoutBuilder(builder: (c, box) => restock != null ? _restockView(box.biggest, theme) : _fridge(box.biggest, theme)),
                    ),
                  ),
                  if (restock == null) _boosters(),
                  if (!s.state.noAds) BannerSlot(ads: s.ads),
                ],
              ),
              if (over && won) Positioned.fill(child: _winPanel()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _top() {
    final f = (timeLeft / total).clamp(0.0, 1.0);
    final low = timeLeft <= 10;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 2),
      child: Column(
        children: [
          Row(
            children: [
              RoundIconButton(key: const ValueKey('home'), icon: Icons.home_rounded, onTap: () => Navigator.pop(context), color: const Color(0xFF6E86A6), size: 42),
              const Spacer(),
              OutlinedText(restock != null ? 'Restock time!' : 'Level ${widget.level}', size: 26),
              const Spacer(),
              ListenableBuilder(listenable: s.state, builder: (_, _) => CoinPill(coins: s.state.coins)),
            ],
          ),
          const SizedBox(height: 6),
          if (restock == null)
            Row(
              children: [
                Image.asset('assets/items/hourglass_done.png', width: 30),
                const SizedBox(width: 6),
                Expanded(
                  child: Container(
                    height: 20,
                    decoration: BoxDecoration(color: const Color(0x33000000), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white, width: 2)),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: max(0.02, f),
                        child: Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), gradient: LinearGradient(colors: low ? const [Color(0xFFFF7A7A), Color(0xFFFF3B3B)] : const [Color(0xFF6EE7A8), Color(0xFF2DBE6C)]))),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(width: 52, child: OutlinedText(_clockText(timeLeft), size: 18, color: low ? const Color(0xFFFF6B6B) : Colors.white)),
              ],
            )
          else
            const OutlinedText('Put each food in its place', size: 17),
        ],
      ),
    );
  }

  String _clockText(double t) {
    final s = t.ceil();
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  /// Positions of the boxes inside the fridge.
  List<Rect> _boxRects(Size area, int n) {
    final cols = n <= 4 ? 2 : (n <= 8 ? 2 : 3);
    final rows = (n / cols).ceil();
    const pad = 16.0, gap = 10.0;
    final innerW = area.width - pad * 2;
    final innerH = area.height - pad * 2 - 10;
    final cw = (innerW - gap * (cols - 1)) / cols;
    final ch = min(cw * 0.95, (innerH - gap * (rows - 1)) / rows);
    final usedH = ch * rows + gap * (rows - 1);
    final top = pad + (innerH - usedH) / 2 + 6;
    return [
      for (var i = 0; i < n; i++)
        Rect.fromLTWH(pad + (i % cols) * (cw + gap), top + (i ~/ cols) * (ch + gap), cw, ch),
    ];
  }

  Widget _fridgeBody(Size area, FridgeTheme theme, List<Rect> shelves, {required List<Widget> children}) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              color: theme.body,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: theme.edge, width: 4),
              boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 18, offset: Offset(0, 8))],
            ),
          ),
        ),
        Positioned.fill(
          left: 8,
          right: 8,
          top: 8,
          bottom: 8,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white, theme.inside]),
              border: Border.all(color: theme.edge.withValues(alpha: 0.5), width: 2),
            ),
          ),
        ),
        // soft light at the top
        Positioned(
          top: 14,
          left: area.width * 0.3,
          right: area.width * 0.3,
          child: Container(height: 6, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(4), boxShadow: const [BoxShadow(color: Color(0xCCFFFFFF), blurRadius: 14, spreadRadius: 4)])),
        ),
        // glass shelves under each row
        for (final r in shelves)
          Positioned(
            left: 12,
            right: 12,
            top: r.bottom - 2,
            child: Container(height: 7, decoration: BoxDecoration(color: const Color(0x88BFE3F5), borderRadius: BorderRadius.circular(3), border: Border.all(color: const Color(0xAAFFFFFF)))),
          ),
        ...children,
      ],
    );
  }

  Widget _fridge(Size area, FridgeTheme theme) {
    final rects = _boxRects(area, board.boxes.length);
    final shelfRows = <double, Rect>{};
    for (final r in rects) {
      shelfRows[r.bottom] = r;
    }
    return _fridgeBody(area, theme, shelfRows.values.toList(), children: [
      for (var i = 0; i < board.boxes.length; i++) Positioned.fromRect(rect: rects[i], child: _box(i, rects[i].size)),
      for (final p in pops) Positioned.fromRect(rect: rects[p.box], child: IgnorePointer(child: _popView(p, rects[p.box].size))),
    ]);
  }

  Widget _box(int bi, Size sz) {
    final b = board.boxes[bi];
    final item = min(sz.width / 3.3, sz.height * 0.52);
    final hinted = hintTo == bi;
    return DragTarget<(int, int)>(
      onWillAcceptWithDetails: (d) => d.data.$1 != bi && b.freeFront > 0,
      onAcceptWithDetails: (d) => _tryMove(d.data.$1, d.data.$2, bi),
      builder: (context, cand, _) {
        final hot = cand.isNotEmpty;
        return GestureDetector(
          key: ValueKey('box_$bi'),
          behavior: HitTestBehavior.opaque,
          onTap: () => _tapBox(bi),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: hot ? const Color(0x553FD38A) : const Color(0x26FFFFFF),
              border: Border.all(color: hot || hinted ? Palette.green : const Color(0x99A9C9DE), width: hot || hinted ? 3 : 2),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // the next row, peeking from behind
                if (b.rows.length > 1)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: sz.height * 0.05,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        for (final x in b.rows[1])
                          SizedBox(
                            width: item * 0.72,
                            height: item * 0.72,
                            child: x == null ? null : Opacity(opacity: 0.45, child: ColorFiltered(colorFilter: const ColorFilter.mode(Color(0x55546A80), BlendMode.srcATop), child: Image.asset(foodImage(x)))),
                          ),
                      ],
                    ),
                  ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: sz.height * 0.08,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [for (var si = 0; si < 3; si++) _slot(bi, si, b.front[si], item)],
                  ),
                ),
                if (b.behind > 0)
                  Positioned(
                    right: 4,
                    top: 3,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(color: const Color(0xCC1C3557), borderRadius: BorderRadius.circular(8)),
                      child: Text('+${b.behind}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Colors.white)),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _slot(int bi, int si, String? food, double size) {
    if (food == null) {
      return SizedBox(
        width: size,
        height: size,
        child: Center(child: Container(width: size * 0.5, height: 6, decoration: BoxDecoration(color: const Color(0x22000000), borderRadius: BorderRadius.circular(4)))),
      );
    }
    final sel = selected == (bi, si);
    final hint = hintFrom == (bi, si);
    final img = Image.asset(foodImage(food), width: size, height: size);
    return Draggable<(int, int)>(
      data: (bi, si),
      onDragStarted: () => s.sfx.play('pick'),
      feedback: Transform.scale(scale: 1.25, child: SizedBox(width: size, height: size, child: img)),
      childWhenDragging: SizedBox(width: size, height: size, child: Opacity(opacity: 0.25, child: img)),
      child: GestureDetector(
        key: ValueKey('item_${bi}_$si'),
        onTap: () => _tapItem(bi, si),
        child: AnimatedScale(
          scale: sel ? 1.18 : (hint ? 1.0 + 0.1 * sin(clock * 10).abs() : 1.0),
          duration: const Duration(milliseconds: 120),
          child: Container(
            decoration: sel || hint ? BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: (hint ? Palette.green : Palette.gold).withValues(alpha: 0.7), blurRadius: 14, spreadRadius: 2)]) : null,
            child: img,
          ),
        ),
      ),
    );
  }

  Widget _popView(_Pop p, Size sz) {
    final t = (p.age / 0.9).clamp(0.0, 1.0);
    final item = min(sz.width / 3.3, sz.height * 0.52);
    final scale = 1 + 0.5 * Curves.easeOut.transform(min(1, t * 2));
    final fade = 1 - Curves.easeIn.transform(t);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 0,
          right: 0,
          bottom: sz.height * 0.08,
          child: Opacity(
            opacity: fade,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [for (var i = 0; i < 3; i++) Transform.translate(offset: Offset(0, -t * 30), child: Transform.scale(scale: scale, child: Image.asset(foodImage(p.food), width: item, height: item)))],
            ),
          ),
        ),
        // sparkles
        for (var k = 0; k < 8; k++)
          Positioned(
            left: sz.width / 2 + cos(k * pi / 4) * sz.width * 0.45 * t - 9,
            top: sz.height / 2 + sin(k * pi / 4) * sz.height * 0.6 * t - 9,
            child: Opacity(opacity: fade, child: Image.asset('assets/items/glowing_star.png', width: 18, height: 18)),
          ),
        if (p.combo >= 2)
          Positioned.fill(child: Center(child: Opacity(opacity: fade, child: Transform.translate(offset: Offset(0, -sz.height * 0.6 - t * 30), child: OutlinedText('Combo x${p.combo}!', size: 22, color: Palette.gold))))),
      ],
    );
  }

  Widget _boosters() {
    Widget b(String key, String img, String label, int price, VoidCallback onTap) => GestureDetector(
      key: ValueKey(key),
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white, Color(0xFFDDEEFF)]),
              border: Border.all(color: Palette.blue, width: 3),
              boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 6, offset: Offset(0, 3))],
            ),
            child: Image.asset(img),
          ),
          const SizedBox(height: 2),
          Row(mainAxisSize: MainAxisSize.min, children: [Image.asset('assets/items/coin.png', width: 15), Text(' $price', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Palette.navy))]),
          Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF5B6B80))),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 2, 10, 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          b('undo', 'assets/items/gear.png', 'Undo', Coins.undo, _undo),
          b('hint', 'assets/items/light_bulb.png', 'Hint', Coins.hint, _hint),
          b('shuffle', 'assets/items/basket.png', 'Shuffle', Coins.shuffle, _shuffle),
          b('time', 'assets/items/hourglass_done.png', '+${Coins.extraSeconds}s', Coins.time, _addTime),
        ],
      ),
    );
  }

  // --- restock levels ---

  Widget _restockView(Size area, FridgeTheme theme) {
    final rs = restock!;
    final rows = rs.shelves.length;
    final basketH = min(120.0, area.height * 0.2);
    final fridgeArea = Size(area.width, area.height - basketH - 10);
    const pad = 22.0;
    final rowH = (fridgeArea.height - pad * 2) / rows;
    final cols = rs.shelves.first.length;
    final cw = (fridgeArea.width - pad * 2) / cols;
    final item = min(cw * 0.78, rowH * 0.72);
    final shelfRects = [for (var r = 0; r < rows; r++) Rect.fromLTWH(pad, pad + r * rowH, fridgeArea.width - pad * 2, rowH)];
    final next = rs.queue.take(3).toList();
    return Column(
      children: [
        SizedBox(
          width: fridgeArea.width,
          height: fridgeArea.height,
          child: _fridgeBody(fridgeArea, theme, shelfRects, children: [
            for (var r = 0; r < rows; r++)
              for (var c = 0; c < cols; c++)
                Positioned(
                  left: pad + c * cw + (cw - item) / 2,
                  top: pad + r * rowH + rowH - item - 6,
                  width: item,
                  height: item,
                  child: DragTarget<String>(
                    onWillAcceptWithDetails: (d) => !rs.filled[r][c],
                    onAcceptWithDetails: (d) => _place(d.data, r, c),
                    builder: (_, cand, _) => rs.filled[r][c]
                        ? TweenAnimationBuilder<double>(
                            tween: Tween(begin: 1.35, end: 1),
                            duration: const Duration(milliseconds: 260),
                            curve: Curves.easeOutBack,
                            builder: (_, v, child) => Transform.scale(scale: v, child: child),
                            child: Image.asset(foodImage(rs.shelves[r][c])),
                          )
                        : Opacity(
                            opacity: cand.isNotEmpty ? 0.55 : 0.22,
                            child: ColorFiltered(colorFilter: const ColorFilter.mode(Color(0xFF6E86A6), BlendMode.srcIn), child: Image.asset(foodImage(rs.shelves[r][c]))),
                          ),
                  ),
                ),
          ]),
        ),
        const SizedBox(height: 10),
        Container(
          height: basketH,
          decoration: BoxDecoration(
            color: const Color(0xFFE9C79A),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFB98A52), width: 4),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final f in next)
                Draggable<String>(
                  data: f,
                  onDragStarted: () => s.sfx.play('pick'),
                  feedback: SizedBox(width: item * 1.15, height: item * 1.15, child: Image.asset(foodImage(f))),
                  childWhenDragging: SizedBox(width: basketH * 0.7, height: basketH * 0.7),
                  child: GestureDetector(onTap: () => _autoPlace(f), child: Image.asset(foodImage(f), width: basketH * 0.7, height: basketH * 0.7)),
                ),
              if (next.isEmpty) const OutlinedText('All done!', size: 24),
            ],
          ),
        ),
      ],
    );
  }

  void _place(String food, int r, int c) {
    final rs = restock!;
    if (rs.place(food, r, c)) {
      s.sfx.play('place');
      s.sfx.buzz();
      coinsThisLevel += 1;
      if (rs.done) _win();
    } else {
      s.sfx.play('nope');
    }
    setState(() {});
  }

  /// Tapping a food in the basket puts it in its first free place.
  void _autoPlace(String food) {
    final rs = restock!;
    for (var r = 0; r < rs.shelves.length; r++) {
      for (var c = 0; c < rs.shelves[r].length; c++) {
        if (!rs.filled[r][c] && rs.shelves[r][c] == food) {
          _place(food, r, c);
          return;
        }
      }
    }
  }

  Widget _winPanel() {
    return Container(
      color: const Color(0x88102340),
      child: Panel(
        title: restock != null ? 'Restocked!' : 'Fridge sorted!',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < 3; i++)
                  Padding(
                    padding: EdgeInsets.only(bottom: i == 1 ? 14 : 0, left: 4, right: 4),
                    child: Opacity(opacity: i < starCount ? 1 : 0.25, child: Image.asset('assets/items/star.png', width: i == 1 ? 70 : 56)),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset('assets/items/coin.png', width: 40),
                const SizedBox(width: 8),
                OutlinedText('+$earned', size: 36, color: Palette.gold),
              ],
            ),
            const SizedBox(height: 14),
            if (!doubled && s.ads.hasReward)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ChunkyButton(
                  width: 250,
                  color: Palette.purple,
                  onTap: _double,
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.play_circle_fill, color: Colors.white), SizedBox(width: 8), OutlinedText('2x coins', size: 22)]),
                ),
              ),
            ChunkyButton(key: const ValueKey('next'), width: 250, onTap: _next, child: const OutlinedText('Next level', size: 22)),
          ],
        ),
      ),
    );
  }
}

/// Opens the shop from anywhere.
void openShop(BuildContext context, Services s, {bool themes = false}) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => ShopScreen(services: s, startOnThemes: themes)));
}

