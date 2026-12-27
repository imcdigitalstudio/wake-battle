import 'package:material_ui/material_ui.dart';

import '../analyzer.dart';
import '../app_state.dart';
import '../rules.dart';
import '../theme.dart';
import 'photo_screen.dart';
import 'widgets.dart';

class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key, required this.report});
  final Report report;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _in = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))..forward();
  bool _showIngredients = false;

  @override
  void dispose() {
    _in.dispose();
    super.dispose();
  }

  Widget _appear(int i, Widget child) {
    final a = CurvedAnimation(parent: _in, curve: Interval((i * 0.12).clamp(0, 0.7), 1, curve: Curves.easeOutCubic));
    return AnimatedBuilder(
      animation: a,
      builder: (context, c) => Opacity(
        opacity: a.value,
        child: Transform.translate(offset: Offset(0, 24 * (1 - a.value)), child: c),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.report;
    final p = r.product;
    final checks = AppScope.of(context).store.checks;
    final wantVeg = checks.contains('vegetarian') || checks.contains('vegan');
    final wantHealth = checks.contains('health');
    var i = 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Result')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 34),
          children: [
            _appear(i++, _ProductHeader(product: p)),
            const SizedBox(height: 14),
            _appear(i++, _HalalCard(report: r)),
            if (r.halal == HalalVerdict.unknown) ...[
              const SizedBox(height: 12),
              BigButton(
                label: 'Take a photo of the ingredients',
                icon: Icons.photo_camera_rounded,
                onTap: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const PhotoScreen())),
              ),
            ],
            if (wantVeg || r.veg == VegVerdict.notVegetarian) ...[
              const SizedBox(height: 12),
              _appear(i++, _VegCard(report: r, vegan: checks.contains('vegan'))),
            ],
            if (wantHealth) ...[
              const SizedBox(height: 12),
              _appear(i++, _HealthCard(report: r)),
            ],
            if (r.notes.isNotEmpty || r.safe.isNotEmpty) ...[
              const SizedBox(height: 12),
              _appear(i++, _NotesCard(report: r)),
            ],
            if (r.additives.isNotEmpty) ...[
              const SizedBox(height: 12),
              _appear(
                i++,
                _Section(
                  title: 'Additives',
                  icon: Icons.science_rounded,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [for (final a in r.additives) Pill(a, color: PP.ink, soft: PP.graySoft)],
                  ),
                ),
              ),
            ],
            if (p.ingredients.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              _Section(
                title: 'Ingredients',
                icon: Icons.list_alt_rounded,
                trailing: TextButton(
                  onPressed: () => setState(() => _showIngredients = !_showIngredients),
                  child: Text(_showIngredients ? 'Hide' : 'Show'),
                ),
                child: _showIngredients
                    ? Text(p.ingredients, style: const TextStyle(fontSize: 14.5, height: 1.45, color: PP.ink))
                    : const SizedBox.shrink(),
              ),
            ],
            const SizedBox(height: 18),
            Text(
              'LabelLight reads the label and checks it against a list of ingredients. It is not a fatwa and can be wrong. '
              'When in doubt, look for a trusted halal mark or ask the maker.'
              '${p.source == 'barcode' ? ' Product data from Open Food Facts (openfoodfacts.org), shared under the Open Database License.' : ''}'
              '${p.source == 'demo' ? ' This is a made-up example product.' : ''}',
              style: const TextStyle(fontSize: 12.5, color: PP.muted, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductHeader extends StatelessWidget {
  const _ProductHeader({required this.product});
  final Product product;

  @override
  Widget build(BuildContext context) {
    final src = switch (product.source) {
      'barcode' => 'Barcode ${product.barcode}',
      'photo' => 'From your photo',
      'typed' => 'Typed by you',
      _ => 'Example',
    };
    return Row(
      children: [
        ProductPicture(product: product, size: 76),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(product.name, maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, height: 1.15)),
              if (product.brand.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(product.brand, style: const TextStyle(fontSize: 14.5, color: PP.muted, fontWeight: FontWeight.w600)),
              ],
              const SizedBox(height: 6),
              Pill(src, color: PP.muted, soft: PP.graySoft),
            ],
          ),
        ),
      ],
    );
  }
}

