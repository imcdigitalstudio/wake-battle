import 'dart:async';
import 'dart:io';

import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_storekit/store_kit_2_wrappers.dart';

/// Store product ids. Make them in App Store Connect with these exact ids,
/// in one subscription group, each with a 3-day free trial.
const yearlyId = 'labellight_yearly';
const monthlyId = 'labellight_monthly';
const productIds = {yearlyId, monthlyId};

/// Talks to the App Store (or Google Play) for LabelLight Pro.
class Purchases {
  Purchases._();
  static final instance = Purchases._();

  InAppPurchase get _iap => InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _sub;
  final Map<String, ProductDetails> products = {};
  bool storeReady = false;
  bool isPro = false;
  void Function()? onChange;

  /// Test builds can turn Pro on: --dart-define=PRO=true
  static const forcePro = bool.fromEnvironment('PRO');

  Future<void> init({bool cachedPro = false}) async {
    isPro = forcePro || cachedPro;
    try {
      storeReady = await _iap.isAvailable().timeout(const Duration(seconds: 6));
      if (!storeReady) return;
      _sub ??= _iap.purchaseStream.listen(_onPurchases);
      final res = await _iap.queryProductDetails(productIds).timeout(const Duration(seconds: 8));
      for (final p in res.productDetails) {
        products[p.id] = p;
      }
      await refreshPro();
    } catch (_) {
      storeReady = false;
    }
    onChange?.call();
  }

  /// Asks the App Store which subscriptions are active right now, so a
  /// cancelled or ended plan turns Pro off again.
  Future<void> refreshPro() async {
    if (forcePro) return;
    if (!Platform.isIOS) return;
    try {
      final now = DateTime.now().millisecondsSinceEpoch;
      final ents = await SK2Transaction.currentEntitlements().timeout(const Duration(seconds: 8));
      isPro = ents.any((t) {
        if (!productIds.contains(t.productId)) return false;
        final exp = int.tryParse(t.expirationDate ?? '');
        return exp == null || exp > now;
      });
    } catch (_) {
      // Keep the last known answer when the store can't be reached.
    }
  }

  String price(String id, String fallback) => products[id]?.price ?? fallback;

  /// Starts the store's buy sheet. Returns a message to show if it can't start.
  Future<String?> buy(String id) async {
    final p = products[id];
    if (p == null) return 'The App Store is not ready yet. Please try again in a minute.';
    try {
      final ok = await _iap.buyNonConsumable(purchaseParam: PurchaseParam(productDetails: p));
      return ok ? null : 'Could not open the App Store.';
    } catch (_) {
      return 'Could not open the App Store.';
    }
  }

  Future<void> restore() async {
    try {
      await _iap.restorePurchases();
      await refreshPro();
    } catch (_) {}
    onChange?.call();
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      if ((p.status == PurchaseStatus.purchased || p.status == PurchaseStatus.restored) &&
          productIds.contains(p.productID)) {
        isPro = true;
      }
      if (p.pendingCompletePurchase) await _iap.completePurchase(p);
    }
    onChange?.call();
  }
}
