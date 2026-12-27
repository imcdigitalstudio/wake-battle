import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../app_state.dart';
import '../barcode.dart';
import '../halal/analyzer.dart';
import '../halal/food_db.dart';
import '../models.dart';
import '../theme.dart';
import 'describe_screen.dart';
import 'meal_screen.dart';

/// Point the camera at a barcode on packaged food.
class BarcodeScreen extends StatefulWidget {
  const BarcodeScreen({super.key});

  @override
  State<BarcodeScreen> createState() => _BarcodeScreenState();
}

class _BarcodeScreenState extends State<BarcodeScreen> with SingleTickerProviderStateMixin {
  MobileScannerController? _cam;
  late final AnimationController _line = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat(reverse: true);
  bool _busy = false;
  String? _error;
  Timer? _demoTimer;

  @override
  void initState() {
    super.initState();
    if (AppState.demo) {
      _demoTimer = Timer(const Duration(milliseconds: 1600), () => _show(demoPack()));
    } else {
      _cam = MobileScannerController(
        formats: const [BarcodeFormat.ean13, BarcodeFormat.ean8, BarcodeFormat.upcA, BarcodeFormat.upcE],
        detectionSpeed: DetectionSpeed.noDuplicates,
      );
    }
  }

  @override
  void dispose() {
    _demoTimer?.cancel();
    _line.dispose();
    _cam?.dispose();
    super.dispose();
  }

  static Packaged demoPack() => Packaged(
    product: Product(
      name: 'Protein Granola Bar',
      brand: 'Trail Oats',
      barcode: '0000000000024',
      ingredients: 'Whole grain oats, soy protein isolate, honey, almonds, chicory root fiber, dark chocolate chips (sugar, cocoa butter), sea salt',
      source: 'demo',
    ),
    kcal100: 400,
    protein100: 20,
    carbs100: 50,
    fat100: 13,
    servingGrams: 45,
    servingText: '1 bar (45 g)',
  );

  Future<void> _found(String code) async {
    if (_busy || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final app = AppScope.of(context);
    try {
      final p = await app.barcodes.lookup(code);
      if (!mounted) return;
      if (p == null || !p.hasNutrition) {
        setState(() => _busy = false);
        await _notFound();
        return;
      }
      await _cam?.stop();
      await _show(p);
    } on FoodDbOffline {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'No internet. Connect and try again.';
      });
    }
  }

  Future<void> _show(Packaged p) async {
    if (!mounted) return;
    final app = AppScope.of(context);
    final grams = await showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      backgroundColor: SP.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _ServingSheet(pack: p),
    );
    if (!mounted) return;
    if (grams == null) {
      if (AppState.demo) Navigator.of(context).pop();
      await _cam?.start();
      setState(() => _busy = false);
      return;
    }
    final item = p.item(grams);
    final meal = Meal(
      id: app.newId(),
      at: app.timeForNewMeal(),
      title: p.product.name,
      items: [item],
      source: MealSource.barcode,
      halal: app.store.halalCheck ? p.halalCode() : '',
      note: 'From Open Food Facts, a free food database.',
    );
    await MealScreen.open(context, meal, isNew: true, replace: true);
  }

  Future<void> _notFound() async {
    final describe = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (c) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 34),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Not in the database yet', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            const Text('Type the food name and amount, and we will count it.', style: TextStyle(fontSize: 15.5, color: SP.muted, height: 1.4)),
            const SizedBox(height: 22),
            BigButton(label: 'Describe it', icon: Icons.edit_note_rounded, onTap: () => Navigator.pop(c, true)),
            const SizedBox(height: 10),
            Center(child: TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Scan another'))),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (describe == true) {
      await Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const DescribeScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_cam != null)
            MobileScanner(
              controller: _cam,
              onDetect: (c) {
                final v = c.barcodes.isEmpty ? null : c.barcodes.first.rawValue;
                if (v != null) _found(v);
              },
              errorBuilder: (context, e) => const Center(
                child: Padding(
                  padding: EdgeInsets.all(30),
                  child: Text('Spoonly needs the camera to read barcodes. Turn it on in Settings > Spoonly > Camera.',
                      textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 16)),
                ),
              ),
            )
          else
            Container(
              color: const Color(0xFF26262C),
              alignment: Alignment.center,
              child: Transform.rotate(angle: -0.05, child: const _DemoBar()),
            ),
          Center(
            child: SizedBox(
              width: 280,
              height: 170,
              child: Stack(
                children: [
                  Container(decoration: BoxDecoration(border: Border.all(color: Colors.white, width: 3), borderRadius: BorderRadius.circular(22))),
                  AnimatedBuilder(
                    animation: _line,
                    builder: (context, _) => Align(
                      alignment: Alignment(0, -0.85 + 1.7 * _line.value),
                      child: Container(height: 3, margin: const EdgeInsets.symmetric(horizontal: 14), color: SP.orange),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded, color: Colors.white, size: 30)),
                  ],
                ),
                const Spacer(),
                Container(
                  margin: const EdgeInsets.all(22),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(18)),
                  child: Text(
                    _error ?? (_busy ? 'Looking it up…' : 'Point at the barcode on the pack'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DemoBar extends StatelessWidget {
  const _DemoBar();

  @override
  Widget build(BuildContext context) => Container(
    width: 300,
    height: 190,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [Color(0xFF8E5A3C), Color(0xFF6B3F27)]),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        const Expanded(
          child: Text('TRAIL OATS\nProtein\nGranola Bar', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900, height: 1.1)),
        ),
        Container(
          width: 96,
          height: 70,
          color: Colors.white,
          padding: const EdgeInsets.all(6),
          child: Row(
            children: [for (var i = 0; i < 22; i++) Expanded(child: Container(color: i % 3 == 0 ? Colors.white : Colors.black))],
          ),
        ),
      ],
    ),
  );
}