class _HalalCard extends StatelessWidget {
  const _HalalCard({required this.report});
  final Report report;

  @override
  Widget build(BuildContext context) {
    final r = report;
    final look = VerdictLook.halal(r.halal);
    final sub = switch (r.halal) {
      HalalVerdict.notHalal => r.haramHits.length == 1
          ? 'It has ${r.haramHits.first.rule.name.toLowerCase()}.'
          : 'It has ${r.haramHits.length} haram ingredients.',
      HalalVerdict.doubtful => r.doubtfulHits.length == 1
          ? '1 ingredient needs a check.'
          : '${r.doubtfulHits.length} ingredients need a check.',
      HalalVerdict.noneFound => 'We found nothing haram or doubtful on the label.',
      HalalVerdict.certified => 'The pack shows a halal mark.',
      HalalVerdict.unknown => 'We have no ingredients for this product yet.',
    };
    return Container(
      key: const Key('halal_card'),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: look.color.withValues(alpha: 0.5), width: 2),
        boxShadow: [BoxShadow(color: look.color.withValues(alpha: 0.18), blurRadius: 24, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
            decoration: BoxDecoration(color: look.soft, borderRadius: const BorderRadius.vertical(top: Radius.circular(24))),
            child: Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(color: look.color, shape: BoxShape.circle),
                  child: Icon(look.icon, color: Colors.white, size: 34),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('HALAL CHECK', style: TextStyle(fontSize: 12, letterSpacing: 1.2, fontWeight: FontWeight.w800, color: PP.muted)),
                      const SizedBox(height: 2),
                      Text(look.title, style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900, color: look.color, height: 1.1)),
                      const SizedBox(height: 3),
                      Text(sub, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (r.hits.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: Column(children: [for (final h in r.hits) _HitRow(hit: h, certified: r.halal == HalalVerdict.certified)]),
            ),
          if (r.halal == HalalVerdict.certified && r.hits.isNotEmpty)
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 0, 18, 14),
              child: Text('The halal mark means a certifier checked these ingredients.',
                  style: TextStyle(fontSize: 13, color: PP.muted)),
            ),
        ],
      ),
    );
  }
}

class _HitRow extends StatelessWidget {
  const _HitRow({required this.hit, this.certified = false});
  final Hit hit;
  final bool certified;

  @override
  Widget build(BuildContext context) {
    final bad = hit.rule.halal == Halal.haram;
    final color = certified ? PP.green : bad ? PP.red : PP.amber;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 3),
            width: 12,
            height: 12,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(hit.rule.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    Text('"${hit.found}"', style: const TextStyle(fontSize: 13, color: PP.muted)),
                  ],
                ),
                const SizedBox(height: 3),
                Text(hit.rule.why, style: const TextStyle(fontSize: 14, height: 1.35, color: PP.ink)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VegCard extends StatelessWidget {
  const _VegCard({required this.report, required this.vegan});
  final Report report;
  final bool vegan;

  @override
  Widget build(BuildContext context) {
    final look = VerdictLook.veg(report.veg);
    final reasons = report.vegReasons.map((h) => h.rule.name).toSet().toList();
    return _Section(
      title: 'Vegetarian and vegan',
      icon: Icons.eco_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Pill(look.title, color: look.color, soft: look.soft, icon: look.icon),
          if (reasons.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              '${report.veg == VegVerdict.unsure ? 'Could be from animals' : 'Because of'}: ${reasons.join(', ')}.',
              style: const TextStyle(fontSize: 14.5, height: 1.35),
            ),
          ],
        ],
      ),
    );
  }
}

