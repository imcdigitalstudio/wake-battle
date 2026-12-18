import 'dart:async';

import 'package:in_app_purchase/in_app_purchase.dart';

/// Store product ids. These must be created with the same ids in
/// Google Play Console and App Store Connect, with a 3-day free trial.
const yearlyId = 'wakebattle_yearly';
const monthlyId = 'wakebattle_monthly';

/// Talks to Google Play or the App Store for the subscription.
class Purchases {
  Purchases._();
  static final instance = Purchases._();

  final _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _sub;
  final Map<String, ProductDetails> products = {};
  bool storeReady = false;
  bool isPro = false;
  void Function()? onChange;

  Future<void> init() async {
    try {
      storeReady = await _iap.isAvailable().timeout(const Duration(seconds: 6));
      if (!storeReady) return;
      _sub ??= _iap.purchaseStream.listen(_onPurchases);
      final res = await _iap
          .queryProductDetails({yearlyId, monthlyId})
          .timeout(const Duration(seconds: 8));
      for (final p in res.productDetails) {
        products[p.id] = p;
      }
    } catch (_) {
      storeReady = false;
    }
  }

  String price(String id, String fallback) => products[id]?.price ?? fallback;

  /// Starts the store's buy sheet. Returns a message to show if it can't start.
  Future<String?> buy(String id) async {
    final p = products[id];
    if (p == null) return 'The store is not ready yet. Please try again later.';
    final ok = await _iap.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: p),
    );
    return ok ? null : 'Could not open the store.';
  }

  Future<void> restore() => _iap.restorePurchases();

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      if (p.status == PurchaseStatus.purchased ||
          p.status == PurchaseStatus.restored) {
        isPro = true;
      }
      if (p.pendingCompletePurchase) await _iap.completePurchase(p);
    }
    onChange?.call();
  }
}
