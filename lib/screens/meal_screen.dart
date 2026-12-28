import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../ai.dart';
import '../app_state.dart';
import '../foods.dart';
import '../models.dart';
import '../theme.dart';
import 'paywall_screen.dart';
import 'search_screen.dart';
import 'widgets.dart';

/// Check and change a meal before logging it, or change a logged meal.
class MealScreen extends StatefulWidget {
  const MealScreen({super.key, required this.meal, required this.isNew, this.confidence = '', this.alternatives = const []});
  final Meal meal;
  final bool isNew;
  final String confidence;

  /// Other foods the photo might be: one tap swaps the meal to that food.
  final List<BaseFood> alternatives;

  static Future<void> open(
    BuildContext context,
    Meal meal, {
    required bool isNew,
    bool replace = false,
    String confidence = '',
    List<BaseFood> alternatives = const [],
  }) {
    final route = MaterialPageRoute<void>(
      builder: (_) => MealScreen(meal: meal, isNew: isNew, confidence: confidence, alternatives: alternatives),
    );
    return replace ? Navigator.of(context).pushReplacement(route) : Navigator.of(context).push(route);
  }

  @override
  State<MealScreen> createState() => _MealScreenState();
}

class _MealScreenState extends State<MealScreen> {
  late Meal _m = widget.meal;
  final _fix = TextEditingController();
  bool _fixing = false;
  bool _saveToo = false;
  late List<BaseFood> _alts = widget.alternatives;

  void _swap(BaseFood f) {
    final first = _m.items.isEmpty ? null : _m.items.first;
    final items = [f.item(), ..._m.items.skip(1)];
    setState(() {
      _alts = [if (first != null) ...Foods.search(first.name).take(1), ..._alts.where((a) => a != f)];
      _m = _m.copyWith(items: items, title: items.length == 1 ? f.name.split(',').first : null);
    });
  }

  void _change(int i, FoodItem it) {
    final items = [..._m.items];
    items[i] = it;
    _set(_m.copyWith(items: items));
  }

  @override
  void dispose() {
    _fix.dispose();
    super.dispose();
  }

  void _set(Meal m) => setState(() => _m = m);

