import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'ads.dart';
import 'catalog.dart';
import 'cup_view.dart';
import 'levels.dart';
import 'services.dart';
import 'state.dart';
import 'widgets.dart';

List<Move>? _hintJob(Board b) => solve(b, nodeLimit: 80000);

class _Snap {
  _Snap(this.board, this.hidden);
  final Board board;
  final List<int> hidden;
}

class _Pour {
  _Pour(this.from, this.to, this.drink, this.amount, this.served, this.closedBefore);
  final int from, to, drink, amount;
  final List<int> served;
  final Set<int> closedBefore;
  double t = 0;
  bool soundDone = false;
  bool landed = false;
}

/// How long one pour takes, in seconds.
const double pourTime = 0.95;

class GameScreen extends StatefulWidget {
  /// Set only when recording Reels: each frame moves the game on by this many seconds, so videos play smoothly.
  static double? recordStep;

  const GameScreen({super.key, required this.services, required this.levelNumber, this.daily = false});
  final Services services;
  final int levelNumber;
  final bool daily;
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with SingleTickerProviderStateMixin {
  Services get s => widget.services;
  GameState get st => s.state;

  Level? level;
  late Board board;
  late List<int> hidden;
  final undo = <_Snap>[];
  int freeUndos = Coins.freeUndosPerLevel;
  int helpers = 0;
  bool streakGift = false; // this win gave a free hint
  bool extraUsed = false;
  int? selected;
  _Pour? pour;
  final serveAnim = <int, double>{};
  final meltAnim = <int, double>{};
  final unlockAnim = <int, double>{};
  final shakes = <int, double>{};
  Move? hint;
  double hintT = 0;
  double clock = 0;
  bool won = false;
  bool showWin = false;
  bool stuck = false;
  bool doubled = false;
  int earned = 0;
  int stars = 3;
  String? tip;
  String? toast;
  double toastT = 0;
  bool tutorial = false;
  Move? tutorialMove;

  late final Ticker _ticker;
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
    st.addListener(_changed);
    _load();
  }

  Future<void> _load() async {
    // Let the screen show first; making a level takes a moment.
    await Future<void>.delayed(const Duration(milliseconds: 30));
    final lv = widget.daily ? dailyLevel(DateTime.now()) : buildLevel(widget.levelNumber);
    if (!mounted) return;
    setState(() {
      level = lv;
      _reset();
    });
    _tips(lv);
    _kick();
  }

