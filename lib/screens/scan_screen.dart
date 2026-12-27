import 'dart:async';

import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:material_ui/material_ui.dart';

import '../analyzer.dart';
import '../app_state.dart';
import '../demo.dart';
import '../food_db.dart';
import '../theme.dart';
import 'photo_screen.dart';
import 'widgets.dart';

/// Point the camera at a barcode. We look it up and show the check.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key, this.demoBarcode});

  /// For the tour and store pictures: pretend this barcode was seen.
  final String? demoBarcode;

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> with SingleTickerProviderStateMixin {
  MobileScannerController? _cam;
  late final AnimationController _line = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))
    ..repeat(reverse: true);
  bool _busy = false;
  String? _error;
  Timer? _demoTimer;

  static const _demoCode = String.fromEnvironment('DEMO_BARCODE', defaultValue: '0000000000017');

  bool get _demo => AppState.demo || widget.demoBarcode != null;

  @override
  void initState() {
    super.initState();
    if (_demo) {
      _demoTimer = Timer(const Duration(milliseconds: 1800), () => _found(widget.demoBarcode ?? _demoCode));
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

  Future<void> _found(String code) async {
    if (_busy || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final app = AppScope.of(context);
    try {
      final p = demoByBarcode(code) ?? await app.db.lookup(code);
      if (!mounted) return;
      if (p == null) {
        setState(() => _busy = false);
        await _notFound(code);
        return;
      }
      await _cam?.stop();
      if (!mounted) return;
      await app.showResult(context, p, replace: true);
    } on FoodDbOffline {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'No internet. Connect and try again, or take a photo of the ingredients.';
      });
    }
  }

  Future<void> _notFound(String code) async {
    final photo = await showModalBottomSheet<bool>(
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
            Text('We could not find barcode $code. Take a photo of the ingredients and we will check them.',
                style: const TextStyle(fontSize: 15.5, color: PP.muted, height: 1.4)),
            const SizedBox(height: 22),
            BigButton(label: 'Take a photo', icon: Icons.photo_camera_rounded, onTap: () => Navigator.pop(c, true)),
            const SizedBox(height: 10),
            Center(child: TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Scan another'))),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (photo == true) {
      await Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const PhotoScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final demo = demoByBarcode(widget.demoBarcode ?? _demoCode) ?? demoProducts.first;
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
              errorBuilder: (context, e) => const _CamProblem(),
            )
          else
            // Pretend camera for the tour: the pack sitting on a table.
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [Color(0xFF3B3F3A), Color(0xFF1B1E1B)], begin: Alignment.topCenter, end: Alignment.bottomCenter),
              ),
              alignment: Alignment.center,
              child: Transform.rotate(angle: -0.06, child: _DemoPack(product: demo)),
            ),
          // Frame and moving line.
          Center(
            child: SizedBox(
              width: 290,
              height: 190,
              child: Stack(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white, width: 3),
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  AnimatedBuilder(
                    animation: _line,
                    builder: (context, _) => Positioned(
                      left: 16,
                      right: 16,
                      top: 14 + 160 * _line.value,
                      child: Container(
                        height: 3,
                        decoration: BoxDecoration(
                          color: PP.green,
                          boxShadow: [BoxShadow(color: PP.green.withValues(alpha: 0.8), blurRadius: 12)],
                        ),
                      ),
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
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded, color: Colors.white, size: 30),
                    ),
                    const Spacer(),
                    if (_cam != null)
                      IconButton(
                        onPressed: () => _cam?.toggleTorch(),
                        icon: const Icon(Icons.flashlight_on_rounded, color: Colors.white),
                      ),
                  ],
                ),
                const Spacer(),
                Container(
                  margin: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  decoration: BoxDecoration(color: const Color(0xCC000000), borderRadius: BorderRadius.circular(18)),
                  child: Row(
                    children: [
                      if (_busy)
                        const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 3, color: PP.green))
                      else
                        const Icon(Icons.qr_code_scanner_rounded, color: Colors.white),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _error ?? (_busy ? 'Checking the ingredients...' : 'Point at the barcode on the pack'),
                          style: const TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: TextButton.icon(
                    onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const PhotoScreen())),
                    icon: const Icon(Icons.photo_camera_rounded, color: Colors.white),
                    label: const Text('No barcode? Take a photo of the label',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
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

class _CamProblem extends StatelessWidget {
  const _CamProblem();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Text(
          'LabelLight needs the camera to read barcodes. You can allow it in Settings > LabelLight > Camera.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white, fontSize: 16, height: 1.4),
        ),
      ),
    );
  }
}

/// A drawn snack pack with a barcode, used in the tour.
class _DemoPack extends StatelessWidget {
  const _DemoPack({required this.product});
  final Product product;

  @override
  Widget build(BuildContext context) {
    final c = Color(product.demoColor);
    return Container(
      width: 300,
      height: 420,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [c, Color.lerp(c, Colors.black, 0.25)!], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [BoxShadow(color: Color(0x88000000), blurRadius: 30, offset: Offset(0, 16))],
      ),
      padding: const EdgeInsets.all(22),
      child: Column(
        children: [
          Icon(demoIconData(product.demoIcon), color: Colors.white, size: 96),
          const SizedBox(height: 10),
          Text(product.name, textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
          const Spacer(),
          Container(
            width: 230,
            height: 120,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
            child: Column(
              children: [
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < 38; i++)
                        Container(width: (i * 7 % 5 == 0) ? 4 : (i % 3 == 0 ? 1.5 : 3), margin: const EdgeInsets.only(right: 2.2), color: Colors.black),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(product.barcode, style: const TextStyle(fontSize: 12, letterSpacing: 2, color: Colors.black)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
