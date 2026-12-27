import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models.dart';
import '../plan.dart';
import '../theme.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  Future<void> _logWeight(BuildContext context) async {
    final app = AppScope.of(context);
    final p = app.store.profile;
    final c = TextEditingController(text: Units.toDisplayWeight(p.weightKg, p.imperial).toStringAsFixed(1));
    final v = await showDialog<double>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text("Today's weight"),
        content: TextField(
          key: const Key('weight_field'),
          controller: c,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(suffixText: p.imperial ? 'lb' : 'kg'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
          TextButton(
            key: const Key('weight_save'),
            onPressed: () => Navigator.pop(d, double.tryParse(c.text.replaceAll(',', '.'))),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (v == null) return;
    final kg = Units.fromDisplayWeight(v, p.imperial);
    if (kg < 25 || kg > 350) return;
    app.store.logWeight(DateTime.now(), kg);
    app.changed();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final p = app.store.profile;
        final weights = app.store.weights;
        final first = weights.isEmpty ? p.weightKg : weights.first.kg;
        final now = weights.isEmpty ? p.weightKg : weights.last.kg;
        final change = now - first;
        final t = app.targets;
        final today = DateTime.now();
        final days = [for (var i = 6; i >= 0; i--) DateTime(today.year, today.month, today.day).subtract(Duration(days: i))];
        final kcals = [for (final d in days) app.store.mealsOn(d).fold<double>(0, (s, m) => s + m.kcal)];
        final logged = kcals.where((k) => k > 0).toList();
        final avg = logged.isEmpty ? 0 : logged.reduce((a, b) => a + b) / logged.length;
        final date = Plan.goalDate(p);
        final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
        return SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 110),
            children: [
              const Text('Progress', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: SP.card(radius: 26),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Weight now', style: TextStyle(color: SP.muted, fontWeight: FontWeight.w700)),
                              Text(Units.weight(now, p.imperial), key: const Key('weight_now'), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
                              if (weights.length > 1)
                                Text(
                                  '${change <= 0 ? '' : '+'}${Units.weight(change, p.imperial)} since you started',
                                  style: TextStyle(fontWeight: FontWeight.w700, color: (p.goal == Goal.lose ? change <= 0 : change >= 0) ? SP.green : SP.muted),
                                ),
                            ],
                          ),
                        ),
                        FilledButton.icon(
                          key: const Key('log_weight'),
                          style: FilledButton.styleFrom(backgroundColor: SP.ink),
                          onPressed: () => _logWeight(context),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Log'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(height: 170, child: _WeightChart(weights: weights, goalKg: p.goal == Goal.keep ? null : p.goalWeightKg, imperial: p.imperial)),
                    const SizedBox(height: 10),
                    if (date != null)
                      Text('Goal: ${Units.weight(p.goalWeightKg, p.imperial, digits: 0)} by about ${months[date.month - 1]} ${date.day}',
                          style: const TextStyle(color: SP.muted, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: SP.card(radius: 26),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Last 7 days', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                    Text(logged.isEmpty ? 'No meals logged yet' : 'Average ${avg.round()} kcal a day · goal ${t.kcal}',
                        style: const TextStyle(color: SP.muted, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 14),
                    SizedBox(height: 150, child: _Bars(days: days, kcals: kcals, goal: t.kcal.toDouble())),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _Stat(icon: Icons.local_fire_department_rounded, value: '${app.store.streak()}', label: 'day streak')),
                  const SizedBox(width: 10),
                  Expanded(child: _Stat(icon: Icons.calendar_month_rounded, value: '${app.store.loggedDays.length}', label: 'days logged')),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.value, required this.label});
  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: SP.card(radius: 22),
    child: Row(
      children: [
        Icon(icon, color: SP.orange, size: 28),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
            Text(label, style: const TextStyle(color: SP.muted, fontWeight: FontWeight.w600)),
          ],
        ),
      ],
    ),
  );
}

class _WeightChart extends StatelessWidget {
  const _WeightChart({required this.weights, required this.goalKg, required this.imperial});
  final List<WeightEntry> weights;
  final double? goalKg;
  final bool imperial;

