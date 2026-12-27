import 'package:material_ui/material_ui.dart';

import '../analyzer.dart';
import '../app_state.dart';
import '../theme.dart';

/// Type or paste an ingredients list, for example from a shop's website.
class TypeScreen extends StatefulWidget {
  const TypeScreen({super.key});

  @override
  State<TypeScreen> createState() => _TypeScreenState();
}

class _TypeScreenState extends State<TypeScreen> {
  final _text = TextEditingController();
  final _name = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final t = _text.text.trim();
    if (t.length < 3) return;
    final n = _name.text.trim();
    await AppScope.of(context).showResult(
      context,
      Product(name: n.isEmpty ? 'Typed ingredients' : n, ingredients: t, source: 'typed'),
      replace: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Type ingredients')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 30),
          children: [
            Container(
              decoration: PP.card(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: TextField(
                controller: _name,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(border: InputBorder.none, hintText: 'Product name (optional)'),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: PP.card(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: TextField(
                key: const Key('typed_text'),
                controller: _text,
                maxLines: 10,
                minLines: 6,
                onChanged: (_) => setState(() {}),
                style: const TextStyle(fontSize: 15.5, height: 1.4),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  hintText: 'Example: sugar, glucose syrup, gelatin, citric acid, E120',
                ),
              ),
            ),
            const SizedBox(height: 18),
            BigButton(
              key: const Key('check_typed'),
              label: 'Check ingredients',
              icon: Icons.fact_check_rounded,
              onTap: _text.text.trim().length < 3 ? null : _check,
            ),
          ],
        ),
      ),
    );
  }
}