/// How much of the pack: servings or grams.
class _ServingSheet extends StatefulWidget {
  const _ServingSheet({required this.pack});
  final Packaged pack;

  @override
  State<_ServingSheet> createState() => _ServingSheetState();
}

class _ServingSheetState extends State<_ServingSheet> {
  late final double _unit = widget.pack.servingGrams ?? 100;
  double _n = 1;

  @override
  Widget build(BuildContext context) {
    final p = widget.pack;
    final app = AppScope.of(context);
    final grams = _unit * _n;
    final it = p.item(grams);
    final halal = app.store.halalCheck ? p.halalCode() : '';
    final label = p.servingGrams != null ? (p.servingText.isNotEmpty ? p.servingText : '${_unit.round()} g') : '100 g';
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(p.product.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          if (p.product.brand.isNotEmpty) Text(p.product.brand, style: const TextStyle(color: SP.muted, fontWeight: FontWeight.w700)),
          if (halal.isNotEmpty) ...[
            const SizedBox(height: 8),
            _HalalLine(code: halal, product: p.product),
          ],
          const SizedBox(height: 16),
          Text('${it.kcal.round()} kcal', key: const Key('serving_kcal'), style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900)),
          Text('P ${it.protein.round()}g · C ${it.carbs.round()}g · F ${it.fat.round()}g', style: const TextStyle(color: SP.muted, fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text('${_n == _n.roundToDouble() ? _n.toInt() : _n} x $label',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              ),
              IconButton.filledTonal(onPressed: _n > 0.5 ? () => setState(() => _n -= 0.5) : null, icon: const Icon(Icons.remove_rounded)),
              const SizedBox(width: 6),
              IconButton.filledTonal(key: const Key('serving_plus'), onPressed: () => setState(() => _n += 0.5), icon: const Icon(Icons.add_rounded)),
            ],
          ),
          const SizedBox(height: 16),
          BigButton(key: const Key('serving_done'), label: 'Next', onTap: () => Navigator.pop(context, grams)),
        ],
      ),
    );
  }
}

class _HalalLine extends StatelessWidget {
  const _HalalLine({required this.code, required this.product});
  final String code;
  final Product product;

  @override
  Widget build(BuildContext context) {
    final r = Analyzer.check(product);
    final why = r.hits.take(2).map((h) => h.rule.name).join(', ');
    final (text, color) = switch (code) {
      'mark' => ('Halal mark found', SP.green),
      'ok' => ('No haram ingredients found', SP.green),
      'doubtful' => ('Halal: doubtful${why.isEmpty ? '' : ' ($why)'}', SP.amber),
      'no' => ('Not halal${why.isEmpty ? '' : ' ($why)'}', SP.red),
      _ => ('', SP.muted),
    };
    return Row(
      children: [
        Icon(code == 'ok' || code == 'mark' ? Icons.verified_rounded : Icons.error_rounded, color: color, size: 20),
        const SizedBox(width: 6),
        Expanded(child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w800))),
      ],
    );
  }
}
