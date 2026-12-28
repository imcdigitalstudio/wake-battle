import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models.dart';
import '../recipes.dart';
import '../theme.dart';
import 'meal_screen.dart';
import 'paywall_screen.dart';

/// Healthy recipes with calories and protein for each serving.
class RecipesScreen extends StatefulWidget {
  const RecipesScreen({super.key});

  @override
  State<RecipesScreen> createState() => _RecipesScreenState();
}

class _RecipesScreenState extends State<RecipesScreen> {
  String _tag = 'All';

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final list = Recipes.withTag(_tag);
        return SafeArea(
          bottom: false,
          child: CustomScrollView(
            slivers: [
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(18, 8, 18, 4),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Recipes', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
                      SizedBox(height: 2),
                      Text('Healthy meals, with calories counted for you', style: TextStyle(color: SP.muted, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 54,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 6),
                    children: [
                      for (final t in Recipes.tags)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: GestureDetector(
                            key: Key('tag_$t'),
                            onTap: () => setState(() => _tag = t),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: _tag == t ? SP.ink : Colors.white,
                                borderRadius: BorderRadius.circular(100),
                                border: Border.all(color: _tag == t ? SP.ink : SP.line),
                              ),
                              child: Text(t, style: TextStyle(fontWeight: FontWeight.w700, color: _tag == t ? Colors.white : SP.ink)),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 110),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.74,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => _RecipeCard(recipe: list[i], locked: !list[i].free && !app.isPro),
                    childCount: list.length,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The recipe's photo, or a soft colored tile when there is none yet.
class RecipePhoto extends StatelessWidget {
  const RecipePhoto({super.key, required this.recipe, this.radius = 20, this.iconSize = 44});
  final Recipe recipe;
  final double radius;
  final double iconSize;

  static const _colors = [Color(0xFFFFE7D6), Color(0xFFE3F4E8), Color(0xFFE6EEFD), Color(0xFFFFF2CC), Color(0xFFF3E6FB), Color(0xFFFDE3E3)];

  @override
  Widget build(BuildContext context) {
    final c = _colors[recipe.id.codeUnits.fold<int>(0, (s, x) => s + x) % _colors.length];
    final fallback = Container(
      color: c,
      alignment: Alignment.center,
      child: Icon(_icon(recipe), size: iconSize, color: SP.ink.withValues(alpha: 0.55)),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.asset(recipe.photo, fit: BoxFit.cover, errorBuilder: (context, error, stack) => fallback),
    );
  }

  static IconData _icon(Recipe r) {
    final n = r.name.toLowerCase();
    if (n.contains('smoothie')) return Icons.local_drink_rounded;
    if (n.contains('soup') || n.contains('curry')) return Icons.soup_kitchen_rounded;
    if (n.contains('pasta')) return Icons.ramen_dining_rounded;
    if (n.contains('taco') || n.contains('wrap')) return Icons.lunch_dining_rounded;
    if (n.contains('pancake') || n.contains('egg') || n.contains('oats')) return Icons.egg_alt_rounded;
    if (n.contains('salad') || n.contains('hummus')) return Icons.eco_rounded;
    if (n.contains('bites') || n.contains('yogurt')) return Icons.icecream_rounded;
    if (n.contains('rice') || n.contains('bowl')) return Icons.rice_bowl_rounded;
    return Icons.restaurant_rounded;
  }
}

class _RecipeCard extends StatelessWidget {
  const _RecipeCard({required this.recipe, required this.locked});
  final Recipe recipe;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: Key('recipe_${recipe.id}'),
      onTap: () => RecipeScreen.open(context, recipe),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: SP.card(radius: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RecipePhoto(recipe: recipe, radius: 18),
                  if (locked)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                        child: const Icon(Icons.lock_rounded, size: 16, color: SP.ink),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(recipe.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, height: 1.2)),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
              child: Row(
                children: [
                  const Icon(Icons.local_fire_department_rounded, size: 15, color: SP.orange),
                  Text(' ${recipe.kcal}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                  const SizedBox(width: 8),
                  Container(width: 7, height: 7, decoration: const BoxDecoration(color: SP.protein, shape: BoxShape.circle)),
                  Text(' ${recipe.protein}g', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: SP.muted)),
                  const Spacer(),
                  Text('${recipe.minutes} min', style: const TextStyle(fontSize: 12, color: SP.muted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RecipeScreen extends StatelessWidget {
  const RecipeScreen({super.key, required this.recipe});
  final Recipe recipe;

  static Future<void> open(BuildContext context, Recipe r) async {
    final app = AppScope.of(context);
    if (!r.free && !app.isPro) {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PaywallScreen(reason: PaywallReason.recipes)));
      if (!app.isPro || !context.mounted) return;
    }
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => RecipeScreen(recipe: r)));
  }

  void _log(BuildContext context) {
    final app = AppScope.of(context);
    final meal = Meal(id: app.newId(), at: app.timeForNewMeal(), title: recipe.name, items: [recipe.item()], source: MealSource.manual);
    MealScreen.open(context, meal, isNew: true, replace: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
        children: [
          AspectRatio(aspectRatio: 1.25, child: RecipePhoto(recipe: recipe, radius: 26, iconSize: 80)),
          const SizedBox(height: 16),
          Text(recipe.name, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.15)),
          const SizedBox(height: 6),
          Text('${recipe.minutes} min  ·  serves ${recipe.serves}  ·  per serving', style: const TextStyle(color: SP.muted, fontWeight: FontWeight.w600)),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            decoration: SP.card(radius: 22),
            child: Row(
              children: [
                _Num('${recipe.kcal}', 'kcal', SP.orange),
                _Num('${recipe.protein}g', 'protein', SP.protein),
                _Num('${recipe.carbs}g', 'carbs', SP.carbs),
                _Num('${recipe.fat}g', 'fat', SP.fat),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Text('Ingredients', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          for (final i in recipe.ingredients)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(padding: EdgeInsets.only(top: 7), child: Icon(Icons.circle, size: 6, color: SP.muted)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(i, style: const TextStyle(fontSize: 15.5, height: 1.35))),
                ],
              ),
            ),
          const SizedBox(height: 18),
          const Text('Steps', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          for (var i = 0; i < recipe.steps.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: SP.ink, shape: BoxShape.circle),
                    child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(recipe.steps[i], style: const TextStyle(fontSize: 15.5, height: 1.4))),
                ],
              ),
            ),
          const SizedBox(height: 12),
          const Text('Nutrition is an estimate from the ingredients.', style: TextStyle(fontSize: 12.5, color: SP.muted)),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 10),
          child: BigButton(key: const Key('recipe_log'), label: 'Log 1 serving', icon: Icons.add_rounded, onTap: () => _log(context)),
        ),
      ),
    );
  }
}

class _Num extends StatelessWidget {
  const _Num(this.value, this.label, this.color);
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            Text(' $label', style: const TextStyle(fontSize: 12.5, color: SP.muted, fontWeight: FontWeight.w600)),
          ],
        ),
      ],
    ),
  );
}