  /// Starts the frame clock when something moves. It stops by itself when all is still.
  void _kick() {
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _reset() {
    final lv = level!;
    board = Board.start(lv.cups, lv.special);
    hidden = List.of(lv.hidden);
    undo.clear();
    freeUndos = Coins.freeUndosPerLevel;
    helpers = 0;
    extraUsed = false;
    selected = null;
    pour = null;
    serveAnim.clear();
    meltAnim.clear();
    unlockAnim.clear();
    hint = null;
    won = false;
    showWin = false;
    stuck = false;
    tutorial = widget.levelNumber == 1 && !widget.daily && !st.tutorialDone;
    tutorialMove = tutorial ? solve(board)?.first : null;
  }

  void _tips(Level lv) {
    String? t;
    if (lv.hasLocked && !st.tipSeen('locked')) {
      t = 'Locked cup! Serve the drink shown on the lock to open it.';
      st.setTipSeen('locked');
    } else if (lv.hasFrozen && !st.tipSeen('frozen')) {
      t = 'Frozen cup! Serve other drinks to melt the ice.';
      st.setTipSeen('frozen');
    } else if (lv.hasHidden && !st.tipSeen('hidden')) {
      t = 'Mystery drinks! A "?" layer shows its drink when the layer above it is poured out.';
      st.setTipSeen('hidden');
    }
    if (t != null) {
      setState(() => tip = t);
    } else if (!widget.daily && isHardLevel(lv.number)) {
      setState(() => _say('Hard level! Win it for double coins.'));
    }
  }

  @override
  void didUpdateWidget(GameScreen old) {
    super.didUpdateWidget(old);
    if (old.levelNumber != widget.levelNumber || old.daily != widget.daily) {
      level = null;
      _load();
    }
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    if (!widget.daily && !won && undo.isNotEmpty) st.endStreak();
    st.removeListener(_changed);
    _ticker.dispose();
    super.dispose();
  }

  bool get _animating => pour != null || serveAnim.isNotEmpty || meltAnim.isNotEmpty || unlockAnim.isNotEmpty || shakes.isNotEmpty || hint != null || toast != null || tutorial;

  void _tick(Duration now) {
    final dt = GameScreen.recordStep ?? ((now - _last).inMicroseconds / 1e6).clamp(0.0, 0.1);
    _last = now;
    clock += dt;
    if (!_animating) {
      _ticker.stop();
      return;
    }
    final p = pour;
    if (p != null) {
      p.t += dt / pourTime;
      if (!p.soundDone && p.t >= 0.3) {
        p.soundDone = true;
        s.sfx.play('pour');
      }
      if (!p.landed && p.t >= 0.75) {
        p.landed = true;
        _landed(p);
      }
      if (p.t >= 1) {
        pour = null;
        _afterPour();
      }
    }
    _age(serveAnim, 0.7, dt);
    _age(meltAnim, 0.8, dt);
    _age(unlockAnim, 0.8, dt);
    shakes.updateAll((_, v) => v - dt);
    shakes.removeWhere((_, v) => v <= 0);
    if (hint != null) {
      hintT += dt;
      if (hintT > 3.2) hint = null;
    }
    if (toast != null) {
      toastT += dt;
      if (toastT > 2.6) toast = null;
    }
    setState(() {});
  }

  void _age(Map<int, double> m, double secs, double dt) {
    m.updateAll((_, v) => v + dt / secs);
    m.removeWhere((_, v) => v >= 1);
  }

  void _say(String text) {
    toast = text;
    toastT = 0;
    _kick();
  }

  // ---------------- play ----------------

  /// Ends the running pour at once, so fast taps are never lost.
  void _finishPour() {
    final p = pour;
    if (p == null) return;
    if (!p.landed) {
      p.landed = true;
      _landed(p);
    }
    pour = null;
    _afterPour();
  }

  void _tapCup(int i) {
    if (level == null || won) return;
    if (pour != null) _finishPour();
    if (won || stuck) return;
    tip = null;
    if (!board.isOpen(i)) {
      _nope(i);
      final sp = board.special[i]!;
      if (sp.frozen) {
        final left = sp.needs - board.served.length;
        _say(left == 1 ? 'Serve 1 more drink to melt the ice.' : 'Serve $left more drinks to melt the ice.');
      } else {
        _say('Serve the ${drinks[sp.key].name} to open this cup.');
      }
      return;
    }
    if (board.isServedCup(i)) {
      _nope(i);
      return;
    }
    final sel = selected;
    if (sel == null) {
      if (board.cups[i].isEmpty) {
        _nope(i);
        return;
      }
      s.sfx.play('tap');
      s.sfx.buzz();
      setState(() => selected = i);
      return;
    }
    if (sel == i) {
      s.sfx.play('tap', volume: 0.6);
      setState(() => selected = null);
      return;
    }
    if (board.pourAmount(sel, i) > 0) {
      _pour(sel, i);
    } else {
      _nope(i);
      if (board.cups[i].length >= cupSize) {
        _say('That cup is full.');
      } else if (board.cups[i].isNotEmpty) {
        _say('Pour onto the same drink, or into an empty cup.');
      }
      setState(() => selected = null);
    }
  }

  void _nope(int i) {
    s.sfx.play('nope');
    s.sfx.buzz(strong: true);
    shakes[i] = 0.35;
    _kick();
  }

  void _pour(int from, int to) {
    undo.add(_Snap(board.copy(), List.of(hidden)));
    final drink = board.cups[from].last;
    final amount = board.pourAmount(from, to);
    final closed = board.special.keys.toSet();
    final served = board.pour(from, to);
    hint = null;
    if (tutorial) {
      tutorial = false;
      st.setTutorialDone();
    }
    setState(() {
      selected = null;
      pour = _Pour(from, to, drink, amount, served, closed);
    });
    _kick();
  }

  void _landed(_Pour p) {
    // Hidden layers show once they are on top.
    hidden[p.from] = min(hidden[p.from], max(0, board.cups[p.from].length - 1));
    if (p.served.isNotEmpty) {
      st.addServed(p.served.length);
      serveAnim[p.to] = 0;
      s.sfx.play('serve');
      s.sfx.buzz(strong: true);
    }
    for (final i in p.closedBefore) {
      if (board.isOpen(i)) {
        final wasFrozen = level!.special[i]?.frozen ?? true;
        if (wasFrozen) {
          meltAnim[i] = 0;
          s.sfx.play('melt');
        } else {
          unlockAnim[i] = 0;
          s.sfx.play('unlock');
        }
      }
    }
  }

  void _afterPour() {
    if (board.won) {
      won = true;
      Future.delayed(const Duration(milliseconds: 750), _win);
      return;
    }
    var any = false;
    for (var i = 0; i < board.cups.length && !any; i++) {
      for (var j = 0; j < board.cups.length; j++) {
        if (board.pourAmount(i, j) > 0) {
          any = true;
          break;
        }
      }
    }
    if (!any) setState(() => stuck = true);
  }

  Future<void> _win() async {
    if (!mounted) return;
    s.sfx.play('win');
    stars = helpers == 0 ? 3 : (helpers <= 2 ? 2 : 1);
    earned = widget.daily ? Coins.daily : (isHardLevel(widget.levelNumber) ? Coins.hardWin : Coins.win);
    await st.addCoins(earned);
    if (widget.daily) {
      await st.finishDaily(DateTime.now());
    } else {
      streakGift = await st.finishLevel(widget.levelNumber);
    }
    if (mounted) setState(() => showWin = true);
  }

  void _next() {
    s.sfx.play('button');
    if (widget.daily || widget.levelNumber >= levelCount) {
      Navigator.of(context).pop();
      return;
    }
    s.ads.afterWin(widget.levelNumber, () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, _, _) => GameScreen(services: s, levelNumber: widget.levelNumber + 1),
          transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
        ),
      );
    });
  }

  void _double() {
    final ok = s.ads.showReward(() async {
      await st.addCoins(earned);
      if (mounted) {
        s.sfx.play('coin');
        setState(() {
          doubled = true;
          earned *= 2;
        });
      }
    });
    if (!ok) setState(() => _say('No video right now. Try again later.'));
  }

  // ---------------- helpers ----------------

  /// Pays for a helper with coins, or offers a video when coins are short.
  Future<void> _pay(int cost, String what, VoidCallback use) async {
    if (await st.spend(cost)) {
      s.sfx.play('coin', volume: 0.7);
      use();
      return;
    }
    if (!mounted) return;
    s.sfx.play('button');
    final watch = await showDialog<bool>(
      context: context,
      barrierColor: const Color(0x99201008),
      builder: (ctx) => _CoinsDialog(cost: cost, what: what, coins: st.coins, video: s.ads.hasReward),
    );
    if (watch == true) {
      final ok = s.ads.showReward(use);
      if (!ok) setState(() => _say('No video right now. Win levels to earn coins.'));
    }
  }

  void _undo() {
    if (pour != null || won) return;
    if (undo.isEmpty) {
      s.sfx.play('nope');
      setState(() => _say('Nothing to undo yet.'));
      return;
    }
    void doIt() {
      final snap = undo.removeLast();
      setState(() {
        board = snap.board;
        hidden = snap.hidden;
        if (extraUsed && board.cups.length < hidden.length) board.cups.add([]);
        while (hidden.length < board.cups.length) {
          hidden.add(0);
        }
        selected = null;
        stuck = false;
        hint = null;
      });
      s.sfx.play('tap');
    }

    if (freeUndos > 0) {
      freeUndos--;
      doIt();
    } else {
      _pay(Coins.undo, 'an Undo', () {
        helpers++;
        doIt();
      });
    }
  }

  Future<void> _hint() async {
    if (pour != null || won) return;
    final moves = await compute(_hintJob, board.copy());
    if (!mounted) return;
    if (moves == null || moves.isEmpty) {
      s.sfx.play('nope');
      setState(() => _say('No way to finish from here. Tap Undo to go back.'));
      return;
    }
    void show() {
      helpers++;
      setState(() {
        selected = null;
        hint = moves.first;
        hintT = 0;
      });
      _kick();
    }

    if (st.freeHints > 0) {
      st.useFreeHint();
      show();
      return;
    }
    _pay(Coins.hint, 'a Hint', show);
  }

  void _extraCup() {
    if (pour != null || won) return;
    if (extraUsed) {
      s.sfx.play('nope');
      setState(() => _say('You can add one extra cup in each level.'));
      return;
    }
    _pay(Coins.extraCup, 'an extra cup', () {
      helpers++;
      setState(() {
        extraUsed = true;
        board.cups.add([]);
        hidden.add(0);
        for (final u in undo) {
          u.board.cups.add([]);
          u.hidden.add(0);
        }
        stuck = false;
      });
      s.sfx.play('serve', volume: 0.6);
    });
  }

  void _restart() {
    s.sfx.play('button');
    if (!widget.daily && undo.isNotEmpty) st.endStreak();
    setState(_reset);
    _kick();
  }

  // ---------------- layout ----------------

  /// How many cups go in each row: the split that gives the biggest cups.
  List<int> _rowCounts(Size area, int n, int style, double k) {
    var best = <int>[n];
    var bestW = 0.0;
    for (var rows = 1; rows <= 3; rows++) {
      if (rows > n) break;
      final per = (n + rows - 1) ~/ rows;
      final w = _cupWidth(area, rows, per, style, k);
      // Prefer fewer rows unless more rows make the cups clearly bigger.
      if (w > bestW * 1.08) {
        bestW = w;
        final counts = <int>[];
        var left = n;
        for (var r = 0; r < rows; r++) {
          final c = (left + (rows - r) - 1) ~/ (rows - r);
          counts.add(c);
          left -= c;
        }
        best = counts;
      }
    }
    return best;
  }

  double _cupWidth(Size area, int rows, int perRow, int style, double k) {
    final rowH = area.height / rows;
    final aspect = cupAspect(style);
    final gap = area.width / max(perRow, 3);
    return min(min(gap * 0.8, rowH * 0.66 * aspect), 120.0 * k);
  }

  List<Rect> _slots(Size area, int n, int style, double k) {
    final counts = _rowCounts(area, n, style, k);
    final rows = counts.length;
    final rowH = area.height / rows;
    final w = _cupWidth(area, rows, counts.reduce(max), style, k);
    final h = w / cupAspect(style);
    final out = <Rect>[];
    for (var r = 0; r < rows; r++) {
      final count = counts[r];
      final rowGap = area.width / max(count, 3);
      final startX = (area.width - rowGap * count) / 2;
      final base = rowH * (r + 1) - rowH * 0.14;
      for (var c = 0; c < count; c++) {
        final cx = startX + rowGap * (c + 0.5);
        out.add(Rect.fromLTWH(cx - w / 2, base - h, w, h));
      }
    }
    return out;
  }

  // ---------------- drawing ----------------

  List<Layer> _layersFor(int i) {
    final p = pour;
    final cup = board.cups[i];
    var layers = layersOf(cup, hidden[i]);
    if (p == null || p.landed) {
      if (p != null && p.landed) return layers;
      return layers;
    }
    final f = ((p.t - 0.3) / 0.45).clamp(0.0, 1.0);
    if (i == p.from) {
      // Still has the drink that is on its way out.
      final left = p.amount * (1 - f);
      if (left > 0) layers = [...layers, Layer(p.drink, left)];
    } else if (i == p.to) {
      final missing = p.amount * (1 - f);
      final last = layers.removeLast();
      if (last.amount - missing > 0.001) layers.add(Layer(last.drink, last.amount - missing));
    }
    return layers;
  }

  @override
  Widget build(BuildContext context) {
    final k = sizeK(context);
    final world = widget.daily ? worlds[(DateTime.now().day) % worlds.length] : worldFor(widget.levelNumber);
    final style = st.cupData.number;
    return Scaffold(
      backgroundColor: Palette.deep,
      body: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: _Backdrop(world.number)),
          SafeArea(
            child: Column(
              children: [
                _topBar(k, world),
                Expanded(
                  child: level == null ? const Center(child: CircularProgressIndicator(color: Palette.cream)) : LayoutBuilder(builder: (context, c) => _board(Size(c.maxWidth, c.maxHeight), style, k)),
                ),
                _tools(k),
                SizedBox(height: 6 * k),
                BannerSlot(ads: s.ads),
              ],
            ),
          ),
          if (stuck && !won) _stuckCard(),
          if (showWin) _winCard(k),
        ],
      ),
    );
  }

  Widget _topBar(double k, World world) => Padding(
    padding: EdgeInsets.fromLTRB(12 * k, 8 * k, 12 * k, 0),
    child: Row(
      children: [
        Pill(
          key: const Key('back'),
          text: '',
          icon: Icons.home_rounded,
          k: k,
          onTap: () {
            s.sfx.play('button');
            Navigator.of(context).maybePop();
          },
        ),
        SizedBox(width: 8 * k),
        Pill(key: const Key('restart'), text: '', icon: Icons.refresh_rounded, k: k, onTap: _restart),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              children: [
                OutlinedText(widget.daily ? 'Daily Puzzle' : 'Level ${widget.levelNumber}', size: 24 * k, weight: FontWeight.w900),
                if (!widget.daily && isHardLevel(widget.levelNumber))
                  Container(
                    key: const Key('hard_tag'),
                    margin: EdgeInsets.only(top: 2 * k),
                    padding: EdgeInsets.symmetric(horizontal: 10 * k, vertical: 2 * k),
                    decoration: BoxDecoration(color: const Color(0xFFD63B3B), borderRadius: BorderRadius.circular(20 * k)),
                    child: Text('HARD  ·  2x coins', style: TextStyle(color: Colors.white, fontSize: 12 * k, fontWeight: FontWeight.w900)),
                  )
                else
                  OutlinedText(widget.daily ? 'A new puzzle every day' : world.name, size: 13 * k, weight: FontWeight.w700),
              ],
            ),
          ),
        ),
        CoinPill(coins: st.coins, k: k),
      ],
    ),
  );

  Widget _tools(double k) {
    final size = 58.0 * k;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        PictureButton(
          key: const Key('undo'),
          image: 'assets/ui/btn-undo.png',
          size: size,
          label: 'Undo',
          badge: freeUndos > 0 ? '$freeUndos' : null,
          badgeIcon: freeUndos > 0 ? null : _costBadge(Coins.undo, size),
          onTap: _undo,
        ),
        PictureButton(
          key: const Key('hint'),
          image: 'assets/ui/btn-hint.png',
          size: size,
          label: st.freeHints > 0 ? 'Free hint' : 'Hint',
          badge: st.freeHints > 0 ? '${st.freeHints}' : null,
          badgeIcon: st.freeHints > 0 ? null : _costBadge(Coins.hint, size),
          onTap: _hint,
        ),
        PictureButton(
          key: const Key('extra'),
          image: 'assets/ui/btn-add-cup.png',
          size: size,
          label: 'Add cup',
          badgeIcon: extraUsed ? null : _costBadge(Coins.extraCup, size),
          dim: extraUsed,
          onTap: _extraCup,
        ),
      ],
    );
  }

  Widget _costBadge(int cost, double size) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Image.asset('assets/ui/coin.png', width: size * 0.22, height: size * 0.22),
      const SizedBox(width: 2),
      Text(
        '$cost',
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: size * 0.2),
      ),
    ],
  );

  Widget _board(Size area, int style, double k) {
    final n = board.cups.length;
    final slots = _slots(area, n, style, k);
    final rows = _rowCounts(area, n, style, k).length;
    final rowH = area.height / rows;
    final children = <Widget>[
    ];
    for (var r = 0; r < rows; r++) {
      final base = rowH * (r + 1) - rowH * 0.14;
      children.add(
        Positioned(
          left: 4,
          right: 4,
          top: base - 10 * k,
          height: 44 * k,
          child: CustomPaint(painter: _ShelfPainter(k)),
        ),
      );
    }
    final p = pour;
    for (var i = 0; i < n; i++) {
      if (p != null && p.from == i) continue;
      children.add(_cupAt(i, slots[i], style, k, lifted: selected == i));
    }
    if (p != null) children.add(_pouringCup(p, slots, style));
    if (hint != null) {
      children.add(Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _ArrowPainter(slots[hint!.from], slots[hint!.to], hintT)))));
    }
    if (tutorial && tutorialMove != null) children.add(_hand(slots, k));
    if (tip != null) children.add(_tipBox(tip!, k));
    if (toast != null) children.add(_toastBox(toast!, k, toastT));
    return Stack(clipBehavior: Clip.none, children: children);
  }

  Widget _cupAt(int i, Rect r, int style, double k, {bool lifted = false}) {
    final shake = shakes[i] ?? 0;
    final dx = shake > 0 ? sin(shake * 60) * 6 * (shake / 0.35) : 0.0;
    final lift = lifted ? -r.height * 0.16 : 0.0;
    final hintOn = hint != null && (hint!.from == i || hint!.to == i);
    // A cup turns into a finished drink only once the last pour has landed in it.
    final servedCup = board.isServedCup(i) && !(pour != null && pour!.to == i && !pour!.landed);
    final sp = board.special[i] ?? (meltAnim.containsKey(i) || unlockAnim.containsKey(i) ? level!.special[i] : null);
    Widget cup;
    if (servedCup) {
      final t = serveAnim[i];
      final pop = t == null ? 1.0 : Curves.elasticOut.transform(t.clamp(0.0, 1.0));
      cup = Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          Transform.scale(
            scale: 0.85 + 0.15 * pop,
            alignment: Alignment.bottomCenter,
            child: CupView(style: style, layers: layersOf(board.cups[i], 0), width: r.width, seed: i, served: true),
          ),
          if (t != null)
            Positioned.fill(
              child: IgnorePointer(child: CustomPaint(painter: _SparklePainter(t, i))),
            ),
        ],
      );
    } else {
      cup = CupView(style: style, layers: _layersFor(i), width: r.width, seed: i);
    }
    final overlay = <Widget>[];
    if (sp != null) {
      if (sp.frozen) {
        final m = meltAnim[i];
        final left = max(0, sp.needs - board.served.length);
        overlay.add(
          Positioned.fill(
            child: Opacity(
              opacity: m == null ? 0.95 : (1 - m).clamp(0.0, 1.0),
              child: Transform.scale(
                scale: m == null ? 1 : 1 + m * 0.25,
                child: Image.asset('assets/ui/frozen.png', fit: BoxFit.fill),
              ),
            ),
          ),
        );
        if (m == null) {
          overlay.add(
            Center(
              child: Container(
                width: r.width * 0.55,
                height: r.width * 0.55,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFF4AA8E8),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                ),
                child: Text(
                  '$left',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: r.width * 0.3),
                ),
              ),
            ),
          );
        }
      } else {
        final u = unlockAnim[i];
        overlay.add(
          Positioned.fill(
            child: Opacity(
              opacity: u == null ? 1 : (1 - u).clamp(0.0, 1.0),
              child: Transform.translate(
                offset: Offset(0, u == null ? 0 : -u * r.height * 0.5),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset('assets/ui/padlock.png', width: r.width * 0.8),
                    SizedBox(height: r.width * 0.05),
                    Container(
                      padding: EdgeInsets.all(r.width * 0.04),
                      decoration: BoxDecoration(
                        color: Palette.cream,
                        shape: BoxShape.circle,
                        border: Border.all(color: Palette.caramel, width: 2),
                      ),
                      child: Image.asset(drinks[sp.key].image, width: r.width * 0.42, height: r.width * 0.42),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }
    }
    return Positioned(
      key: ValueKey('cup_$i'),
      left: r.left + dx,
      top: r.top - r.height * 0.2,
      width: r.width,
      height: r.height * 1.2,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _tapCup(i),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOut,
            transform: Matrix4.translationValues(0, lift, 0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(r.width * 0.2),
              boxShadow: [
                if (lifted) const BoxShadow(color: Color(0xAAFFE39A), blurRadius: 18, spreadRadius: 2),
                if (hintOn) BoxShadow(color: Palette.gold.withValues(alpha: 0.5 + 0.4 * sin(hintT * 8).abs()), blurRadius: 22, spreadRadius: 4),
              ],
            ),
            child: SizedBox(
              width: r.width,
              height: r.height,
              child: Stack(clipBehavior: Clip.none, fit: StackFit.expand, children: [cup, ...overlay]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _pouringCup(_Pour p, List<Rect> slots, int style) {
    final home = slots[p.from];
    final target = slots[p.to];
    final dir = target.center.dx >= home.center.dx ? 1.0 : -1.0;
    // Stay inside the board, so the cup never covers the top bar.
    final poseC = Offset(target.center.dx - dir * home.width * 0.62, max(target.top - home.height * 0.28, home.height * 0.42));
    final angle = dir * 1.2;
    double e;
    if (p.t < 0.3) {
      e = Curves.easeInOut.transform(p.t / 0.3);
    } else if (p.t < 0.75) {
      e = 1;
    } else {
      e = 1 - Curves.easeInOut.transform(((p.t - 0.75) / 0.25).clamp(0.0, 1.0));
    }
    final c = Offset.lerp(home.center, poseC, e)!;
    final a = angle * e;
    final pouring = p.t >= 0.3 && p.t < 0.75;
    final children = <Widget>[];
    if (pouring) {
      // Mouth of the cup after the turn.
      final m = Offset(dir * home.width * 0.42, -home.height * 0.5);
      final mouth = c + Offset(m.dx * cos(a) - m.dy * sin(a), m.dx * sin(a) + m.dy * cos(a));
      final f = ((p.t - 0.3) / 0.45).clamp(0.0, 1.0);
      final beforeUnits = board.cups[p.to].length - p.amount * (1 - f);
      final surface = Offset(target.center.dx, target.top + surfaceY(style, target.size, beforeUnits));
      children.add(
        Positioned.fill(
          child: IgnorePointer(child: CustomPaint(painter: _StreamPainter(mouth, surface, drinks[p.drink].color, drinks[p.drink].light, home.width * 0.11, f))),
        ),
      );
    }
    children.insert(
      0,
      Positioned(
        left: c.dx - home.width / 2,
        top: c.dy - home.height / 2,
        width: home.width,
        height: home.height,
        child: IgnorePointer(
          child: Transform.rotate(
            angle: a,
            child: CupView(style: style, layers: _layersFor(p.from), width: home.width, seed: p.from, tilt: a),
          ),
        ),
      ),
    );
    return Positioned.fill(
      child: Stack(clipBehavior: Clip.none, children: children),
    );
  }

  Widget _hand(List<Rect> slots, double k) {
    final m = tutorialMove!;
    final from = slots[m.from], to = slots[m.to];
    final phase = (clock % 2.4) / 2.4;
    final target = selected == null ? from : to;
    final bob = sin(phase * pi * 2) * 8;
    return Positioned.fill(
      child: IgnorePointer(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: target.center.dx - 18 * k,
              top: target.bottom - 30 * k + bob,
              child: Icon(
                Icons.touch_app_rounded,
                size: 64 * k,
                color: Colors.white,
                shadows: const [Shadow(color: Color(0xAA000000), blurRadius: 10)],
              ),
            ),
            Positioned(left: 16, right: 16, top: 8, child: Center(child: _bubble(selected == null ? 'Tap this cup to pick it up.' : 'Now tap this cup to pour.', k))),
          ],
        ),
      ),
    );
  }

  Widget _bubble(String text, double k) => Container(
    padding: EdgeInsets.symmetric(horizontal: 16 * k, vertical: 10 * k),
    constraints: BoxConstraints(maxWidth: 360 * k),
    decoration: BoxDecoration(
      color: Palette.cream,
      borderRadius: BorderRadius.circular(18 * k),
      boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 10)],
    ),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 17 * k, fontWeight: FontWeight.w800, color: Palette.deep),
    ),
  );

  Widget _tipBox(String text, double k) => Positioned(
    left: 16,
    right: 16,
    top: 8,
    child: GestureDetector(
      onTap: () => setState(() => tip = null),
      child: Center(child: _bubble('$text\n(Tap to close)', k)),
    ),
  );

  Widget _toastBox(String text, double k, double t) => Positioned(
    left: 16,
    right: 16,
    bottom: 6,
    child: IgnorePointer(
      child: Opacity(
        opacity: t > 2.2 ? ((2.6 - t) / 0.4).clamp(0.0, 1.0) : 1,
        child: Center(child: _bubble(text, k)),
      ),
    ),
  );

  Widget _stuckCard() => CenterCard(
    key: const Key('stuck_card'),
    children: [
      const Icon(Icons.local_cafe_rounded, size: 52, color: Palette.brown),
      const SizedBox(height: 8),
      const Text(
        'No more moves',
        style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Palette.deep),
      ),
      const SizedBox(height: 6),
      const Text(
        'Go back a move, add a cup, or start again.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 16, color: Palette.soft, fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 18),
      BigButton(
        key: const Key('stuck_undo'),
        text: 'Undo',
        icon: Icons.undo_rounded,
        onTap: () {
          setState(() => stuck = false);
          _undo();
        },
      ),
      const SizedBox(height: 10),
      if (!extraUsed) ...[
        BigButton(
          key: const Key('stuck_extra'),
          text: 'Add a cup',
          icon: Icons.add_rounded,
          color: Palette.green,
          onTap: () {
            setState(() => stuck = false);
            _extraCup();
          },
        ),
        const SizedBox(height: 10),
      ],
      BigButton(key: const Key('stuck_restart'), text: 'Start again', icon: Icons.refresh_rounded, color: Palette.brown, onTap: _restart),
    ],
  );

  Widget _winCard(double k) {
    final last = !widget.daily && widget.levelNumber >= levelCount;
    return Stack(
      fit: StackFit.expand,
      children: [
        CenterCard(
          key: const Key('win_card'),
          children: [
            Image.asset('assets/ui/trophy.png', height: 96),
            const SizedBox(height: 4),
            Stars(count: stars, size: 40),
            const SizedBox(height: 8),
            Text(
              widget.daily ? 'Daily puzzle done!' : (last ? 'You finished every level!' : 'Level ${widget.levelNumber} done!'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Palette.deep),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset('assets/ui/coin.png', width: 30, height: 30),
                const SizedBox(width: 6),
                Text(
                  '+$earned coins',
                  key: const Key('earned'),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Palette.brown),
                ),
              ],
            ),
            if (!widget.daily && st.streak >= 2) ...[
              const SizedBox(height: 8),
              Text(
                streakGift ? 'Win streak ${st.streak}! You got a free hint.' : 'Win streak ${st.streak}. Win ${Coins.streakForHint - st.streak % Coins.streakForHint} more for a free hint.',
                key: const Key('streak'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFFD9611E)),
              ),
            ],
            const SizedBox(height: 18),
            BigButton(key: const Key('next'), text: widget.daily || last ? 'Back to the café' : 'Next level', icon: Icons.arrow_forward_rounded, onTap: _next),
            if (!doubled && s.ads.hasReward) ...[
              const SizedBox(height: 10),
              BigButton(key: const Key('double'), text: 'Double coins', icon: Icons.play_circle_fill_rounded, color: Palette.green, onTap: _double),
            ],
          ],
        ),
        IgnorePointer(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 1600),
            builder: (_, t, _) => Opacity(
              opacity: (1 - t * 0.8).clamp(0.0, 1.0),
              child: Align(
                alignment: Alignment(0, -0.6 + t * 0.3),
                child: Transform.scale(
                  scale: 0.6 + t * 0.9,
                  child: Image.asset('assets/ui/confetti.png', width: 420 * k),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CoinsDialog extends StatelessWidget {
  const _CoinsDialog({required this.cost, required this.what, required this.coins, required this.video});
  final int cost, coins;
  final String what;
  final bool video;
  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: Palette.cream,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset('assets/ui/coins-small.png', height: 70),
          const SizedBox(height: 8),
          const Text(
            'Not enough coins',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Palette.deep),
          ),
          const SizedBox(height: 6),
          Text(
            video ? '$what costs $cost coins. You have $coins.\nWatch a short video to get it free.' : '$what costs $cost coins. You have $coins.\nWin levels to earn more coins.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, color: Palette.soft, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          if (video) ...[
            BigButton(key: const Key('watch'), text: 'Watch video', icon: Icons.play_circle_fill_rounded, color: Palette.green, width: 240, onTap: () => Navigator.of(context).pop(true)),
            const SizedBox(height: 8),
          ],
          TextButton(
            key: const Key('not_now'),
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              video ? 'Not now' : 'OK',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Palette.brown),
            ),
          ),
        ],
      ),
    ),
  );
}

