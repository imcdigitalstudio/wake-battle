import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import 'alarms.dart';
import 'moves.dart';
import 'store.dart';
import 'system_alarm.dart';
import 'theme.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.store,
    required this.isPro,
    required this.onUpgrade,
  });

  final Store store;
  final bool isPro;
  final VoidCallback onUpgrade;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late TimeOfDay _time = TimeOfDay(
    hour: widget.store.hour,
    minute: widget.store.minute,
  );
  late Move _move = (widget.isPro || widget.store.move.isFree)
      ? widget.store.move
      : Move.armsUp;
  late int _target = _move == widget.store.move
      ? widget.store.target
      : _move.defaultTarget;
  late bool _enabled = widget.store.enabled;

  Future<void> _pickTime() async {
    final t = await showTimePicker(context: context, initialTime: _time);
    if (t != null) setState(() => _time = t);
  }

  Future<bool> _askPermissions() async {
    final needed = <Permission>[
      Permission.notification,
      if (_move.usesCamera) Permission.camera,
      if (_move == Move.walk)
        Platform.isAndroid
            ? Permission.activityRecognition
            : Permission.sensors,
      if (Platform.isAndroid) Permission.scheduleExactAlarm,
    ];
    // iPhone: ask to use Apple's alarms, so it rings even when the app is
    // closed. If the person says no, notifications ring instead.
    if (Platform.isIOS) await SystemAlarm.requestAccess();
    for (final p in needed) {
      final s = await p.request();
      if (!s.isGranted && !s.isLimited) {
        if (!mounted) return false;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Please allow this in Settings, or the alarm may not work.',
            ),
          ),
        );
        return false;
      }
    }
    return true;
  }

  Future<void> _save({required bool enabled}) async {
    if (enabled && !await _askPermissions()) return;
    await widget.store.saveAlarm(
      hour: _time.hour,
      minute: _time.minute,
      move: _move,
      target: _target,
      enabled: enabled,
    );
    await scheduleMainAlarm(widget.store);
    setState(() => _enabled = enabled);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          enabled
              ? 'Alarm set for ${_time.format(context)}'
              : 'Alarm turned off',
        ),
      ),
    );
  }

  String _ringsIn() {
    final now = DateTime.now();
    var t = DateTime(now.year, now.month, now.day, _time.hour, _time.minute);
    if (!t.isAfter(now)) t = t.add(const Duration(days: 1));
    final d = t.difference(now);
    return 'Rings in ${d.inHours} h ${d.inMinutes % 60} min';
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  Map<Move, Color> get _tints => <Move, Color>{
    Move.smile: WB.tint2,
    Move.armsUp: WB.tint,
    Move.stretch: WB.tint,
    Move.walk: Color(0xFFDDF3E8),
    Move.wallPushUps: Color(0xFFE9E3FF),
    Move.squats: Color(0xFFE9E3FF),
    Move.pushUps: Color(0xFFE9E3FF),
  };

  static const _icons = <Move, IconData>{
    Move.smile: Icons.sentiment_very_satisfied_outlined,
    Move.armsUp: Icons.accessibility_new,
    Move.stretch: Icons.self_improvement,
    Move.walk: Icons.directions_walk,
    Move.wallPushUps: Icons.fitness_center,
    Move.squats: Icons.fitness_center,
    Move.pushUps: Icons.fitness_center,
  };

  Widget _timeCard() {
    final parts = _time.format(context).split(' ');
    return GestureDetector(
      onTap: _pickTime,
      child: Container(
        padding: const EdgeInsets.fromLTRB(22, 20, 14, 20),
        decoration: BoxDecoration(
          gradient: WB.gradient,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(color: WB.glow, offset: Offset(0, 10), blurRadius: 24),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          parts.first,
                          style: const TextStyle(
                            fontSize: 56,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        if (parts.length > 1) ...[
                          const SizedBox(width: 6),
                          Text(
                            parts.last,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Text(
                    _enabled ? _ringsIn() : 'Tap to pick a time',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            const Mascot(size: 96),
          ],
        ),
      ),
    );
  }

  Widget _moveRow(Move m) {
    final sel = m == _move;
    final locked = !widget.isPro && !m.isFree;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: locked
            ? widget.onUpgrade
            : () => setState(() {
                _move = m;
                _target = m.defaultTarget;
              }),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: WB.cardBox(selected: sel),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _tints[m],
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(_icons[m], color: WB.text, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m.label,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${m.defaultTarget} ${m.unit} · ${m.isEasy ? 'Easy' : 'Harder'}',
                      style: TextStyle(fontSize: 13, color: WB.muted),
                    ),
                  ],
                ),
              ),
              if (locked)
                Icon(Icons.lock_outline, color: WB.muted, size: 22)
              else
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: sel ? WB.gradient : null,
                    border: sel ? null : Border.all(color: WB.line, width: 2),
                  ),
                  child: sel
                      ? const Icon(Icons.check, size: 16, color: Colors.white)
                      : null,
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final streak = widget.store.streakToday(DateTime.now());
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _greeting(),
                        style: TextStyle(fontSize: 15, color: WB.muted),
                      ),
                      const Text(
                        'Wake-up alarm',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
                  decoration: BoxDecoration(
                    color: WB.card,
                    borderRadius: BorderRadius.circular(100),
                    boxShadow: WB.shadow,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.local_fire_department,
                        color: WB.orange,
                        size: 18,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '$streak',
                        style: TextStyle(
                          color: WB.orange,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _timeCard(),
            const SizedBox(height: 22),
            const Text(
              'Wake-up move',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            for (final m in Move.values) _moveRow(m),
            const SizedBox(height: 8),
            Text(
              'How many ${_move.unit}',
              style: TextStyle(color: WB.muted, fontSize: 13),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              children: [
                for (final n in _move.targetChoices)
                  ChoiceChip(
                    label: Text('$n'),
                    selected: n == _target,
                    onSelected: (_) => setState(() => _target = n),
                    selectedColor: WB.orange,
                    labelStyle: TextStyle(
                      color: n == _target ? Colors.white : WB.text,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            GradientButton(
              label: _enabled ? 'Save alarm' : 'Set alarm',
              onTap: () => _save(enabled: true),
            ),
            if (_enabled)
              TextButton(
                onPressed: () => _save(enabled: false),
                child: Text(
                  'Turn alarm off',
                  style: TextStyle(color: WB.muted),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
