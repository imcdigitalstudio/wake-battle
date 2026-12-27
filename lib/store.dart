import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'analyzer.dart';

/// What the app remembers on the phone. Nothing leaves the phone except the
/// barcode number sent to the food database.
class AppStore {
  AppStore(this._p);
  final SharedPreferences _p;

  static Future<AppStore> load() async => AppStore(await SharedPreferences.getInstance());

  static const freeScansPerDay = 3;

  bool get onboarded => _p.getBool('onboarded') ?? false;
  set onboarded(bool v) => _p.setBool('onboarded', v);

  /// What the user wants checked: halal, vegetarian, vegan, health.
  Set<String> get checks => (_p.getStringList('checks') ?? ['halal', 'health']).toSet();
  set checks(Set<String> v) => _p.setStringList('checks', v.toList());

  bool get proCached => _p.getBool('pro') ?? false;
  set proCached(bool v) => _p.setBool('pro', v);

  String _today() {
    final d = DateTime.now();
    return '${d.year}-${d.month}-${d.day}';
  }

  int get scansToday => _p.getString('scanDay') == _today() ? (_p.getInt('scanCount') ?? 0) : 0;

  int get freeLeft => (freeScansPerDay - scansToday).clamp(0, freeScansPerDay);

  void countScan() {
    final n = scansToday + 1;
    _p.setString('scanDay', _today());
    _p.setInt('scanCount', n);
  }

  int get totalScans => _p.getInt('totalScans') ?? 0;

  List<HistoryItem> get history {
    final raw = _p.getStringList('history') ?? const [];
    final out = <HistoryItem>[];
    for (final s in raw) {
      try {
        out.add(HistoryItem.fromJson(jsonDecode(s) as Map<String, dynamic>));
      } catch (_) {}
    }
    return out;
  }

  void addHistory(Product p) {
    final list = _p.getStringList('history') ?? <String>[];
    final item = HistoryItem(p, DateTime.now());
    list.removeWhere((s) {
      try {
        final o = HistoryItem.fromJson(jsonDecode(s) as Map<String, dynamic>);
        return p.barcode.isNotEmpty && o.product.barcode == p.barcode;
      } catch (_) {
        return true;
      }
    });
    list.insert(0, jsonEncode(item.toJson()));
    if (list.length > 200) list.removeRange(200, list.length);
    _p.setStringList('history', list);
    _p.setInt('totalScans', totalScans + 1);
  }

  void clearHistory() => _p.remove('history');
}

class HistoryItem {
  HistoryItem(this.product, this.at);
  final Product product;
  final DateTime at;

  Map<String, dynamic> toJson() => {'p': product.toJson(), 'at': at.toIso8601String()};
  factory HistoryItem.fromJson(Map<String, dynamic> j) =>
      HistoryItem(Product.fromJson((j['p'] as Map).cast<String, dynamic>()), DateTime.parse(j['at'] as String));
}
