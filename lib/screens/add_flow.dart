import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../ai.dart';
import '../app_state.dart';
import '../foods.dart';
import '../models.dart';
import '../theme.dart';
import 'barcode_screen.dart';
import 'describe_screen.dart';
import 'meal_screen.dart';
import 'search_screen.dart';
import 'widgets.dart';

/// The + button: every way to add food.
class AddFlow {
  static Future<void> open(BuildContext context) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: SP.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(color: SP.line, borderRadius: BorderRadius.circular(10)),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _Big(
                      k: 'add_camera',
                      icon: Icons.photo_camera_rounded,
                      title: 'Snap food',
                      sub: 'AI counts it',
                      hot: true,
                      onTap: () => Navigator.pop(c, 'camera'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _Big(
                      k: 'add_barcode',
                      icon: Icons.qr_code_scanner_rounded,
                      title: 'Barcode',
                      sub: 'Packaged food',
                      onTap: () => Navigator.pop(c, 'barcode'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _Big(
                      k: 'add_describe',
                      icon: Icons.edit_note_rounded,
                      title: 'Describe it',
                      sub: 'Type what you ate',
                      onTap: () => Navigator.pop(c, 'describe'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _Big(
                      k: 'add_search',
                      icon: Icons.search_rounded,
                      title: 'Search',
                      sub: 'Foods and my meals',
                      onTap: () => Navigator.pop(c, 'search'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                key: const Key('add_gallery'),
                onPressed: () => Navigator.pop(c, 'gallery'),
                icon: const Icon(Icons.photo_library_rounded),
                label: const Text('Pick a photo from my library', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ),
    );
    if (choice == null || !context.mounted) return;
    switch (choice) {
      case 'camera':
      case 'gallery':
        await snap(context, gallery: choice == 'gallery');
      case 'barcode':
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BarcodeScreen()));
      case 'describe':
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DescribeScreen()));
      case 'search':
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SearchScreen()));
    }
  }

  static Future<void> snap(BuildContext context, {bool gallery = false}) async {
    final app = AppScope.of(context);
    if (!await app.canUseAi(context)) return;
    if (!context.mounted) return;
    await app.askOnlineAi(context);
    if (!context.mounted) return;
    Uint8List? bytes;
    String path = '';
    if (!AppState.demo) {
      final XFile? f;
      try {
        f = await ImagePicker().pickImage(
          source: gallery ? ImageSource.gallery : ImageSource.camera,
          maxWidth: 1280,
          maxHeight: 1280,
          imageQuality: 82,
        );
      } catch (_) {
        if (context.mounted) toast(context, 'Could not open the camera. Check Settings > Spoonly > Camera.');
        return;
      }
      if (f == null) return;
      bytes = await f.readAsBytes();
      path = await _keep(bytes);
    }
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AnalyzingScreen(bytes: bytes, path: path),
      ),
    );
  }

  /// Saves the photo in the app's own folder so the meal keeps its picture.
  static Future<String> _keep(Uint8List bytes) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final folder = Directory('${dir.path}/meals');
      if (!folder.existsSync()) folder.createSync(recursive: true);
      final f = File('${folder.path}/${DateTime.now().millisecondsSinceEpoch}.jpg');
      await f.writeAsBytes(bytes);
      return f.path;
    } catch (_) {
      return '';
    }
  }
}

class _Big extends StatelessWidget {
  const _Big({required this.k, required this.icon, required this.title, required this.sub, required this.onTap, this.hot = false});
  final String k;
  final IconData icon;
  final String title;
  final String sub;
  final VoidCallback onTap;
  final bool hot;

  @override
  Widget build(BuildContext context) => GestureDetector(
    key: Key(k),
    onTap: onTap,
    child: Container(
      height: 118,
      padding: const EdgeInsets.all(16),
      decoration: hot ? BoxDecoration(gradient: SP.gradient, borderRadius: BorderRadius.circular(24)) : SP.card(radius: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 30, color: hot ? Colors.white : SP.ink),
          const Spacer(),
          Text(
            title,
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: hot ? Colors.white : SP.ink),
          ),
          Text(sub, style: TextStyle(fontSize: 13, color: hot ? Colors.white70 : SP.muted)),
        ],
      ),
    ),
  );
}

/// Shows the photo while the AI looks at it, then opens the meal.
class AnalyzingScreen extends StatefulWidget {
  const AnalyzingScreen({super.key, this.bytes, this.path = '', this.demoHint = ''});
  final Uint8List? bytes;
  final String path;
  final String demoHint;

  @override
  State<AnalyzingScreen> createState() => _AnalyzingScreenState();
}