class _StreamPainter extends CustomPainter {
  _StreamPainter(this.from, this.to, this.color, this.light, this.width, this.f);
  final Offset from, to;
  final Color color, light;
  final double width, f;
  @override
  void paint(Canvas canvas, Size size) {
    // Thin at the start and end of the pour.
    final w = width * (f < 0.12 ? f / 0.12 : (f > 0.88 ? (1 - f) / 0.12 : 1)).clamp(0.15, 1.0);
    final ctrl = Offset(from.dx + (to.dx - from.dx) * 0.15, from.dy + (to.dy - from.dy) * 0.1);
    final path = Path()
      ..moveTo(from.dx, from.dy)
      ..quadraticBezierTo(ctrl.dx, ctrl.dy, to.dx, to.dy);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = light.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.3
        ..strokeCap = StrokeCap.round,
    );
    // A little splash where it lands.
    final r = Random((f * 20).floor());
    for (var i = 0; i < 4; i++) {
      final o = Offset(to.dx + (r.nextDouble() - 0.5) * width * 2.4, to.dy - r.nextDouble() * width * 1.2);
      canvas.drawCircle(o, width * 0.18, Paint()..color = color.withValues(alpha: 0.8));
    }
  }

  @override
  bool shouldRepaint(covariant _StreamPainter old) => true;
}

