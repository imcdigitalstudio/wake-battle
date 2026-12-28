import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models.dart';
import '../plan.dart';
import '../theme.dart';
import 'paywall_screen.dart';
import 'widgets.dart';

/// The first screens: a few questions, then the user's daily plan.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, this.startStep = 0, this.editing = false});
  final int startStep;

  /// Opened from Settings to change the plan: no paywall at the end.
  final bool editing;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

enum _Step { welcome, goal, sex, age, height, weight, goalWeight, activity, pace, halal, plan }

class _OnboardingScreenState extends State<OnboardingScreen> {
  late int _i = widget.startStep;
  Profile _p = Profile();
  bool _halal = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.editing && !_loaded) {
      _loaded = true;
      final app = AppScope.of(context);
      _p = app.store.profile;
      _halal = app.store.halalCheck;
    }
  }

  bool _loaded = false;

  List<_Step> get _steps => [
    _Step.welcome,
    _Step.goal,
    _Step.sex,
    _Step.age,
    _Step.height,
    _Step.weight,
    if (_p.goal != Goal.keep) _Step.goalWeight,
    _Step.activity,
    if (_p.goal != Goal.keep) _Step.pace,
    _Step.halal,
    _Step.plan,
  ];

  _Step get _step => _steps[_i.clamp(0, _steps.length - 1)];

  /// Lowest healthy goal weight: a BMI of 18.5.
  double get _minGoalKg {
    final m = _p.heightCm / 100;
    return (18.5 * m * m);
  }

  void _next() {
    if (_step == _Step.weight && _p.goal != Goal.keep) {
      // Start the goal weight a little away from today's weight.
      final g = _p.goal == Goal.lose ? _p.weightKg * 0.9 : _p.weightKg * 1.07;
      _p.goalWeightKg = _p.goal == Goal.lose ? (g < _minGoalKg ? _minGoalKg : g) : g;
    }
    if (_i < _steps.length - 1) setState(() => _i++);
  }

  void _back() {
    if (widget.editing && _i <= widget.startStep) {
      Navigator.of(context).pop();
      return;
    }
    if (_i > 0) setState(() => _i--);
  }

  Future<void> _finish() async {
    final app = AppScope.of(context);
    app.store.profile = _p;
    app.store.resetTargets();
    app.store.halalCheck = _halal;
    app.store.logWeight(DateTime.now(), _p.weightKg);
    if (widget.editing) {
      app.changed();
      Navigator.of(context).pop();
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PaywallScreen(reason: PaywallReason.welcome)));
    app.store.onboarded = true;
    app.changed();
  }

  @override
  Widget build(BuildContext context) {
    final steps = _steps;
    final progress = _i / (steps.length - 1);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            if (_step != _Step.welcome)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 22, 0),
                child: Row(
                  children: [
                    IconButton(key: const Key('ob_back'), onPressed: _back, icon: const Icon(Icons.arrow_back_rounded)),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(value: progress, minHeight: 6, color: SP.ink, backgroundColor: SP.line),
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: KeyedSubtree(key: ValueKey(_step), child: _body()),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
              child: _step == _Step.plan
                  ? BigButton(key: const Key('ob_start'), label: "Let's go", onTap: _finish)
                  : BigButton(
                      key: const Key('ob_next'),
                      label: _step == _Step.welcome ? 'Get started' : 'Next',
                      dark: _step != _Step.welcome,
                      onTap: _next,
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _page(String title, String sub, List<Widget> children) => ListView(
    padding: const EdgeInsets.fromLTRB(22, 18, 22, 10),
    children: [
      Text(title, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, height: 1.1)),
      const SizedBox(height: 8),
      Text(sub, style: const TextStyle(fontSize: 15.5, color: SP.muted, height: 1.35)),
      const SizedBox(height: 26),
      ...children,
    ],
  );

  Widget _body() {
    switch (_step) {
      case _Step.welcome:
        return const _Welcome();
      case _Step.goal:
        return _page('What is your goal?', 'We will set your daily calories for it.', [
          for (final (g, t, s, ic) in [
            (Goal.lose, 'Lose weight', 'Eat a little less, keep the protein up', Icons.trending_down_rounded),
            (Goal.keep, 'Stay where I am', 'Eat well and keep your weight', Icons.horizontal_rule_rounded),
            (Goal.gain, 'Gain weight or muscle', 'Eat a little more, with more protein', Icons.trending_up_rounded),
          ])
            ChoiceCard(
              key: Key('goal_${g.name}'),
              title: t,
              sub: s,
              icon: ic,
              selected: _p.goal == g,
              onTap: () => setState(() => _p.goal = g),
            ),
        ]);
      case _Step.sex:
        return _page('Your body', 'Men and women burn calories a bit differently, so this makes your plan more exact.', [
          ChoiceCard(key: const Key('sex_female'), title: 'Female', selected: _p.sex == Sex.female, onTap: () => setState(() => _p.sex = Sex.female)),
          ChoiceCard(key: const Key('sex_male'), title: 'Male', selected: _p.sex == Sex.male, onTap: () => setState(() => _p.sex = Sex.male)),
        ]);
      case _Step.age:
        return _page('How old are you?', 'Spoonly is made for adults, 18 and over.', [
          _BigNumber('${_p.age}', 'years'),
          Slider(
            key: const Key('age_slider'),
            value: _p.age.toDouble(),
            min: 18,
            max: 90,
            divisions: 72,
            onChanged: (v) => setState(() => _p.age = v.round()),
          ),
        ]);
      case _Step.height:
        return _page('How tall are you?', '', [
          _UnitSwitch(imperial: _p.imperial, onChanged: (v) => setState(() => _p.imperial = v)),
          const SizedBox(height: 20),
          _BigNumber(Units.height(_p.heightCm, _p.imperial), ''),
          Slider(
            key: const Key('height_slider'),
            value: _p.heightCm.clamp(130, 220),
            min: 130,
            max: 220,
            divisions: _p.imperial ? 35 : 90,
            onChanged: (v) => setState(() => _p.heightCm = v),
          ),
        ]);
      case _Step.weight:
        return _weightPage('What do you weigh now?', 'You can change this any time.', _p.weightKg, 35, 250, (v) => _p.weightKg = v, 'weight_slider');
      case _Step.goalWeight:
        final lo = _p.goal == Goal.lose ? _minGoalKg : _p.weightKg;
        final hi = _p.goal == Goal.lose ? _p.weightKg : _p.weightKg * 1.4;
        return _weightPage(
          'What is your goal weight?',
          _p.goal == Goal.lose ? 'We keep your goal in a healthy range for your height.' : 'Pick a weight you would like to reach.',
          _p.goalWeightKg.clamp(lo, hi),
          lo,
          hi,
          (v) => _p.goalWeightKg = v,
          'goal_slider',
        );
      case _Step.activity:
        return _page('How active are you?', 'Most people pick a lower level than they think. That is fine.', [
          for (final (a, t, s) in [
            (Activity.low, 'Mostly sitting', 'Desk work, little walking'),
            (Activity.light, 'A bit active', 'Walks, or exercise 1 to 3 times a week'),
            (Activity.moderate, 'Active', 'Exercise 3 to 5 times a week'),
            (Activity.high, 'Very active', 'Hard exercise most days, or a physical job'),
          ])
            ChoiceCard(key: Key('act_${a.name}'), title: t, sub: s, selected: _p.activity == a, onTap: () => setState(() => _p.activity = a)),
        ]);
      case _Step.pace:
        final lose = _p.goal == Goal.lose;
        String label(double kg) => _p.imperial ? '${(kg * Units.lbPerKg).toStringAsFixed(1)} lb a week' : '${kg.toStringAsFixed(2)} kg a week';
        return _page(lose ? 'How fast do you want to lose?' : 'How fast do you want to gain?', 'Slow and steady is easier to keep.', [
          for (final (kg, t) in [(0.25, 'Gentle'), (0.5, 'Steady (most people)'), (0.75, 'Faster')])
            ChoiceCard(
              key: Key('pace_$kg'),
              title: t,
              sub: label(kg),
              selected: (_p.kgPerWeek - kg).abs() < 0.01,
              onTap: () => setState(() => _p.kgPerWeek = kg),
            ),
        ]);
      case _Step.halal:
        return _page('Do you eat halal?', 'If you do, Spoonly also checks the ingredients of packaged food you scan. You can change this later.', [
          ChoiceCard(
            key: const Key('halal_yes'),
            title: 'Yes, show a halal check',
            icon: Icons.verified_rounded,
            selected: _halal,
            onTap: () => setState(() => _halal = true),
          ),
          ChoiceCard(
            key: const Key('halal_no'),
            title: 'No thanks',
            icon: Icons.close_rounded,
            selected: !_halal,
            onTap: () => setState(() => _halal = false),
          ),
        ]);
      case _Step.plan:
        return _PlanReveal(profile: _p);
    }
  }

  Widget _weightPage(String title, String sub, double kg, double lo, double hi, void Function(double) set, String key) {
    final step = _p.imperial ? 1 / Units.lbPerKg : 0.5;
    final divisions = ((hi - lo) / step).round().clamp(1, 1000);
    return _page(title, sub, [
      _UnitSwitch(imperial: _p.imperial, onChanged: (v) => setState(() => _p.imperial = v)),
      const SizedBox(height: 20),
      _BigNumber(Units.weight(kg, _p.imperial, digits: _p.imperial ? 0 : 1), ''),
      Slider(key: Key(key), value: kg.clamp(lo, hi), min: lo, max: hi, divisions: divisions, onChanged: (v) => setState(() => set(v))),
    ]);
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(26, 30, 26, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(gradient: SP.gradient, borderRadius: BorderRadius.circular(14)),
              child: const Icon(Icons.restaurant_rounded, color: Colors.white),
            ),
            const SizedBox(width: 10),
            const Text('Spoonly', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          ],
        ),
        const Spacer(),
        const _PhotoCardArt(),
        const Spacer(),
        const Text('Snap your food.\nSee your calories.', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, height: 1.08)),
        const SizedBox(height: 12),
        const Text(
          'Take a photo of any meal. Spoonly counts the calories, protein, carbs and fat in seconds.',
          style: TextStyle(fontSize: 16, color: SP.muted, height: 1.4),
        ),
        const SizedBox(height: 10),
        const Text(
          'Calories are estimates to guide you. Spoonly is not medical advice.',
          style: TextStyle(fontSize: 12.5, color: SP.muted, height: 1.4),
        ),
        const SizedBox(height: 6),
      ],
    ),
  );
}