class _AnalyzingScreenState extends State<AnalyzingScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _scan = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..repeat(reverse: true);
  String? _error;
  List<BaseFood> _picks = const [];
  int _phase = 0;

  static const _phases = ['Looking at your photo…', 'Finding the food…', 'Counting calories and protein…'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
    _tick();
  }

  Future<void> _tick() async {
    for (var i = 1; i < _phases.length; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      if (!mounted) return;
      setState(() => _phase = i);
    }
  }

  Future<void> _run() async {
    final app = AppScope.of(context);
    setState(() => _error = null);
    try {
      final started = DateTime.now();
      final est = await app.ai.photo(widget.bytes ?? Uint8List(0), hint: widget.demoHint);
      // Keep the scan on screen long enough to read in demo builds.
      if (AppState.demo) {
        final wait = const Duration(milliseconds: 2600) - DateTime.now().difference(started);
        if (wait > Duration.zero) await Future<void>.delayed(wait);
      }
      if (!mounted) return;
      if (est.blurry) {
        setState(() => _error = 'Photo is blurry, please try again.');
        return;
      }
      if (!est.isFood) {
        setState(() {
          _picks = est.alternatives;
          _error = "I can't see food in this photo. Pick it below, try again, or type it.";
        });
        return;
      }
      app.countAi();
      final meal = Meal(
        id: app.newId(),
        at: app.timeForNewMeal(),
        title: est.title,
        items: est.items,
        source: MealSource.photo,
        imagePath: widget.path.isEmpty && widget.bytes == null ? 'asset:assets/demo/bowl.jpg' : widget.path,
        note: est.note,
      );
      await MealScreen.open(context, meal, isNew: true, replace: true, confidence: est.confidence, alternatives: est.alternatives);
    } on AiNotReady {
      setState(() => _error = 'Photo scanning works on iPhone. You can describe the meal or search for it instead.');
    } on AiOffline {
      setState(() => _error = 'No internet. Connect and try again.');
    } on AiFailed catch (e) {
      setState(() => _error = e.message);
    }
  }

  @override
  void dispose() {
    _scan.dispose();
    super.dispose();
  }

  Future<void> _usePick(BaseFood f) async {
    final app = AppScope.of(context);
    final meal = Meal(
      id: app.newId(),
      at: app.timeForNewMeal(),
      title: f.name.split(',').first,
      items: [f.item()],
      source: MealSource.photo,
      imagePath: widget.path,
    );
    await MealScreen.open(context, meal, isNew: true, replace: true, alternatives: _picks.where((x) => x != f).toList());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SP.ink,
      appBar: AppBar(backgroundColor: SP.ink, foregroundColor: Colors.white),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
          child: Column(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(30),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (widget.path.isNotEmpty)
                        Image.file(File(widget.path), fit: BoxFit.cover)
                      else if (widget.bytes != null && widget.bytes!.isNotEmpty)
                        Image.memory(widget.bytes!, fit: BoxFit.cover)
                      else
                        const DemoPlate(),
                      if (_error == null)
                        AnimatedBuilder(
                          animation: _scan,
                          builder: (context, _) => Align(
                            alignment: Alignment(0, -1 + 2 * _scan.value),
                            child: Container(
                              height: 4,
                              margin: const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: SP.ink,
                                borderRadius: BorderRadius.circular(4),
                                boxShadow: [BoxShadow(color: SP.ink.withValues(alpha: 0.8), blurRadius: 16)],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              if (_error == null) ...[
                const SizedBox(width: 30, height: 30, child: CircularProgressIndicator(color: SP.ink, strokeWidth: 3)),
                const SizedBox(height: 14),
                Text(
                  _phases[_phase],
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ] else ...[
                Text(
                  _error!,
                  key: const Key('ai_error'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 16, height: 1.4),
                ),
                if (_picks.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [for (final f in _picks.take(8)) ActionChip(label: Text(f.name.split(',').first), onPressed: () => _usePick(f))],
                  ),
                ],
                const SizedBox(height: 16),
                BigButton(label: 'Try again', onTap: _run),
                TextButton(
                  onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const DescribeScreen())),
                  child: const Text('Describe it instead', style: TextStyle(color: Colors.white70)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A drawn bowl of food, for demo builds that have no camera.
class DemoPlate extends StatelessWidget {
  const DemoPlate({super.key});

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/demo/bowl.jpg',
    fit: BoxFit.cover,
    errorBuilder: (_, _, _) => CustomPaint(painter: BowlPainter(), size: Size.infinite),
  );
}

/// Paints a chicken rice bowl seen from above, on a wooden table.
class BowlPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    canvas.drawRect(
      r,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF8A5A3B), Color(0xFF6E4429), Color(0xFF7D4F33)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(r),
    );
    final grain = Paint()
      ..color = const Color(0x22000000)
      ..strokeWidth = 2;
    for (var y = 0.0; y < size.height; y += 26) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y + 12), grain);
    }
    final c = Offset(size.width / 2, size.height / 2);
    final rad = math.min(size.width, size.height) * 0.42;
    canvas.drawCircle(
      c + const Offset(8, 14),
      rad,
      Paint()
        ..color = const Color(0x55000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );
    canvas.drawCircle(c, rad, Paint()..color = const Color(0xFFF4F1EA));
    canvas.drawCircle(c, rad * 0.86, Paint()..color = const Color(0xFFE9E4DA));
    final inner = rad * 0.84;
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: inner)));
    // Rice.
    canvas.drawCircle(c, inner, Paint()..color = const Color(0xFFF8F4EA));
    final rnd = math.Random(4);
    final riceDot = Paint()..color = const Color(0xFFE6DFCF);
    for (var i = 0; i < 420; i++) {
      final a = rnd.nextDouble() * math.pi * 2;
      final d = math.sqrt(rnd.nextDouble()) * inner;
      final p = c + Offset(math.cos(a) * d, math.sin(a) * d);
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(rnd.nextDouble() * math.pi);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: 9, height: 4), const Radius.circular(2)), riceDot);
      canvas.restore();
    }
    // Chicken slices, top right, side by side.
    for (var i = 0; i < 5; i++) {
      final p = c + Offset(inner * 0.05 + i * inner * 0.15, -inner * 0.5 + i * inner * 0.09);
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(-0.55);
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: inner * 0.16, height: inner * 0.5),
        Radius.circular(inner * 0.07),
      );
      canvas.drawRRect(rect.shift(const Offset(3, 4)), Paint()..color = const Color(0x33000000));
      canvas.drawRRect(rect, Paint()..color = const Color(0xFFC98A4F));
      canvas.drawRRect(rect.deflate(inner * 0.022), Paint()..color = const Color(0xFFF1D3A8));
      final mark = Paint()
        ..color = const Color(0xFF9A5E2C)
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round;
      for (var k = -1; k <= 1; k++) {
        canvas.drawLine(Offset(-inner * 0.05, k * inner * 0.13 - 6), Offset(inner * 0.05, k * inner * 0.13 + 6), mark);
      }
      canvas.restore();
    }
    // Avocado slices, left.
    for (var i = 0; i < 4; i++) {
      final p = c + Offset(-inner * 0.62 + i * inner * 0.06, -inner * 0.2 + i * inner * 0.16);
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(-0.4);
      final o = Rect.fromCenter(center: Offset.zero, width: inner * 0.5, height: inner * 0.17);
      canvas.drawOval(o, Paint()..color = const Color(0xFF4E7A2A));
      canvas.drawOval(o.deflate(inner * 0.025), Paint()..color = const Color(0xFFB8D36A));
      canvas.restore();
    }
    // Corn, bottom left.
    for (var i = 0; i < 46; i++) {
      final a = math.pi * 0.62 + rnd.nextDouble() * 0.5;
      final d = inner * (0.35 + rnd.nextDouble() * 0.5);
      canvas.drawCircle(c + Offset(math.cos(a) * d, math.sin(a) * d), inner * 0.035, Paint()..color = const Color(0xFFF5C534));
    }
    // Black beans, bottom right.
    for (var i = 0; i < 40; i++) {
      final a = math.pi * 0.12 + rnd.nextDouble() * 0.5;
      final d = inner * (0.35 + rnd.nextDouble() * 0.5);
      final p = c + Offset(math.cos(a) * d, math.sin(a) * d);
      canvas.drawOval(Rect.fromCenter(center: p, width: inner * 0.08, height: inner * 0.055), Paint()..color = const Color(0xFF2A1E22));
    }
    // Salsa in the middle.
    for (var i = 0; i < 26; i++) {
      final p = c + Offset((rnd.nextDouble() - 0.5) * inner * 0.4, (rnd.nextDouble() - 0.2) * inner * 0.3);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: p, width: inner * 0.07, height: inner * 0.07), const Radius.circular(3)),
        Paint()..color = i.isEven ? const Color(0xFFE2412F) : const Color(0xFFF0E6D0),
      );
    }
    // Lime wedge.
    final lime = c + Offset(inner * 0.05, inner * 0.62);
    canvas.drawArc(Rect.fromCircle(center: lime, radius: inner * 0.17), math.pi, math.pi, true, Paint()..color = const Color(0xFF6FA83A));
    canvas.drawArc(Rect.fromCircle(center: lime, radius: inner * 0.13), math.pi, math.pi, true, Paint()..color = const Color(0xFFD4EC8E));
    canvas.restore();
  }

  @override
  bool shouldRepaint(BowlPainter oldDelegate) => false;
}