  @override
  Widget build(BuildContext context) {
    if (weights.length < 2) {
      return const Center(child: Text('Log your weight a few times to see a chart.', style: TextStyle(color: SP.muted)));
    }
    return CustomPaint(painter: _WeightPainter(weights, goalKg, imperial), size: Size.infinite);
  }
}

class _WeightPainter extends CustomPainter {
  _WeightPainter(this.w, this.goal, this.imperial);
  final List<WeightEntry> w;
  final double? goal;
  final bool imperial;

  @override
  void paint(Canvas canvas, Size size) {
    final vals = w.map((e) => e.kg).toList();
    var lo = vals.reduce(math.min);
    var hi = vals.reduce(math.max);
    if (goal != null) {
      lo = math.min(lo, goal!);
      hi = math.max(hi, goal!);
    }
    final pad = (hi - lo) * 0.12 + 0.5;
    lo -= pad;
    hi += pad;
    const left = 40.0;
    final t0 = w.first.day.millisecondsSinceEpoch.toDouble();
    final t1 = math.max(w.last.day.millisecondsSinceEpoch.toDouble(), t0 + 1);
    Offset pt(WeightEntry e) => Offset(
      left + (e.day.millisecondsSinceEpoch - t0) / (t1 - t0) * (size.width - left - 6),
      size.height - (e.kg - lo) / (hi - lo) * size.height,
    );
    final grid = Paint()
      ..color = SP.line
      ..strokeWidth = 1;
    final tp = TextPainter(textDirection: TextDirection.ltr);
    for (var i = 0; i <= 3; i++) {
      final y = size.height * i / 3;
      canvas.drawLine(Offset(left, y), Offset(size.width, y), grid);
      final v = hi - (hi - lo) * i / 3;
      tp.text = TextSpan(text: Units.toDisplayWeight(v, imperial).round().toString(), style: const TextStyle(color: SP.muted, fontSize: 11, fontFamily: 'Inter'));
      tp.layout();
      tp.paint(canvas, Offset(0, (y - tp.height / 2).clamp(0, size.height - tp.height)));
    }
    if (goal != null) {
      final y = size.height - (goal! - lo) / (hi - lo) * size.height;
      final dash = Paint()
        ..color = SP.green
        ..strokeWidth = 2;
      for (var x = left; x < size.width; x += 10) {
        canvas.drawLine(Offset(x, y), Offset(math.min(x + 5, size.width), y), dash);
      }
    }
    final path = Path()..moveTo(pt(w.first).dx, pt(w.first).dy);
    for (final e in w.skip(1)) {
      path.lineTo(pt(e).dx, pt(e).dy);
    }
    final fill = Path.from(path)
      ..lineTo(pt(w.last).dx, size.height)
      ..lineTo(pt(w.first).dx, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          colors: [SP.orange.withValues(alpha: 0.22), SP.orange.withValues(alpha: 0)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = SP.orange
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(pt(w.last), 5.5, Paint()..color = SP.orange);
    canvas.drawCircle(pt(w.last), 2.5, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_WeightPainter o) => true;
}

class _Bars extends StatelessWidget {
  const _Bars({required this.days, required this.kcals, required this.goal});
  final List<DateTime> days;
  final List<double> kcals;
  final double goal;

  @override
  Widget build(BuildContext context) {
    const names = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final top = math.max(goal * 1.25, kcals.fold<double>(0, math.max));
    return LayoutBuilder(
      builder: (context, c) {
        final h = c.maxHeight - 30;
        return Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: h - goal / top * h,
              child: Container(height: 2, color: SP.green.withValues(alpha: 0.6)),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < days.length; i++)
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          height: math.max(4, kcals[i] / top * h),
                          margin: const EdgeInsets.symmetric(horizontal: 7),
                          decoration: BoxDecoration(
                            color: kcals[i] == 0 ? SP.soft : (kcals[i] > goal * 1.05 ? SP.red : SP.ink),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(names[days[i].weekday - 1], style: const TextStyle(fontSize: 12, color: SP.muted, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}
