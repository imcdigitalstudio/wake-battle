import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'ads.dart';
import 'art.dart';
import 'catalog.dart';
import 'logic.dart';
import 'services.dart';
import 'shop_screen.dart';
import 'widgets.dart';

/// Where things sit on this screen.
class Geo {
  Geo(Size size, double bottomPad, Layout layout, Art art) {
    final w = size.width, h = size.height;
    trayW = min(w * 0.94, 520.0);
    trayH = trayW * art.trayH / art.trayW;
    trayRect = Rect.fromLTWH((w - trayW) / 2, h - bottomPad - trayH, trayW, trayH);
    // fit the width, but shrink on short screens so the tray never covers the fruit drawers
    s = min(w / layout.w, (trayRect.top + 6) / (0.665 * layout.h));
    ox = (w - layout.w * s) / 2;
    oy = 0;
    picW = layout.w * s;
    picH = layout.h * s;
  }
  late final double trayW, trayH, s, ox, oy, picW, picH;
  late final Rect trayRect;

  Offset spot(SlotSpot p) => Offset(ox + p.x * picW, oy + p.y * picH);
  double spotPpm(SlotSpot p, ZoneSpec z) => p.ppm * s * z.scale;
  Offset cell(TrayCell c) => Offset(trayRect.left + c.x * trayW, trayRect.top + c.y * trayH);
  double cellPpm(TrayCell c, String key) {
    final fit = min(c.cell * 0.8 / (foodWidth[key] ?? 0.08), 0.17 / (foodHeight[key] ?? 0.1)).clamp(0.5, 1.5);
    return c.ppm * (trayW / 1200) * fit;
  }
}