class _HealthCard extends StatelessWidget {
  const _HealthCard({required this.report});
  final Report report;

  static Color gradeColor(String g) => switch (g) {
    'A' => const Color(0xFF038141),
    'B' => const Color(0xFF85BB2F),
    'C' => const Color(0xFFE5B800),
    'D' => const Color(0xFFEE8100),
    'E' => const Color(0xFFE63E11),
    _ => PP.gray,
  };

  @override
  Widget build(BuildContext context) {
    final r = report;
    if (r.nutrients.isEmpty) {
      return const _Section(
        title: 'Health',
        icon: Icons.favorite_rounded,
        child: Text('Scan the barcode to see sugar, salt, fat and calories.', style: TextStyle(fontSize: 14.5, color: PP.muted)),
      );
    }
    final g = r.healthGrade;
    final word = switch (g) {
      'A' => 'Great choice',
      'B' => 'Good choice',
      'C' => 'OK sometimes',
      'D' => 'Treat, not every day',
      'E' => 'Best kept rare',
      _ => 'Health',
    };
    return _Section(
      key: const Key('health_card'),
      title: 'Health',
      icon: Icons.favorite_rounded,
      child: Column(
        children: [
          if (g.isNotEmpty)
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(color: gradeColor(g), borderRadius: BorderRadius.circular(14)),
                  alignment: Alignment.center,
                  child: Text(g, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(word, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                      Text(r.product.nova == 4 ? 'Ultra-processed food' : 'Per 100 ${r.product.isDrink ? 'ml' : 'g'}',
                          style: const TextStyle(fontSize: 13.5, color: PP.muted)),
                    ],
                  ),
                ),
              ],
            ),
          const SizedBox(height: 10),
          for (final n in r.nutrients) _NutrientLine(row: n),
        ],
      ),
    );
  }
}

class _NutrientLine extends StatelessWidget {
  const _NutrientLine({required this.row});
  final NutrientRow row;

  @override
  Widget build(BuildContext context) {
    final (color, word) = switch (row.level) {
      Level.low => (PP.green, 'Low'),
      Level.medium => (PP.amber, 'Medium'),
      Level.high => (PP.red, 'High'),
    };
    final v = row.value >= 100 || row.value == row.value.roundToDouble()
        ? row.value.round().toString()
        : row.value.toStringAsFixed(1);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 10),
          Expanded(child: Text(row.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
          Text('$v ${row.unit}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(width: 10),
          SizedBox(width: 64, child: Text(word, textAlign: TextAlign.right, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: color))),
        ],
      ),
    );
  }
}

class _NotesCard extends StatelessWidget {
  const _NotesCard({required this.report});
  final Report report;

  @override
  Widget build(BuildContext context) {
    return _Section(
      title: 'Good to know',
      icon: Icons.lightbulb_rounded,
      child: Column(
        children: [
          for (final h in report.safe) _NoteLine(icon: Icons.check_rounded, color: PP.green, title: h.rule.name, text: h.rule.why),
          for (final h in report.notes) _NoteLine(icon: Icons.info_outline_rounded, color: PP.blue, title: h.rule.name, text: h.rule.why),
        ],
      ),
    );
  }
}

class _NoteLine extends StatelessWidget {
  const _NoteLine({required this.icon, required this.color, required this.title, required this.text});
  final IconData icon;
  final Color color;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Text.rich(TextSpan(children: [
            TextSpan(text: '$title. ', style: const TextStyle(fontWeight: FontWeight.w800)),
            TextSpan(text: text),
          ]), style: const TextStyle(fontSize: 14, height: 1.35)),
        ),
      ],
    ),
  );
}

class _Section extends StatelessWidget {
  const _Section({super.key, required this.title, required this.icon, required this.child, this.trailing});
  final String title;
  final IconData icon;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
      decoration: PP.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: PP.green),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
              const Spacer(),
              ?trailing,
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}