class _ArrowPainter extends CustomPainter {
  _ArrowPainter(this.from, this.to, this.t);
  final Rect from, to;
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    final a = Offset(from.center.dx, from.top - 8);
    final b = Offset(to.center.dx, to.top - 8);
    final mid = Offset((a.dx + b.dx) / 2, min(a.dy, b.dy) - 50 - (a.dx - b.dx).abs() * 0.15);
    final path = Path()
      ..moveTo(a.dx, a.dy)
      ..quadraticBezierTo(mid.dx, mid.dy, b.dx, b.dy);
    final pulse = 0.6 + 0.4 * sin(t * 6).abs();
    final paint = Paint()
      ..color = Palette.gold.withValues(alpha: pulse)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0x88000000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 11
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(path, paint);
    // Arrow head pointing down into the target cup.
    final dir = (b - Offset.lerp(mid, b, 0.85)!);
    final ang = atan2(dir.dy, dir.dx);
    final head = Path()
      ..moveTo(b.dx, b.dy + 6)
      ..lineTo(b.dx - 18 * cos(ang - 0.5), b.dy + 6 - 18 * sin(ang - 0.5))
      ..lineTo(b.dx - 18 * cos(ang + 0.5), b.dy + 6 - 18 * sin(ang + 0.5))
      ..close();
    canvas.drawPath(head, Paint()..color = Palette.gold.withValues(alpha: pulse));
  }

  @override
  bool shouldRepaint(covariant _ArrowPainter old) => true;
}