class Flight {
  Flight(this.key, this.from, this.fromPpm, this.to, this.toPpm, this.start, {this.zone, this.slot, this.cell, this.pitch = 45});
  final String key;
  final Offset from, to;
  final double fromPpm, toPpm, start, pitch;
  final int? zone, slot, cell;
  static const dur = 0.32;
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.services, required this.level});
  final Services services;
  final int level;
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with SingleTickerProviderStateMixin {
  Services get s => widget.services;
  Art? art;
  Level? lv;
  late final Ticker _ticker;
  double now = 0;
  final watch = Stopwatch();

  // tray: which queue food sits in each cell
  final tray = <int?>[];
  final trayIn = <int, double>{};
  int nextQ = 0;
  int placed = 0;

  // dragging
  int? dragCell;
  Offset dragPos = Offset.zero;
  Offset downPos = Offset.zero;
  double downTime = 0;
  bool moved = false;

  final flights = <Flight>[];
  final pending = <(int, int)>{};
  final landed = <(int, int), double>{};
  final zoneDoneAt = <int, double>{};
  final wrongAt = <int, double>{};
  double lastPlace = -9;
  int combo = 0;

  bool over = false;
  int starCount = 0;
  int earned = 0;
  bool doubled = false;
  Geo? geo;
  final zoneRects = <int, Rect>{};

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((d) {
      now = d.inMicroseconds / 1e6;
      _tick();
      if (mounted) setState(() {});
    })..start();
    _load();
  }

  Future<void> _load() async {
    final a = await Art.load();
    await a.loadTheme(themeById(s.state.theme).id);
    if (!mounted) return;
    setState(() {
      art = a;
      lv = buildLevel(a.layout, widget.level);
      tray
        ..clear()
        ..addAll(List<int?>.filled(a.cells.length, null));
      for (var i = 0; i < tray.length && nextQ < lv!.queue.length; i++) {
        tray[i] = nextQ++;
        trayIn[i] = now + i * 0.05;
      }
      watch.start();
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  // --- for the phone test ---
  bool get busy => flights.isNotEmpty || lv == null || over;
  List<Offset> get trayCenters => [
    for (var i = 0; i < tray.length; i++)
      if (tray[i] != null && geo != null) geo!.cell(art!.cells[i]) + Offset(0, -geo!.trayH * 0.12) else const Offset(-1, -1),
  ];

  // --- moves ---

  void _tick() {
    if (flights.isEmpty) return;
    final done = flights.where((f) => now - f.start >= Flight.dur).toList();
    for (final f in done) {
      flights.remove(f);
      if (f.cell != null) {
        tray[f.cell!] = _lifted.remove(f.cell!);
        continue;
      }
      final z = f.zone!, sl = f.slot!;
      pending.remove((z, sl));
      landed[(z, sl)] = now;
      final cls = art!.layout.zones[z].cls;
      s.sfx.play(switch (cls) {
        'can' => 'place_can',
        'bottle' => 'place_glass',
        'fruit' || 'lemon' => 'place_fruit',
        _ => 'place_soft',
      }, volume: 0.9);
      s.sfx.buzz();
      if (lv!.nextFree(z) == null && !flights.any((g) => g.zone == z)) {
        zoneDoneAt[z] = now;
        s.sfx.play('combo', volume: 0.7);
      }
    }
    if (lv!.done && flights.isEmpty && !over) _win();
  }

  final _lifted = <int, int?>{};

  void _place(int cell, Offset from, double fromPpm) {
    final l = lv!, g = geo!, a = art!;
    final qi = tray[cell] ?? _lifted[cell];
    if (qi == null) return;
    final key = l.queue[qi];
    final z = l.zoneFor(key);
    if (z == null) {
      if (_lifted.containsKey(cell)) tray[cell] = _lifted.remove(cell);
      return;
    }
    final sl = l.nextFree(z)!;
    l.filled[z][sl] = true;
    pending.add((z, sl));
    final zs = a.layout.zones[z];
    final spot = zs.slots[sl];
    flights.add(Flight(key, from, fromPpm, g.spot(spot), g.spotPpm(spot, zs), now, zone: z, slot: sl, pitch: spot.pitch));
    tray[cell] = null;
    _lifted.remove(cell);
    placed++;
    combo = now - lastPlace < 1.3 ? combo + 1 : 0;
    lastPlace = now;
    s.sfx.play('drop', volume: 0.6);
    if (nextQ < l.queue.length) {
      tray[cell] = nextQ++;
      trayIn[cell] = now + 0.15;
    }
  }

  void _returnToTray(int cell, Offset from, double fromPpm) {
    final g = geo!, a = art!;
    final key = lv!.queue[_lifted[cell]!];
    flights.add(Flight(key, from, fromPpm, g.cell(a.cells[cell]), g.cellPpm(a.cells[cell], key), now, cell: cell));
  }

  int? _cellAt(Offset p) {
    final g = geo!, a = art!;
    var best = -1;
    var bestD = double.infinity;
    for (var i = 0; i < tray.length; i++) {
      if (tray[i] == null) continue;
      final c = g.cell(a.cells[i]) + Offset(0, -g.trayH * 0.12);
      final d = (c - p).distance;
      if (d < bestD) {
        bestD = d;
        best = i;
      }
    }
    return best >= 0 && bestD < g.trayW * 0.12 ? best : null;
  }

  void _down(PointerDownEvent e) {
    if (over || lv == null || dragCell != null) return;
    final c = _cellAt(e.localPosition);
    if (c == null) return;
    dragCell = c;
    _lifted[c] = tray[c];
    tray[c] = null;
    dragPos = e.localPosition;
    downPos = e.localPosition;
    downTime = now;
    moved = false;
    s.sfx.play('pick', volume: 0.7);
  }

  void _move(PointerMoveEvent e) {
    if (dragCell == null) return;
    dragPos = e.localPosition;
    if ((dragPos - downPos).distance > 12) moved = true;
  }

  void _up(PointerEvent e) {
    final c = dragCell;
    if (c == null) return;
    dragCell = null;
    final g = geo!, a = art!;
    final key = lv!.queue[_lifted[c]!];
    final ppm = g.cellPpm(a.cells[c], key) * 1.15;
    final drawPos = dragPos + const Offset(0, -46);
    if (!moved) {
      // a tap: the food flies to its spot by itself
      _place(c, g.cell(a.cells[c]), g.cellPpm(a.cells[c], key));
      return;
    }
    // dropped: which shelf area is under the food?
    int? hit;
    int? wrong;
    var bestD = double.infinity;
    for (final z in lv!.active) {
      final r = zoneRects[z];
      if (r == null || !r.inflate(14).contains(drawPos)) continue;
      final d = (r.center - drawPos).distance;
      if (lv!.needs(z, key)) {
        if (d < bestD) {
          bestD = d;
          hit = z;
        }
      } else if (lv!.nextFree(z) != null) {
        wrong = z;
      }
    }
    if (hit != null) {
      _place(c, drawPos, ppm);
    } else {
      if (wrong != null) {
        wrongAt[wrong] = now;
        s.sfx.play('nope');
        s.sfx.buzz(strong: true);
      }
      _returnToTray(c, drawPos, ppm);
    }
  }

  void _magic() async {
    if (over || lv == null) return;
    if (!await s.state.spend(Coins.hint)) {
      if (mounted) openShop(context, s);
      return;
    }
    s.sfx.play('coin');
    var n = 0;
    for (var i = 0; i < tray.length && n < 3; i++) {
      if (tray[i] == null) continue;
      _place(i, geo!.cell(art!.cells[i]), geo!.cellPpm(art!.cells[i], lv!.queue[tray[i]!]));
      n++;
    }
  }

  Future<void> _win() async {
    over = true;
    watch.stop();
    starCount = lv!.stars(watch.elapsedMilliseconds / 1000);
    earned = Coins.win + starCount * 10;
    await s.state.addCoins(earned);
    await s.state.finishLevel(widget.level, starCount);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    s.sfx.play('win');
    setState(() {});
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
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No video right now. Please try again soon.')));
    }
  }

  // --- drawing ---

  void _layout(Size size, double bottomPad) {
    final a = art!;
    final g = Geo(size, bottomPad, a.layout, a);
    geo = g;
    zoneRects.clear();
    for (final z in lv!.active) {
      final zs = a.layout.zones[z];
      Rect? r;
      for (final p in zs.slots) {
        final sp = a.sprite(lv!.food[z], p.pitch);
        final ds = sp.image.width * g.spotPpm(p, zs) / a.ppm;
        final o = g.spot(p);
        final rr = Rect.fromLTWH(o.dx - sp.ax * ds, o.dy - sp.ay * ds, ds, ds);
        r = r == null ? rr : r.expandToInclude(rr);
      }
      if (r != null) zoneRects[z] = r;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = themeById(s.state.theme);
    final mq = MediaQuery.of(context);
    final showBanner = !s.state.noAds;
    final bottomPad = mq.padding.bottom + (showBanner ? 54 : 0) + 8;
    final ready = art != null && lv != null && art!.backs.containsKey(theme.id);
    return Scaffold(
      backgroundColor: theme.wall,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (ready)
            LayoutBuilder(builder: (c, box) {
              _layout(box.biggest, bottomPad);
              return Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: _down,
                onPointerMove: _move,
                onPointerUp: _up,
                onPointerCancel: _up,
                child: CustomPaint(
                  size: box.biggest,
                  painter: _FridgePainter(this, theme.id),
                ),
              );
            })
          else
            const Center(child: CircularProgressIndicator(color: Colors.white)),
          SafeArea(child: _hud()),
          if (showBanner) Positioned(left: 0, right: 0, bottom: 0, child: SafeArea(top: false, child: BannerSlot(ads: s.ads))),
          if (over && starCount > 0) Positioned.fill(child: _winPanel()),
        ],
      ),
    );
  }

  Widget _hud() {
    final total = lv?.total ?? 1;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
      child: Column(
        children: [
          Row(
            children: [
              RoundIconButton(key: const ValueKey('home'), icon: Icons.home_rounded, onTap: () => Navigator.pop(context), color: const Color(0xFF6E86A6), size: 42),
              const Spacer(),
              OutlinedText('Level ${widget.level}', size: 26),
              const Spacer(),
              ListenableBuilder(listenable: s.state, builder: (_, _) => CoinPill(coins: s.state.coins, onTap: () => openShop(context, s))),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: 220,
            child: Container(
              height: 16,
              decoration: BoxDecoration(color: const Color(0x55FFFFFF), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white, width: 2)),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: (placed / total).clamp(0.02, 1.0),
                  child: Container(decoration: BoxDecoration(color: Palette.green, borderRadius: BorderRadius.circular(8))),
                ),
              ),
            ),
          ),
          const Spacer(),
          if (geo != null && !over)
            Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(context).size.height - geo!.trayRect.top - MediaQuery.of(context).padding.bottom + 6),
              child: Row(
                children: [
                  if (widget.level <= 2)
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(color: const Color(0xCC10233F), borderRadius: BorderRadius.circular(14)),
                        child: const Text('Drag each food to its faded spot, or tap it', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
                      ),
                    )
                  else
                    const Spacer(),
                  const SizedBox(width: 8),
                  _magicButton(),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _magicButton() => GestureDetector(
    key: const ValueKey('magic'),
    onTap: _magic,
    child: Container(
      padding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
      decoration: BoxDecoration(color: Palette.purple, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white, width: 2.5)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.auto_awesome, color: Colors.white, size: 22),
          const SizedBox(width: 4),
          const OutlinedText('x3', size: 16),
          const SizedBox(width: 6),
          Image.asset('assets/items/coin.png', width: 18),
          const SizedBox(width: 2),
          const OutlinedText('${Coins.hint}', size: 14, color: Palette.gold),
        ],
      ),
    ),
  );

  Widget _winPanel() {
    return Container(
      color: const Color(0x88102340),
      child: Panel(
        title: 'Fridge full!',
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

class _FridgePainter extends CustomPainter {
  _FridgePainter(this.g, this.theme);
  final _GameScreenState g;
  final String theme;

  void _food(Canvas c, SpriteInfo sp, Offset base, double ppm, {double opacity = 1, double bump = 1}) {
    final a = g.art!;
    final ds = sp.image.width * ppm / a.ppm * bump;
    final dst = Rect.fromLTWH(base.dx - sp.ax * ds, base.dy - sp.ay * ds - (bump - 1) * ds * 0.0, ds, ds);
    final p = Paint()
      ..filterQuality = FilterQuality.medium
      ..isAntiAlias = true;
    if (opacity < 1) p.color = Color.fromRGBO(255, 255, 255, opacity);
    c.drawImageRect(sp.image, Rect.fromLTWH(0, 0, sp.image.width.toDouble(), sp.image.height.toDouble()), dst, p);
  }

  @override
  void paint(Canvas c, Size size) {
    final a = g.art!, l = g.lv!, geo = g.geo!, now = g.now;
    final back = a.backs[theme]!, front = a.fronts[theme]!;
    final picRect = Rect.fromLTWH(geo.ox, geo.oy, geo.picW, geo.picH);
    final hq = Paint()..filterQuality = FilterQuality.medium;
    c.drawImageRect(back, Rect.fromLTWH(0, 0, back.width.toDouble(), back.height.toDouble()), picRect, hq);

    // foods and faded spots, far ones first
    final dragKey = g.dragCell != null ? l.queue[g._lifted[g.dragCell!]!] : null;
    final pulse = 0.5 + 0.5 * sin(now * 6);
    final items = <(double, void Function())>[];
    for (var z = 0; z < a.layout.zones.length; z++) {
      final zs = a.layout.zones[z];
      final key = l.food[z];
      final wrong = g.wrongAt[z];
      for (var i = 0; i < zs.slots.length; i++) {
        final p = zs.slots[i];
        final o = geo.spot(p);
        if (o.dx < -60 || o.dx > size.width + 60) continue;
        final ppm = geo.spotPpm(p, zs);
        final sp = a.sprite(key, p.pitch);
        if (g.pending.contains((z, i))) continue;
        if (l.filled[z][i]) {
          final t = g.landed[(z, i)];
          var bump = 1.0;
          if (t != null && now - t < 0.35) bump = 1 + 0.12 * sin((now - t) / 0.35 * pi) ;
          items.add((p.d, () => _food(c, sp, o, ppm, bump: bump)));
        } else {
          var op = 0.32;
          if (dragKey == key) op = 0.4 + 0.35 * pulse;
          if (wrong != null && now - wrong < 0.4) op = 0.15;
          items.add((p.d, () => _food(c, sp, o, ppm, opacity: op)));
        }
      }
    }
    items.sort((x, y) => y.$1.compareTo(x.$1));
    for (final it in items) {
      it.$2();
    }
    c.drawImageRect(front, Rect.fromLTWH(0, 0, front.width.toDouble(), front.height.toDouble()), picRect, hq);

    // a shine ring when a shelf area is full
    for (final e in g.zoneDoneAt.entries) {
      final t = now - e.value;
      if (t > 0.8) continue;
      final r = g.zoneRects[e.key];
      if (r == null) continue;
      final k = t / 0.8;
      final rr = RRect.fromRectAndRadius(r.inflate(6 + 16 * k), const Radius.circular(18));
      c.drawRRect(rr, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5 * (1 - k)
        ..color = Color.fromRGBO(255, 255, 255, 1 - k));
      final rnd = Random(e.key);
      for (var i = 0; i < 10; i++) {
        final ang = rnd.nextDouble() * pi * 2;
        final dist = 20 + 70 * k * (0.6 + rnd.nextDouble());
        final pt = r.center + Offset(cos(ang), sin(ang)) * dist;
        _star(c, pt, 7 * (1 - k) + 2, const [Color(0xFFFFE066), Color(0xFFFFFFFF), Color(0xFF7CE0A8)][i % 3].withValues(alpha: 1 - k));
      }
    }

    // the tray and what is on it
    final tr = geo.trayRect;
    c.drawImageRect(a.tray, Rect.fromLTWH(0, 0, a.tray.width.toDouble(), a.tray.height.toDouble()), tr, hq);
    final order = List.generate(g.tray.length, (i) => i)..sort((x, y) => a.cells[x].y.compareTo(a.cells[y].y));
    for (final i in order) {
      final qi = g.tray[i];
      if (qi == null) continue;
      final key = l.queue[qi];
      final cell = a.cells[i];
      final tin = g.trayIn[i] ?? -9;
      var k = ((now - tin) / 0.25).clamp(0.0, 1.0);
      if (now < tin) k = 0;
      if (k <= 0) continue;
      final bump = k < 1 ? 0.6 + 0.4 * Curves.easeOutBack.transform(k) : 1.0;
      _food(c, a.traySprite(key), geo.cell(cell), geo.cellPpm(cell, key), bump: bump);
    }

    // flying foods
    for (final f in g.flights) {
      final k = Curves.easeInOutCubic.transform(((now - f.start) / Flight.dur).clamp(0.0, 1.0));
      final pos = Offset.lerp(f.from, f.to, k)! + Offset(0, -sin(k * pi) * 60);
      final ppm = f.fromPpm + (f.toPpm - f.fromPpm) * k;
      final sp = f.cell != null ? a.traySprite(f.key) : (k < 0.5 ? a.traySprite(f.key) : a.sprite(f.key, f.pitch));
      _food(c, sp, pos, ppm);
    }

    // the food under the finger
    if (g.dragCell != null) {
      final key = dragKey!;
      final cell = a.cells[g.dragCell!];
      _food(c, a.traySprite(key), g.dragPos + const Offset(0, -46), geo.cellPpm(cell, key) * 1.15);
    }
  }

  void _star(Canvas c, Offset o, double r, Color col) {
    final path = ui.Path();
    for (var i = 0; i < 10; i++) {
      final rr = i.isEven ? r : r * 0.45;
      final ang = -pi / 2 + i * pi / 5;
      final pt = o + Offset(cos(ang), sin(ang)) * rr;
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    path.close();
    c.drawPath(path, Paint()..color = col);
  }

  @override
  bool shouldRepaint(covariant _FridgePainter old) => true;
}

/// Opens the shop from anywhere.
void openShop(BuildContext context, Services s, {bool themes = false}) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => ShopScreen(services: s, startOnThemes: themes)));
}
