import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../foods.dart';
import '../models.dart';
import '../theme.dart';
import 'describe_screen.dart';
import 'meal_screen.dart';
import 'widgets.dart';

/// Search the built-in food list and the user's saved meals.
/// With [pickOnly] it returns one [FoodItem] to add to a meal.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.pickOnly = false});
  final bool pickOnly;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _c = TextEditingController();
  String _q = '';

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _pickFood(BaseFood f) {
    final item = f.item();
    if (widget.pickOnly) {
      Navigator.of(context).pop(item);
      return;
    }
    final app = AppScope.of(context);
    final meal = Meal(id: app.newId(), at: app.timeForNewMeal(), title: f.name, items: [item], source: MealSource.search);
    MealScreen.open(context, meal, isNew: true, replace: true);
  }

  void _pickSaved(Meal m) {
    final app = AppScope.of(context);
    final meal = m.copyWith(id: app.newId(), at: app.timeForNewMeal(), source: MealSource.saved);
    MealScreen.open(context, meal, isNew: true, replace: true);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final foods = _q.isEmpty ? Foods.all.take(30).toList() : Foods.search(_q);
    final saved = widget.pickOnly
        ? <Meal>[]
        : app.store.savedMeals.where((m) => _q.isEmpty || m.title.toLowerCase().contains(_q.toLowerCase())).toList();
    return Scaffold(
      appBar: AppBar(title: Text(widget.pickOnly ? 'Add a food' : 'Search')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: SP.card(radius: 18),
              child: TextField(
                key: const Key('search_field'),
                controller: _c,
                autofocus: !AppState.demo,
                onChanged: (v) => setState(() => _q = v.trim()),
                decoration: const InputDecoration(border: InputBorder.none, icon: Icon(Icons.search_rounded), hintText: 'Search foods, like "banana"'),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
              children: [
                if (saved.isNotEmpty) ...[
                  const _Head('My meals'),
                  for (final m in saved)
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(vertical: 2),
                      leading: MealThumb(meal: m, size: 44),
                      title: Text(m.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Text('${m.kcal.round()} kcal · P ${m.protein.round()}g'),
                      trailing: const Icon(Icons.add_circle_rounded, color: SP.orange),
                      onTap: () => _pickSaved(m),
                    ),
                  const SizedBox(height: 10),
                ],
                _Head(_q.isEmpty ? 'Common foods' : 'Foods'),
                for (final f in foods)
                  ListTile(
                    key: Key('food_${f.name}'),
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    title: Text(f.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${f.portion} · ${(f.kcal * f.g / 100).round()} kcal'),
                    trailing: const Icon(Icons.add_circle_outline_rounded, color: SP.orange),
                    onTap: () => _pickFood(f),
                  ),
                if (_q.isNotEmpty && foods.isEmpty && !widget.pickOnly)
                  Padding(
                    padding: const EdgeInsets.only(top: 18),
                    child: BigButton(
                      label: 'Let AI count "$_q"',
                      icon: Icons.auto_awesome_rounded,
                      onTap: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => DescribeScreen(initial: _q))),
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

class _Head extends StatelessWidget {
  const _Head(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6, bottom: 4),
    child: Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: SP.muted)),
  );
}