class _SparklePainter extends CustomPainter {
  _SparklePainter(this.t, this.seed);
  final double t;
  final int seed;
  @override
  void paint(Canvas canvas, Size size) {
    final r = Random(seed);
    final c = Offset(size.width / 2, size.height * 0.45);
    const colors = [Palette.gold, Palette.pink, Colors.white, Color(0xFF7FD3FF)];
    for (var i = 0; i < 14; i++) {
      final a = r.nextDouble() * pi * 2;
      final d = size.width * (0.3 + r.nextDouble() * 0.9) * Curves.easeOut.transform(t);
      final p = c + Offset(cos(a) * d, sin(a) * d * 0.9);
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.drawPath(starPath(size.width * 0.07 * (1 - t * 0.6)), Paint()..color = colors[i % colors.length].withValues(alpha: (1 - t).clamp(0.0, 1.0)));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _SparklePainter old) => true;
}

/// A wooden café shelf with a soft shadow under it.
class _ShelfPainter extends CustomPainter {
  _ShelfPainter(this.k);
  final double k;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final topY = 6 * k, faceY = 15 * k, faceB = 27 * k;
    canvas.drawRect(
      Rect.fromLTRB(6, faceB, w - 6, size.height),
      Paint()
        ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x66000000), Color(0x00000000)])
            .createShader(Rect.fromLTRB(0, faceB, w, size.height)),
    );
    final topFace = Path()
      ..moveTo(10 * k, topY)
      ..lineTo(w - 10 * k, topY)
      ..lineTo(w, faceY)
      ..lineTo(0, faceY)
      ..close();
    canvas.drawPath(
      topFace,
      Paint()
        ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFE2B57E), Color(0xFFC9935A)])
            .createShader(Rect.fromLTRB(0, topY, w, faceY)),
    );
    final face = RRect.fromRectAndCorners(Rect.fromLTRB(0, faceY, w, faceB), bottomLeft: Radius.circular(4 * k), bottomRight: Radius.circular(4 * k));
    canvas.drawRRect(
      face,
      Paint()
        ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFA8693A), Color(0xFF7B4724)])
            .createShader(face.outerRect),
    );
    // Wood grain.
    final grain = Paint()
      ..color = const Color(0x22000000)
      ..strokeWidth = 1;
    for (var x = 30.0; x < w; x += 57) {
      canvas.drawLine(Offset(x, faceY + 3 * k), Offset(x + 40, faceY + 4 * k), grain);
      canvas.drawLine(Offset(x + 18, faceB - 4 * k), Offset(x + 70, faceB - 5 * k), grain);
    }
    canvas.drawLine(Offset(0, faceY), Offset(w, faceY), Paint()
      ..color = const Color(0x55FFF1D6)
      ..strokeWidth = 1.2);
  }

  @override
  bool shouldRepaint(covariant _ShelfPainter old) => old.k != k;
}

