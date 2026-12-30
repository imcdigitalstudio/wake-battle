import 'dart:async';

import 'package:alarm/alarm.dart';
import 'package:alarm/utils/alarm_set.dart';
import 'package:material_ui/material_ui.dart';

import 'alarms.dart';
import 'home_screen.dart';
import 'me_screen.dart';
import 'paywall_screen.dart';
import 'purchases.dart';
import 'ring_screen.dart';
import 'store.dart';
import 'system_alarm.dart';
import 'theme.dart';
import 'week_screen.dart';
import 'welcome_screen.dart';

final navigatorKey = GlobalKey<NavigatorState>();
final messengerKey = GlobalKey<ScaffoldMessengerState>();

/// The tab a link asked for, like wakebattle://open/week from the App Store
/// event. The Week tab shows the wake-up streak.
final linkTab = ValueNotifier<int?>(null);

int? tabForLink(String? name) {
  final uri = Uri.tryParse(name ?? '');
  if (uri == null) return null;
  final words = [uri.host, ...uri.pathSegments].map((w) => w.toLowerCase());
  if (words.contains('week') || words.contains('challenge')) return 1;
  if (words.contains('alarm')) return 0;
  return null;
}

/// A link opens a tab, not a new page. This page closes itself at once.
Route<void> _linkRoute(RouteSettings settings) {
  final tab = tabForLink(settings.name);
  if (tab != null) linkTab.value = tab;
  return PageRouteBuilder<void>(
    settings: settings,
    opaque: false,
    transitionDuration: Duration.zero,
    reverseTransitionDuration: Duration.zero,
    pageBuilder: (context, _, _) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final nav = Navigator.of(context);
        if (nav.canPop()) nav.pop();
      });
      return const SizedBox.shrink();
    },
  );
}

Future<void> main() async {
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    // Show any error on screen, so a problem is never just a blank page.
    ErrorWidget.builder = (d) => _ErrorView(d.exceptionAsString());
    final flutterError = FlutterError.onError;
    FlutterError.onError = (d) {
      SystemAlarm.log('flutter error: ${d.exceptionAsString()}');
      flutterError?.call(d);
    };
    Store store;
    try {
      await SystemAlarm.loadStatus();
      await Alarm.init().timeout(const Duration(seconds: 8));
      store = await Store.open();
      WB.use(store.appStyle);
      // Make sure the next alarm is set, for example after the phone restarts.
      if (store.enabled && !await Alarm.isRinging(mainAlarmId)) {
        await scheduleMainAlarm(store);
      }
    } catch (e, st) {
      runApp(_ErrorApp('$e\n\n$st'));
      return;
    }
    // Talk to the store in the background, so the app opens fast.
    unawaited(Purchases.instance.init());
    runApp(WakeBattleApp(store: store));
  }, (e, st) {
    SystemAlarm.log('dart error: $e\n$st');
    runApp(_ErrorApp('$e\n\n$st'));
  });
}

class _ErrorApp extends StatelessWidget {
  const _ErrorApp(this.message);
  final String message;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    home: Scaffold(body: SafeArea(child: _ErrorView(message))),
  );
}

class _ErrorView extends StatelessWidget {
  const _ErrorView(this.message);
  final String message;
  @override
  Widget build(BuildContext context) => Container(
    color: const Color(0xFFFFF8F0),
    padding: const EdgeInsets.all(20),
    child: SingleChildScrollView(
      child: Text(
        'Something went wrong. Please send a screenshot.\n\n$message',
        style: const TextStyle(
          color: Color(0xFF1D1B26),
          fontSize: 13,
          decoration: TextDecoration.none,
        ),
      ),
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
  StreamSubscription<int>? _systemFired;
  int? _showing;
  int _round = 0;

  @override
  void initState() {
    super.initState();
    _ringing = Alarm.ringing.listen(_onRinging);
    if (SystemAlarm.on) {
      // The iPhone alarm went off and the person opened the app: ring here.
      _systemFired = SystemAlarm.fired.stream.listen((id) {
        SystemAlarm.log('open from alarm id=$id');
        ringNow(id, widget.store);
      });
      unawaited(SystemAlarm.init());
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _tellAboutCrash();
        _askAlarmAccess();
      });
    }
  }