  Future<void> _rename() async {
    final c = TextEditingController(text: _m.title);
    final v = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Meal name'),
        content: TextField(controller: c, autofocus: true, textCapitalization: TextCapitalization.sentences),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(d, c.text.trim()), child: const Text('Save')),
        ],
      ),
    );
    if (v != null && v.isNotEmpty) _set(_m.copyWith(title: v));
  }

  Future<void> _time() async {
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_m.at));
    if (t == null) return;
    _set(_m.copyWith(at: DateTime(_m.at.year, _m.at.month, _m.at.day, t.hour, t.minute)));
  }

  Future<void> _portion(int i) async {
    final item = _m.items[i];
    final result = await showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      backgroundColor: SP.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _PortionSheet(item: item),
    );
    if (result == null) return;
    final items = [..._m.items];
    if (result <= 0) {
      items.removeAt(i);
    } else {
      items[i] = item.scaled(result);
    }
    _set(_m.copyWith(items: items));
  }

  Future<void> _addFood() async {
    final item = await Navigator.of(context).push<FoodItem>(MaterialPageRoute(builder: (_) => const SearchScreen(pickOnly: true)));
    if (item != null) _set(_m.copyWith(items: [..._m.items, item]));
  }

  Future<void> _runFix() async {
    final text = _fix.text.trim();
    if (text.isEmpty) return;
    final app = AppScope.of(context);
    FocusScope.of(context).unfocus();
    await app.askOnlineAi(context);
    if (!mounted) return;
    setState(() => _fixing = true);
    try {
      final est = await app.ai.fix(_m, text);
      if (!mounted) return;
      if (est.items.isNotEmpty) _set(_m.copyWith(items: est.items, title: est.title.isNotEmpty ? est.title : null));
      _fix.clear();
      toast(context, 'Updated');
    } on AiNotReady {
      if (mounted) toast(context, 'Tap the food in the list to change it.');
    } on AiOffline {
      if (mounted) toast(context, 'No internet. Tap a food to change it by hand.');
    } on AiFailed catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => _fixing = false);
    }
  }

  void _log() {
    final app = AppScope.of(context);
    if (_m.items.isEmpty) {
      toast(context, 'Add at least one food.');
      return;
    }
    app.logMeal(_m);
    if (_saveToo) app.store.saveForLater(_m);
    Navigator.of(context).pop();
    if (widget.isNew) toast(context, 'Logged ${_m.kcal.round()} kcal');
  }

  Future<bool> _proForSaving() async {
    final app = AppScope.of(context);
    if (app.isPro || AppState.demo) return true;
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PaywallScreen(reason: PaywallReason.saved)));
    return app.isPro;
  }

  Future<void> _saveForLater() async {
    final app = AppScope.of(context);
    if (_m.items.isEmpty) return;
    if (!await _proForSaving() || !mounted) return;
    app.store.saveForLater(_m);
    app.changed();
    Navigator.of(context).pop();
    toast(context, 'Saved to My meals. Log it any time from Search.');
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Delete this meal?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(d, true),
            child: const Text('Delete', style: TextStyle(color: SP.red)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    AppScope.of(context).deleteMeal(_m);
    Navigator.of(context).pop();
  }

  bool get _hasPhoto {
    final p = _m.imagePath;
    if (p.startsWith('asset:')) return true;
    return p.isNotEmpty && File(p).existsSync();
  }

  @override
  Widget build(BuildContext context) {
    final conf = widget.confidence;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isNew ? 'Check your meal' : 'Meal'),
        actions: [if (!widget.isNew) IconButton(key: const Key('meal_delete'), onPressed: _delete, icon: const Icon(Icons.delete_outline_rounded))],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
        children: [
          if (_hasPhoto) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: SizedBox(
                height: 210,
                width: double.infinity,
                child: _m.imagePath.startsWith('asset:')
                    ? Image.asset(_m.imagePath.substring(6), fit: BoxFit.cover)
                    : Image.file(File(_m.imagePath), fit: BoxFit.cover, cacheWidth: 1200),
              ),
            ),
            const SizedBox(height: 16),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!_hasPhoto) ...[MealThumb(meal: _m, size: 92), const SizedBox(width: 14)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      onTap: _rename,
                      child: Text(
                        _m.title,
                        key: const Key('meal_title'),
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, height: 1.15),
                      ),
                    ),
                    const SizedBox(height: 6),
                    GestureDetector(
                      onTap: _time,
                      child: Row(
                        children: [
                          const Icon(Icons.schedule_rounded, size: 16, color: SP.muted),
                          const SizedBox(width: 4),
                          Text(
                            TimeOfDay.fromDateTime(_m.at).format(context),
                            style: const TextStyle(color: SP.muted, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.edit_rounded, size: 13, color: SP.muted),
                        ],
                      ),
                    ),
                    if (conf.isNotEmpty) ...[const SizedBox(height: 8), _Confidence(conf)],
                    if (_m.halal.isNotEmpty) ...[const SizedBox(height: 8), HalalChip(code: _m.halal)],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: SP.card(radius: 24),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(Icons.local_fire_department_rounded, color: SP.orange, size: 30),
                    const SizedBox(width: 6),
                    Text(
                      '${_m.kcal.round()}',
                      key: const Key('meal_kcal'),
                      style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w800),
                    ),
                    const Text(
                      '  kcal',
                      style: TextStyle(fontSize: 16, color: SP.muted, fontWeight: FontWeight.w700),
                    ),
                    const Spacer(),
                    Container(
                      key: const Key('estimate_label'),
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(color: SP.soft, borderRadius: BorderRadius.circular(100)),
                      child: const Text(
                        'Estimate',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: SP.muted),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _MacroTotal('Protein', _m.protein, SP.protein)),
                    Expanded(child: _MacroTotal('Carbs', _m.carbs, SP.carbs)),
                    Expanded(child: _MacroTotal('Fat', _m.fat, SP.fat)),
                  ],
                ),
              ],
            ),
          ),
          if (_alts.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Text(
              'Not right? Tap the food:',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: SP.muted),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final f in _alts)
                  ActionChip(
                    label: Text(f.name.split(',').first),
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: SP.line),
                    onPressed: () => _swap(f),
                  ),
              ],
            ),
          ],
          if (_m.note.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(_m.note, style: const TextStyle(fontSize: 13.5, color: SP.muted, height: 1.35)),
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              const Text('Foods', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const Spacer(),
              const Text('Tap to change the amount', style: TextStyle(fontSize: 12.5, color: SP.muted)),
            ],
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < _m.items.length; i++)
            _ItemRow(key: Key('item_$i'), index: i, item: _m.items[i], onTap: () => _portion(i), onChange: (it) => _change(i, it)),
          TextButton.icon(
            key: const Key('meal_add_food'),
            onPressed: _addFood,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add a food', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
            decoration: SP.card(radius: 18),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome_rounded, color: SP.ink, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    key: const Key('fix_field'),
                    controller: _fix,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _runFix(),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      hintText: 'Fix it: "it was 2 eggs, not 3"',
                      hintStyle: TextStyle(color: SP.muted, fontSize: 14.5),
                    ),
                  ),
                ),
                _fixing
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5)),
                      )
                    : IconButton(key: const Key('fix_send'), onPressed: _runFix, icon: const Icon(Icons.arrow_upward_rounded)),
              ],
            ),
          ),
          if (widget.isNew) ...[
            const SizedBox(height: 8),
            SwitchListTile(
              key: const Key('save_too'),
              contentPadding: EdgeInsets.zero,
              value: _saveToo,
              onChanged: (v) async {
                if (v && !await _proForSaving()) return;
                if (mounted) setState(() => _saveToo = v);
              },
              title: const Text('Also save to My meals', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('Log it again later with one tap'),
            ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              BigButton(key: const Key('meal_log'), label: widget.isNew ? 'Log meal' : 'Save changes', icon: Icons.check_rounded, onTap: _log),
              if (widget.isNew)
                TextButton(key: const Key('meal_later'), onPressed: _saveForLater, child: const Text('Save for later, do not log now')),
            ],
          ),
        ),
      ),
    );
  }
}

