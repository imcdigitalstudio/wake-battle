import 'package:material_ui/material_ui.dart';

import '../ai.dart';
import '../app_state.dart';
import '../foods.dart';
import '../models.dart';
import '../theme.dart';
import 'meal_screen.dart';
import 'widgets.dart';

/// Type what you ate, like "2 eggs, toast and a latte".
class DescribeScreen extends StatefulWidget {
  const DescribeScreen({super.key, this.initial = ''});
  final String initial;

  @override
  State<DescribeScreen> createState() => _DescribeScreenState();
}

class _DescribeScreenState extends State<DescribeScreen> {
  late final _c = TextEditingController(text: widget.initial);
  bool _busy = false;

  static const _examples = ['2 eggs, toast and a latte', 'Chicken burrito bowl', 'A slice of cheese pizza and a coke', 'Greek yogurt with berries'];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// Without the AI: find each part in the built-in food list.
  static List<FoodItem> localGuess(String text) {
    final parts = text.toLowerCase().split(RegExp(r',|\band\b|\bwith\b|\+|\n'));
    final out = <FoodItem>[];
    for (var part in parts) {
      part = part.trim();
      if (part.isEmpty) continue;
      var n = 1.0;
      final m = RegExp(r'^(\d+(?:\.\d+)?|a|an|one|two|three|half)\s+').firstMatch(part);
      if (m != null) {
        n = switch (m[1]) {
          'a' || 'an' || 'one' => 1,
          'two' => 2,
          'three' => 3,
          'half' => 0.5,
          _ => double.tryParse(m[1]!) ?? 1,
        };
        part = part.substring(m.end);
      }
      part = part.replaceAll(
        RegExp(
          r'\b(a|an|the|some|my|of|large|small|medium|big|slice|slices|cup|cups|bowl|bowls|plate|plates|piece|pieces|glass|glasses|serving|servings)\b',
        ),
        ' ',
      );
      final hits = Foods.search(part);
      if (hits.isNotEmpty) out.add(hits.first.item(portions: n));
    }
    return out;
  }

  Future<void> _go() async {
    final text = _c.text.trim();
    if (text.isEmpty) return;
    final app = AppScope.of(context);
    FocusScope.of(context).unfocus();
    MealEstimate? est;
    await app.askOnlineAi(context);
    if (!mounted) return;
    if (app.ai.ready) {
      // Typing a meal is free and has no daily limit, even with the online AI.
      setState(() => _busy = true);
      try {
        est = await app.ai.describe(text);
      } on AiFailed catch (e) {
        if (mounted) toast(context, e.message);
      } catch (_) {
        // No internet: fall back to the built-in list below.
      }
    }
    if (!mounted) return;
    setState(() => _busy = false);
    var items = est?.items ?? const <FoodItem>[];
    var title = est?.title ?? '';
    if (items.isEmpty) {
      items = localGuess(text);
      title = text.length > 40 ? '${text.substring(0, 40)}…' : text;
      title = title[0].toUpperCase() + title.substring(1);
    }
    if (items.isEmpty) {
      toast(context, 'We could not find those foods. Try simpler words, or use Search.');
      return;
    }
    final meal = Meal(id: app.newId(), at: app.timeForNewMeal(), title: title, items: items, source: MealSource.text, note: est?.note ?? '');
    await MealScreen.open(context, meal, isNew: true, replace: true, confidence: est?.confidence ?? '');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Describe your meal')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 20),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: SP.card(radius: 22),
            child: TextField(
              key: const Key('describe_field'),
              controller: _c,
              autofocus: !AppState.demo,
              minLines: 4,
              maxLines: 8,
              textCapitalization: TextCapitalization.sentences,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              decoration: const InputDecoration(border: InputBorder.none, hintText: 'What did you eat? Add amounts if you know them.'),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Try one',
            style: TextStyle(fontWeight: FontWeight.w800, color: SP.muted),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final e in _examples)
                ActionChip(
                  label: Text(e),
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: SP.line),
                  onPressed: () => setState(() => _c.text = e),
                ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(18, 6, 18, 12 + MediaQuery.of(context).viewInsets.bottom),
          child: BigButton(key: const Key('describe_go'), label: 'Count it', icon: Icons.auto_awesome_rounded, busy: _busy, onTap: _go),
        ),
      ),
    );
  }
}

/// Lets tests reach the offline guess.
class DescribeScreenTestHook {
  static List<FoodItem> guess(String text) => _DescribeScreenState.localGuess(text);
}