/// A drawn phone card showing a meal estimate. No people in the art.
class _PhotoCardArt extends StatelessWidget {
  const _PhotoCardArt();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 270,
        padding: const EdgeInsets.all(16),
        decoration: SP.card(radius: 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.asset(
                'assets/demo/bowl.jpg',
                height: 170,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(height: 170, color: SP.soft),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Chicken rice bowl', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.local_fire_department_rounded, size: 18, color: SP.orange),
                          Text(' 563 kcal', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [_Pill('Protein 43g', SP.protein), _Pill('Carbs 53g', SP.carbs), _Pill('Fat 19g', SP.fat)],
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.text, this.color);
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(100)),
    child: Text(text, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: color)),
  );
}

class _BigNumber extends StatelessWidget {
  const _BigNumber(this.value, this.unit);
  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: value, style: const TextStyle(fontSize: 56, fontWeight: FontWeight.w800)),
            if (unit.isNotEmpty) TextSpan(text: '  $unit', style: const TextStyle(fontSize: 18, color: SP.muted, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    ),
  );
}

class _UnitSwitch extends StatelessWidget {
  const _UnitSwitch({required this.imperial, required this.onChanged});
  final bool imperial;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget seg(String t, bool v) => Expanded(
      child: GestureDetector(
        onTap: () => onChanged(v),
        child: Container(
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: imperial == v ? SP.ink : Colors.transparent, borderRadius: BorderRadius.circular(12)),
          child: Text(t, style: TextStyle(fontWeight: FontWeight.w800, color: imperial == v ? Colors.white : SP.muted)),
        ),
      ),
    );
    return Center(
      child: Container(
        width: 220,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: SP.soft, borderRadius: BorderRadius.circular(15)),
        child: Row(children: [seg('lb / ft', true), seg('kg / cm', false)]),
      ),
    );
  }
}