  /// People who set an alarm before this update get Apple's alarm question
  /// once, then the alarm moves to Apple's alarm system.
  /// After the app closed by mistake, say where the report is.
  void _tellAboutCrash() {
    if (!SystemAlarm.lastRingCrashed && !SystemAlarm.hasReport) return;
    messengerKey.currentState?.showSnackBar(
      const SnackBar(
        duration: Duration(seconds: 8),
        content: Text(
          'Wake Battle closed by mistake last time. You can send the crash report from the Me tab.',
        ),
      ),
    );
  }

  Future<void> _askAlarmAccess() async {
    final store = widget.store;
    if (!store.enabled || !store.onboarded) return;
    await SystemAlarm.requestAccess();
    if (!await Alarm.isRinging(mainAlarmId)) await scheduleMainAlarm(store);
  }

  void _onRinging(AlarmSet set) {
    final id = set.containsId(mainAlarmId)
        ? mainAlarmId
        : (set.containsId(awakeCheckId) ? awakeCheckId : null);
    if (id == null || _showing == id) return;
    _showing = id;
    // The app may be sitting still with no new frame coming, so ask for one.
    // Without this the ring screen waited until something else moved.
    WidgetsBinding.instance.addPostFrameCallback((_) => _openRing(id));
    WidgetsBinding.instance.scheduleFrame();
  }

  Future<void> _openRing(int id) async {
    final nav = navigatorKey.currentState;
    if (nav == null) {
      _showing = null;
      return;
    }
    await nav.push(
      MaterialPageRoute<void>(
        builder: (_) => RingScreen(store: widget.store, alarmId: id),
      ),
    );
    _showing = null;
    // Redraw the home screen so the new streak shows.
    if (mounted) setState(() => _round++);
    // If another alarm is ringing now (like the awake check), show it too.
    _onRinging(Alarm.ringing.value);
  }

  @override
  void dispose() {
    _ringing?.cancel();
    _systemFired?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: styleChanged,
      builder: (context, _, _) => MaterialApp(
        key: ValueKey(WB.style),
        title: 'Wake Battle',
        debugShowCheckedModeBanner: false,
        navigatorKey: navigatorKey,
        scaffoldMessengerKey: messengerKey,
        theme: WB.theme(),
        home: AppRoot(key: ValueKey(_round), store: widget.store),
        onGenerateRoute: _linkRoute,
      ),
    );
  }
}

/// Picks the first screens for a new person, then shows the three tabs.
class AppRoot extends StatefulWidget {
  const AppRoot({super.key, required this.store});

  final Store store;

  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> {
  late bool _welcomeDone = widget.store.onboarded;
  // Kept outside the state, so the tab stays the same after a colour change.
  static int _tab = 0;

  bool get _pro => widget.store.pro || Purchases.instance.isPro;

  void _onLink() {
    final tab = linkTab.value;
    if (tab == null) return;
    linkTab.value = null;
    if (mounted) setState(() => _tab = tab);
  }

  @override
  void dispose() {
    linkTab.removeListener(_onLink);
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    linkTab.addListener(_onLink);
    final tab = linkTab.value;
    if (tab != null) {
      _tab = tab;
      linkTab.value = null;
    }
    Purchases.instance.onChange = () async {
      if (Purchases.instance.isPro) await widget.store.setPro(true);
      if (!mounted) return;
      // Close the paywall once the person has paid.
      final nav = Navigator.of(context);
      if (nav.canPop()) nav.popUntil((r) => r.isFirst);
      setState(() {});
    };
  }

  Future<void> _openPaywall() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (c) => PaywallScreen(onClose: () => Navigator.of(c).pop()),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _finishWelcome() async {
    await widget.store.setOnboarded();
    setState(() => _welcomeDone = true);
    if (!_pro) await _openPaywall();
  }

  @override
  Widget build(BuildContext context) {
    if (!_welcomeDone) {
      return WelcomeScreen(store: widget.store, onNext: _finishWelcome);
    }
    final pages = [
      HomeScreen(store: widget.store, isPro: _pro, onUpgrade: _openPaywall),
      WeekScreen(store: widget.store),
      MeScreen(store: widget.store, isPro: _pro, onUpgrade: _openPaywall),
    ];
    return Scaffold(
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        backgroundColor: WB.card,
        indicatorColor: WB.tint,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.alarm_outlined),
            selectedIcon: Icon(Icons.alarm, color: WB.orange),
            label: 'Alarm',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month, color: WB.orange),
            label: 'Week',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person, color: WB.orange),
            label: 'Me',
          ),
        ],
      ),
    );
  }
}
