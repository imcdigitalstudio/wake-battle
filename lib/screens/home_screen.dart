import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import 'add_flow.dart';
import 'meal_screen.dart';
import 'progress_screen.dart';
import 'recipes_screen.dart';
import 'settings_screen.dart';
import 'widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.tab = 0});
  final int tab;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late int _tab = widget.tab;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _tab, children: const [TodayTab(), RecipesScreen(), ProgressScreen(), SettingsScreen()]),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: Semantics(
        button: true,
        label: 'Add food',
        child: GestureDetector(
          key: const Key('add_food'),
          onTap: () => AddFlow.open(context),
          child: Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              gradient: SP.gradient,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: SP.ink.withValues(alpha: 0.4), blurRadius: 18, offset: const Offset(0, 6))],
            ),
            child: const Icon(Icons.add_rounded, color: Colors.white, size: 36),
          ),
        ),
      ),
      bottomNavigationBar: BottomAppBar(
        color: Colors.white,
        height: 72,
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        child: Row(
          children: [
            _Tab(icon: Icons.home_rounded, label: 'Today', on: _tab == 0, onTap: () => setState(() => _tab = 0), k: 'tab_today'),
            _Tab(icon: Icons.menu_book_rounded, label: 'Recipes', on: _tab == 1, onTap: () => setState(() => _tab = 1), k: 'tab_recipes'),
            const SizedBox(width: 70),
            _Tab(icon: Icons.insights_rounded, label: 'Progress', on: _tab == 2, onTap: () => setState(() => _tab = 2), k: 'tab_progress'),
            _Tab(icon: Icons.settings_rounded, label: 'Settings', on: _tab == 3, onTap: () => setState(() => _tab = 3), k: 'tab_settings'),
          ],
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({required this.icon, required this.label, required this.on, required this.onTap, required this.k});
  final IconData icon;
  final String label;
  final bool on;
  final VoidCallback onTap;
  final String k;

  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      key: Key(k),
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: on ? SP.ink : SP.muted.withValues(alpha: 0.6)),
          const SizedBox(height: 3),
          Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: on ? SP.ink : SP.muted)),
        ],
      ),
    ),
  );
}

class TodayTab extends StatelessWidget {
  const TodayTab({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final t = app.targets;
        final eaten = app.eatenKcal;
        final left = t.kcal - eaten;
        final meals = app.meals;
        final streak = app.store.streak();
        return SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 110),
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(gradient: SP.gradient, borderRadius: BorderRadius.circular(11)),
                    child: const Icon(Icons.restaurant_rounded, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 9),
                  const Text('Spoonly', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  const Spacer(),
                  Container(
                    key: const Key('streak'),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: SP.card(radius: 100),
                    child: Row(
                      children: [
                        const Icon(Icons.local_fire_department_rounded, color: SP.orange, size: 19),
                        const SizedBox(width: 4),
                        Text('$streak', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _WeekStrip(app: app),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.fromLTRB(22, 20, 16, 20),
                decoration: SP.card(radius: 26),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${left.abs().round()}', key: const Key('kcal_left'), style: const TextStyle(fontSize: 46, fontWeight: FontWeight.w800, height: 1)),
                          const SizedBox(height: 4),
                          Text(left >= 0 ? 'calories left' : 'calories over',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: left >= 0 ? SP.muted : SP.red)),
                          const SizedBox(height: 12),
                          Text('${eaten.round()} eaten  ·  goal ${t.kcal}', style: const TextStyle(fontSize: 13, color: SP.muted)),
                        ],
                      ),
                    ),
                    Ring(
                      value: t.kcal == 0 ? 0 : eaten / t.kcal,
                      color: left >= 0 ? SP.ink : SP.red,
                      size: 112,
                      stroke: 12,
                      child: const Icon(Icons.local_fire_department_rounded, size: 34, color: SP.orange),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: MacroCard(name: 'Protein', eaten: app.eatenProtein, target: t.protein, color: SP.protein, icon: Icons.bolt_rounded)),
                  const SizedBox(width: 10),
                  Expanded(child: MacroCard(name: 'Carbs', eaten: app.eatenCarbs, target: t.carbs, color: SP.carbs, icon: Icons.grain_rounded)),
                  const SizedBox(width: 10),
                  Expanded(child: MacroCard(name: 'Fat', eaten: app.eatenFat, target: t.fat, color: SP.fat, icon: Icons.water_drop_rounded)),
                ],
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  const Text('Meals', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                  const Spacer(),
                  if (!app.isPro && !AppState.demo)
                    Text('${app.store.aiLeft} free photo scans today', style: const TextStyle(fontSize: 12.5, color: SP.muted, fontWeight: FontWeight.w600)),
                ],
              ),
              const SizedBox(height: 10),
              if (meals.isEmpty) const _Empty() else ...[for (final m in meals) MealTile(meal: m, onTap: () => MealScreen.open(context, m, isNew: false))],
            ],
          ),
        );
      },
    );
  }
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({required this.app});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final t0 = DateTime(today.year, today.month, today.day);
    const names = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final logged = app.store.loggedDays.toSet();
    return Row(
      children: [
        for (var i = 6; i >= 0; i--)
          () {
            final d = t0.subtract(Duration(days: i));
            final on = d == app.day;
            final has = logged.contains(Units.dayKey(d));
            return Expanded(
              child: GestureDetector(
                onTap: () => app.pickDay(d),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    color: on ? SP.ink : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: on ? SP.ink : SP.line),
                  ),
                  child: Column(
                    children: [
                      Text(names[d.weekday - 1], style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: on ? Colors.white70 : SP.muted)),
                      const SizedBox(height: 3),
                      Text('${d.day}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: on ? Colors.white : SP.ink)),
                      const SizedBox(height: 4),
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: has ? SP.ink : Colors.transparent),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }(),
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(22),
    decoration: SP.card(radius: 22),
    child: const Column(
      children: [
        Icon(Icons.photo_camera_rounded, size: 40, color: SP.ink),
        SizedBox(height: 10),
        Text('Nothing logged yet', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        SizedBox(height: 4),
        Text('Tap + and take a photo of your food.', textAlign: TextAlign.center, style: TextStyle(color: SP.muted)),
      ],
    ),
  );
}
