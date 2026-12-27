import 'package:material_ui/material_ui.dart';

import 'analyzer.dart';
import 'food_db.dart';
import 'purchases.dart';
import 'screens/paywall_screen.dart';
import 'screens/result_screen.dart';
import 'store.dart';

/// Everything the screens share: saved settings, the food database and Pro.
class AppState extends ChangeNotifier {
  AppState(this.store, {FoodDb? db}) : db = db ?? FoodDb();

  final AppStore store;
  final FoodDb db;
  final purchases = Purchases.instance;

  /// Builds for store pictures and Reels: --dart-define=DEMO=true
  static const demo = bool.fromEnvironment('DEMO');

  static Future<AppState> load() async => AppState(await AppStore.load());

  bool get isPro => purchases.isPro;

  Future<void> startStore() async {
    purchases.onChange = () {
      store.proCached = purchases.isPro;
      notifyListeners();
    };
    await purchases.init(cachedPro: store.proCached);
  }

  void changed() => notifyListeners();

  /// True when the user may scan now. Shows the Pro screen when the free
  /// scans for today are used up.
  Future<bool> canScan(BuildContext context) async {
    if (isPro || store.freeLeft > 0) return true;
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PaywallScreen(reason: PaywallReason.limit)));
    return isPro;
  }

  /// Opens the result for a product, counts the scan and saves it.
  Future<void> showResult(BuildContext context, Product p, {bool replace = false}) async {
    final report = Analyzer.check(p);
    if (p.source != 'demo') {
      if (!isPro) store.countScan();
      store.addHistory(p);
    }
    notifyListeners();
    final route = MaterialPageRoute(builder: (_) => ResultScreen(report: report));
    if (replace) {
      await Navigator.of(context).pushReplacement(route);
    } else {
      await Navigator.of(context).push(route);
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