/// The game's background: a clean, warm café glow with soft lights, in each world's colours.
class _Backdrop extends CustomPainter {
  _Backdrop(this.world);
  final int world;

  // Top, middle and bottom colours, and the colour of the soft lights.
  static const _palettes = <int, List<Color>>{
    1: [Color(0xFF3A2216), Color(0xFF8A5A36), Color(0xFF2A170D), Color(0xFFFFD79A)],
    2: [Color(0xFF16332A), Color(0xFF4F7F4A), Color(0xFF0F2219), Color(0xFFE6F7B0)],
    3: [Color(0xFF3A1B33), Color(0xFF8A4E6F), Color(0xFF26101F), Color(0xFFFFC7DD)],
    4: [Color(0xFF0E3A4A), Color(0xFF3F8FA0), Color(0xFF0A2632), Color(0xFFFFF1B8)],
    5: [Color(0xFF141533), Color(0xFF3D3070), Color(0xFF0B0B1E), Color(0xFFFFD38A)],
    6: [Color(0xFF1A2C45), Color(0xFF5E7FA8), Color(0xFF101C2E), Color(0xFFE8F4FF)],
    7: [Color(0xFF1E3A1E), Color(0xFF6A8F4A), Color(0xFF122412), Color(0xFFFFF3B0)],
    8: [Color(0xFF24140B), Color(0xFF6B4026), Color(0xFF150A05), Color(0xFFFFB866)],
    9: [Color(0xFF3F1C2E), Color(0xFFB0607E), Color(0xFF2A111E), Color(0xFFFFE0EC)],
    10: [Color(0xFF3F1F0E), Color(0xFFC0682E), Color(0xFF2A1207), Color(0xFFFFE6A8)],
  };

