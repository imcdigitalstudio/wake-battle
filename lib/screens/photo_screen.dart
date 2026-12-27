import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../analyzer.dart';
import '../app_state.dart';
import '../theme.dart';

/// Take a photo of the ingredients. The text is read on the phone, then the
/// user checks the words before we look at them.
class PhotoScreen extends StatefulWidget {
  const PhotoScreen({super.key, this.demoText});
  final String? demoText;

  @override
  State<PhotoScreen> createState() => _PhotoScreenState();
}

class _PhotoScreenState extends State<PhotoScreen> {
  final _text = TextEditingController();
  bool _reading = false;
  bool _haveText = false;
  String? _error;

  static const _sample =
      'INGREDIENTS: SUGAR, CORN SYRUP, MODIFIED CORN STARCH, GELATIN, CITRIC ACID, NATURAL AND ARTIFICIAL FLAVORS, RED 40, CARMINE (COLOR).';

  @override
  void initState() {
    super.initState();
    if (widget.demoText != null) {
      _text.text = widget.demoText!;
      _haveText = true;
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource src) async {
    setState(() {
      _error = null;
      _reading = true;
    });
    if (AppState.demo) {
      await Future.delayed(const Duration(milliseconds: 900));
      if (!mounted) return;
      setState(() {
        _text.text = _sample;
        _haveText = true;
        _reading = false;
      });
      return;
    }
    try {
      final img = await ImagePicker().pickImage(source: src, maxWidth: 2400, imageQuality: 92);
      if (img == null) {
        setState(() => _reading = false);
        return;
      }
      final rec = TextRecognizer(script: TextRecognitionScript.latin);
      final res = await rec.processImage(InputImage.fromFilePath(img.path));
      await rec.close();
      final part = Analyzer.ingredientPart(res.text).trim();
      if (!mounted) return;
      setState(() {
        _reading = false;
        if (part.length < 4) {
          _error = 'We could not read words in this photo. Try again closer, with good light, and keep the phone straight.';
        } else {
          _text.text = part;
          _haveText = true;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _reading = false;
        _error = 'Could not open the camera. You can allow it in Settings > LabelLight.';
      });
    }
  }

  Future<void> _check() async {
    final t = _text.text.trim();
    if (t.length < 3) return;
    await AppScope.of(context).showResult(
      context,
      Product(name: 'Label photo', ingredients: t, source: 'photo'),
      replace: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Photo of label')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 30),
          children: [
            if (!_haveText) ...[
              Container(
                height: 230,
                decoration: PP.card(color: PP.mint),
                alignment: Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.document_scanner_rounded, size: 72, color: PP.green),
                    const SizedBox(height: 14),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 30),
                      child: Text('Take a clear photo of the INGREDIENTS list on the back of the pack.',
                          textAlign: TextAlign.center, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, height: 1.35)),
                    ),
                    if (_reading) ...[
                      const SizedBox(height: 16),
                      const CircularProgressIndicator(color: PP.green),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),
              BigButton(key: const Key('take_photo'), label: 'Take photo', icon: Icons.photo_camera_rounded, busy: _reading, onTap: () => _pick(ImageSource.camera)),
              const SizedBox(height: 10),
              Center(
                child: TextButton.icon(
                  onPressed: _reading ? null : () => _pick(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_rounded),
                  label: const Text('Choose from photos', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(height: 10),
              const _Tip(icon: Icons.light_mode_rounded, text: 'Good light, no shine on the pack.'),
              const _Tip(icon: Icons.crop_free_rounded, text: 'Fill the photo with the ingredients list.'),
              const _Tip(icon: Icons.lock_rounded, text: 'The photo is read on your phone. It is not sent anywhere.'),
            ] else ...[
              const Text('Check the words', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
              const SizedBox(height: 6),
              const Text('Photos are not always read perfectly. Fix any wrong word, then tap Check.',
                  style: TextStyle(fontSize: 15, color: PP.muted, height: 1.35)),
              const SizedBox(height: 14),
              Container(
                decoration: PP.card(),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: TextField(
                  key: const Key('ocr_text'),
                  controller: _text,
                  maxLines: 9,
                  minLines: 5,
                  style: const TextStyle(fontSize: 15.5, height: 1.4),
                  decoration: const InputDecoration(border: InputBorder.none),
                ),
              ),
              const SizedBox(height: 18),
              BigButton(key: const Key('check_text'), label: 'Check ingredients', icon: Icons.fact_check_rounded, onTap: _check),
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: () => setState(() {
                    _haveText = false;
                    _text.clear();
                  }),
                  child: const Text('Take another photo'),
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: PP.amberSoft, borderRadius: BorderRadius.circular(16)),
                child: Text(_error!, style: const TextStyle(fontSize: 14.5, height: 1.35)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Tip extends StatelessWidget {
  const _Tip({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Icon(icon, size: 20, color: PP.green),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 14.5, color: PP.muted))),
      ],
    ),
  );
}