class _Confidence extends StatelessWidget {
  const _Confidence(this.level);
  final String level;

  @override
  Widget build(BuildContext context) {
    final (label, fg, bg) = switch (level) {
      'high' => ('Clear photo', SP.green, SP.greenSoft),
      'low' => ('Rough guess: please check', SP.red, SP.redSoft),
      _ => ('Good guess: check the amounts', SP.amber, SP.amberSoft),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(100)),
      child: Text(
        label,
        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: fg),
      ),
    );
  }
}

class _MacroTotal extends StatelessWidget {
  const _MacroTotal(this.name, this.g, this.color);
  final String name;
  final double g;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            name,
            style: const TextStyle(fontSize: 13, color: SP.muted, fontWeight: FontWeight.w700),
          ),
        ],
      ),
      const SizedBox(height: 3),
      Text('${g.round()}g', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
    ],
  );
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({super.key, required this.index, required this.item, required this.onTap, required this.onChange});
  final int index;
  final FoodItem item;
  final VoidCallback onTap;
  final ValueChanged<FoodItem> onChange;

  static const _sizes = [('S', 'Small', 0.7), ('M', 'Medium', 1.0), ('L', 'Large', 1.4)];

  Widget _sizes3() => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(color: SP.soft, borderRadius: BorderRadius.circular(100)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (short, label, v) in _sizes)
          Semantics(
            label: label,
            button: true,
            selected: item.size == v,
            child: GestureDetector(
              key: Key('size_${index}_${short.toLowerCase()}'),
              onTap: () => onChange(item.withSize(v)),
              child: Container(
                width: 34,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: item.size == v ? SP.ink : Colors.transparent, borderRadius: BorderRadius.circular(100)),
                child: Text(
                  short,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: item.size == v ? Colors.white : SP.ink),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _round(String key, IconData icon, String label, VoidCallback? on) => Semantics(
    label: label,
    button: true,
    child: GestureDetector(
      key: Key(key),
      onTap: on,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(color: SP.soft, shape: BoxShape.circle),
        child: Icon(icon, size: 18, color: on == null ? SP.line : SP.ink),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final what = item.portion.isNotEmpty ? item.portion : (item.count > 1 ? '${item.count} pieces' : '');
    final amount = what.isNotEmpty ? '$what · ${item.grams.round()} g' : '${item.grams.round()} g';
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        decoration: SP.card(radius: 18),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.name, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(amount, style: const TextStyle(fontSize: 13, color: SP.muted)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('${item.kcal.round()} kcal', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                    Text(
                      'P ${item.protein.round()} · C ${item.carbs.round()} · F ${item.fat.round()}',
                      style: const TextStyle(fontSize: 11.5, color: SP.muted),
                    ),
                  ],
                ),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right_rounded, color: SP.muted),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _sizes3(),
                const Spacer(),
                _round('less_$index', Icons.remove_rounded, 'One less', item.count > 1 ? () => onChange(item.withCount(item.count - 1)) : null),
                SizedBox(
                  width: 34,
                  child: Text(
                    '${item.count}',
                    key: Key('count_$index'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
                _round('more_$index', Icons.add_rounded, 'One more', item.count < 50 ? () => onChange(item.withCount(item.count + 1)) : null),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Change how much of one food. Returns the factor, or 0 to remove it.
class _PortionSheet extends StatefulWidget {
  const _PortionSheet({required this.item});
  final FoodItem item;

  @override
  State<_PortionSheet> createState() => _PortionSheetState();
}

class _PortionSheetState extends State<_PortionSheet> {
  double _f = 1;

  @override
  Widget build(BuildContext context) {
    final it = widget.item.scaled(_f);
    return Padding(
      padding: EdgeInsets.fromLTRB(22, 22, 22, 22 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.item.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(
            '${it.grams.round()} g  ·  ${it.kcal.round()} kcal',
            key: const Key('portion_value'),
            style: const TextStyle(fontSize: 17, color: SP.muted, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final v in [0.5, 0.75, 1.0, 1.5, 2.0])
                GestureDetector(
                  onTap: () => setState(() => _f = v),
                  child: Container(
                    width: 58,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _f == v ? SP.ink : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _f == v ? SP.ink : SP.line),
                    ),
                    child: Text(
                      '${v == v.roundToDouble() ? v.toInt() : v}x',
                      style: TextStyle(fontWeight: FontWeight.w800, color: _f == v ? Colors.white : SP.ink),
                    ),
                  ),
                ),
            ],
          ),
          Slider(key: const Key('portion_slider'), value: _f, min: 0.1, max: 4, divisions: 39, onChanged: (v) => setState(() => _f = v)),
          const SizedBox(height: 6),
          BigButton(key: const Key('portion_done'), label: 'Done', onTap: () => Navigator.pop(context, _f)),
          Center(
            child: TextButton(
              key: const Key('portion_remove'),
              onPressed: () => Navigator.pop(context, 0.0),
              child: const Text('Remove this food', style: TextStyle(color: SP.red)),
            ),
          ),
        ],
      ),
    );
  }
}
