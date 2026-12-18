import 'dart:async';

import 'package:alarm/alarm.dart';
import 'package:alarm/utils/alarm_set.dart';
import 'package:material_ui/material_ui.dart';

import 'alarms.dart';
import 'home_screen.dart';
import 'ring_screen.dart';
import 'store.dart';
import 'theme.dart';

final navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    // Show any error on screen, so a problem is never just a blank page.
    ErrorWidget.builder = (d) => _ErrorView(d.exceptionAsString());
    Store store;
    try {
      await Alarm.init().timeout(const Duration(seconds: 8));
      store = await Store.open();
      // Make sure the next alarm is set, for example after the phone restarts.
      if (store.enabled && !await Alarm.isRinging(mainAlarmId)) {
        await scheduleMainAlarm(store);
      }
    } catch (e, st) {
      runApp(_ErrorApp('$e\n\n$st'));
      return;
    }
    runApp(WakeBattleApp(store: store));
  }, (e, st) => runApp(_ErrorApp('$e\n\n$st')));
}

class _ErrorApp extends StatelessWidget {
  const _ErrorApp(this.message);
  final String message;
  @override
  Widget build(BuildContext context) =>
      MaterialApp(debugShowCheckedModeBanner: false, home: Scaffold(body: SafeArea(child: _ErrorView(message))));
}

class _ErrorView extends StatelessWidget {
  const _ErrorView(this.message);
  final String message;
  @override
  Widget build(BuildContext context) => Container(
        color: const Color(0xFFFFF8F0),
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Text('Something went wrong. Please send a screenshot.\n\n$message',
              style: const TextStyle(color: Color(0xFF1D1B26), fontSize: 13, decoration: TextDecoration.none)),
        ),
      );
}

class WakeBattleApp extends StatefulWidget {
  const WakeBattleApp({super.key, required this.store});

  final Store store;

  @override
  State<WakeBattleApp> createState() => _WakeBattleAppState();
}

class _WakeBattleAppState extends State<WakeBattleApp> {
  StreamSubscription<AlarmSet>? _ringing;
  int? _showing;

  @override
  void initState() {
    super.initState();
    _ringing = Alarm.ringing.listen(_onRinging);
  }

  void _onRinging(AlarmSet set) {
    final id = set.containsId(mainAlarmId)
        ? mainAlarmId
        : (set.containsId(awakeCheckId) ? awakeCheckId : null);
    if (id == null || _showing == id) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final nav = navigatorKey.currentState;
      if (nav == null) return;
      _showing = id;
      await nav.push(MaterialPageRoute<void>(
        builder: (_) => RingScreen(store: widget.store, alarmId: id),
      ));
      _showing = null;
      if (mounted) setState(() {}); // refresh the streak on the home screen
    });
  }

  @override
  void dispose() {
    _ringing?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Wake Battle',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      theme: WB.theme(),
      home: HomeScreen(key: ValueKey(_showing), store: widget.store),
    );
  }
}