class _PlanReveal extends StatelessWidget {
  const _PlanReveal({required this.profile});
  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final t = Plan.targets(profile);
    final date = Plan.goalDate(profile);
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 10),
      children: [
        const Text('Your plan is ready', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Text(
          date == null
              ? 'Eat about this much each day to stay where you are.'
              : 'Eat about this much each day to reach ${Units.weight(profile.goalWeightKg, profile.imperial, digits: 0)} by ${months[date.month - 1]} ${date.day}, ${date.year}.',
          style: const TextStyle(fontSize: 15.5, color: SP.muted, height: 1.35),
        ),
        const SizedBox(height: 24),
        Center(
          child: Ring(
            value: 0.72,
            color: SP.ink,
            size: 190,
            stroke: 16,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${t.kcal}', key: const Key('plan_kcal'), style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w800)),
                const Text('kcal a day', style: TextStyle(fontSize: 14, color: SP.muted, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(child: _Target('Protein', '${t.protein}g', SP.protein)),
            const SizedBox(width: 10),
            Expanded(child: _Target('Carbs', '${t.carbs}g', SP.carbs)),
            const SizedBox(width: 10),
            Expanded(child: _Target('Fat', '${t.fat}g', SP.fat)),
          ],
        ),
        const SizedBox(height: 18),
        const Text(
          'This is a guide, not medical advice. If you have a health condition, are pregnant, or have had an eating disorder, please talk to a doctor first.',
          style: TextStyle(fontSize: 12.5, color: SP.muted, height: 1.4),
        ),
      ],
    );
  }
}

class _Target extends StatelessWidget {
  const _Target(this.name, this.value, this.color);
  final String name;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 16),
    decoration: SP.card(radius: 20),
    child: Column(
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(height: 8),
        Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        Text(name, style: const TextStyle(fontSize: 13, color: SP.muted, fontWeight: FontWeight.w600)),
      ],
    ),
  );
}