  @override
  void paint(Canvas canvas, Size size) {
    final c = _palettes[world] ?? _palettes[1]!;
    final all = Offset.zero & size;
    canvas.drawRect(
      all,
      Paint()
        ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [c[0], c[1], c[2]], stops: const [0, 0.5, 1]).createShader(all),
    );
    // A warm glow behind the cups.
    canvas.drawRect(
      all,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.15),
          radius: 0.75,
          colors: [c[3].withValues(alpha: 0.28), c[3].withValues(alpha: 0.0)],
        ).createShader(all),
    );
    // Soft out-of-focus café lights.
    final r = Random(world * 97 + 11);
    for (var k = 0; k < 18; k++) {
      final rad = size.shortestSide * (0.03 + r.nextDouble() * 0.07);
      final pos = Offset(size.width * r.nextDouble(), size.height * (0.04 + r.nextDouble() * 0.92));
      canvas.drawCircle(
        pos,
        rad,
        Paint()
          ..color = c[3].withValues(alpha: 0.05 + r.nextDouble() * 0.1)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, rad * 0.35),
      );
    }
    // Darker edges, like a photo.
    canvas.drawRect(
      all,
      Paint()
        ..shader = RadialGradient(
          radius: 1.05,
          colors: [Colors.black.withValues(alpha: 0), Colors.black.withValues(alpha: 0.38)],
          stops: const [0.6, 1],
        ).createShader(all),
    );
  }

  @override
  bool shouldRepaint(covariant _Backdrop old) => old.world != world;
}
