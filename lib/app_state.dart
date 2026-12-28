import 'package:material_ui/material_ui.dart';

import 'ai.dart';
import 'barcode.dart';
import 'demo.dart';
import 'models.dart';
import 'purchases.dart';
import 'screens/paywall_screen.dart';
import 'store.dart';

/// Everything the screens share.
class AppState extends ChangeNotifier {
  AppState(this.store, {MealAi? ai, Barcodes? barcodes})
    : ai = ai ?? MealAi(),
      barcodes = barcodes ?? Barcodes() {
    this.ai.online = store.onlineAi != false;
  }

  final AppStore store;
  final MealAi ai;
  final Barcodes barcodes;
  final purchases = Purchases.instance;

  /// Builds for store pictures and Reels: --dart-define=DEMO=true
  static const demo = bool.fromEnvironment('DEMO');

  static Future<AppState> load() async {
    final s = await AppStore.load();
    final app = AppState(s);
    if (demo) app.seedDemo();
    return app;
  }

  /// The day the home screen shows.
  DateTime day = _dateOnly(DateTime.now());

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  bool get isPro => purchases.isPro;

  Future<void> startStore() async {
    purchases.onChange = () {
      store.proCached = purchases.isPro;
      notifyListeners();
    };
    await purchases.init(cachedPro: store.proCached);
  }

  void changed() => notifyListeners();

  void pickDay(DateTime d) {
    day = _dateOnly(d);
    notifyListeners();
  }

  List<Meal> get meals => store.mealsOn(day);
  Targets get targets => store.targets;

  double get eatenKcal => meals.fold(0, (s, m) => s + m.kcal);
  double get eatenProtein => meals.fold(0, (s, m) => s + m.protein);
  double get eatenCarbs => meals.fold(0, (s, m) => s + m.carbs);
  double get eatenFat => meals.fold(0, (s, m) => s + m.fat);

  String newId() => DateTime.now().microsecondsSinceEpoch.toString();

  void logMeal(Meal m) {
    store.saveMeal(m);
    notifyListeners();
  }

  void deleteMeal(Meal m) {
    store.deleteMeal(m);
    notifyListeners();
  }

  /// Time for a new meal on the day being shown: now for today, noon otherwise.
  DateTime timeForNewMeal() {
    final now = DateTime.now();
    if (_dateOnly(now) == day) return now;
    return DateTime(day.year, day.month, day.day, 12);
  }

  /// True when the user may use an AI scan now. Shows Pro when the free
  /// scans for today are used up.
  Future<bool> canUseAi(BuildContext context) async {
    if (isPro || demo || store.aiLeft > 0) return true;
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PaywallScreen(reason: PaywallReason.limit)));
    return isPro;
  }

  /// Asks once before the first meal goes to the online AI (Apple asks apps
  /// to get a clear yes before sending data to an outside AI). True when the
  /// online AI may be used now; false means the phone scan or the food list.
  Future<bool> askOnlineAi(BuildContext context) async {
    if (demo || ai.url.isEmpty) return false;
    final known = store.onlineAi;
    if (known != null) return known;
    final yes = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (d) => AlertDialog(
        key: const Key('online_ai_dialog'),
        title: const Text('Use the online AI scan?'),
        content: const Text(
          'For the best results, Spoonly sends your meal photo or words to Google Gemini AI to count the calories. '
          'Nothing else about you is sent. Spoonly does not keep the photo, and Google does not use it to train its AI.\n\n'
          'You can change this any time in Settings.',
        ),
        actions: [
          TextButton(key: const Key('online_ai_no'), onPressed: () => Navigator.pop(d, false), child: const Text('Phone only')),
          TextButton(key: const Key('online_ai_yes'), onPressed: () => Navigator.pop(d, true), child: const Text('Allow')),
        ],
      ),
    );
    setOnlineAi(yes ?? false);
    return yes ?? false;
  }

  void setOnlineAi(bool v) {
    store.onlineAi = v;
    ai.online = v;
    notifyListeners();
  }

  void countAi() {
    if (!isPro && !demo) store.countAi();
    notifyListeners();
  }

  void seedDemo() {
    store.onboarded = const bool.fromEnvironment('DEMO_ONBOARDED', defaultValue: true);
    store.profile = Demo.profile();
    final now = DateTime.now();
    for (final m in store.mealsOn(now)) {
      store.deleteMeal(m);
    }
    for (final m in Demo.today(now)) {
      store.saveMeal(m);
    }
    // A few earlier days so the streak and the week chart look real.
    for (var i = 1; i <= 11; i++) {
      final d = now.subtract(Duration(days: i));
      if (store.mealsOn(d).isNotEmpty) continue;
      final f = 0.85 + (i % 4) * 0.07;
      for (final m in Demo.today(d)) {
        store.saveMeal(m.copyWith(id: '${m.id}-$i', items: m.items.map((x) => x.scaled(f)).toList()));
      }
    }
    for (final w in Demo.weights(now)) {
      store.logWeight(w.day, w.kg);
    }
  }
}

class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.app, required super.child});
  final AppState app;

  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.app;

  @override
  bool updateShouldNotify(AppScope old) => old.app != app;
}
