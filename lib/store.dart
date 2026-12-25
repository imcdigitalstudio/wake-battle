import 'dart:async';

import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:material_ui/material_ui.dart';

import 'catalog.dart';
import 'state.dart';

/// In-app purchases. Coin packs are used up; everything else is kept forever.
class Store extends ChangeNotifier {
  Store(this.state);
  final GameState state;
  InAppPurchase get _iap => InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _sub;
  final Map<String, ProductDetails> products = {};
  bool available = false;
  String? message;
  bool busy = false;

  Future<void> init() async {
    if (demoMode) return;
    try {
      available = await _iap.isAvailable();
      if (!available) return;
      _sub = _iap.purchaseStream.listen(_onPurchases, onError: (_) {});
      final res = await _iap.queryProductDetails(Products.all);
      for (final p in res.productDetails) {
        products[p.id] = p;
      }
      notifyListeners();
    } catch (e) {
      available = false;
      debugPrint('store off: $e');
    }
  }

  String price(String id, String fallback) => products[id]?.price ?? fallback;

  Future<void> buy(String id) async {
    final p = products[id];
    if (!available || p == null) {
      message = 'The shop is not ready yet. Please try again later.';
      notifyListeners();
      return;
    }
    busy = true;
    notifyListeners();
    try {
      final param = PurchaseParam(productDetails: p);
      if (Products.consumable.contains(id)) {
        await _iap.buyConsumable(purchaseParam: param);
      } else {
        await _iap.buyNonConsumable(purchaseParam: param);
      }
    } catch (_) {
      busy = false;
      message = 'Something went wrong. Please try again.';
      notifyListeners();
    }
  }

  Future<void> restore() async {
    if (!available) {
      message = 'The shop is not ready yet. Please try again later.';
      notifyListeners();
      return;
    }
    message = 'Checking your purchases...';
    notifyListeners();
    try {
      await _iap.restorePurchases();
    } catch (_) {}
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      if (p.status == PurchaseStatus.purchased || p.status == PurchaseStatus.restored) {
        // Coin packs are never given twice by a restore.
        if (!(p.status == PurchaseStatus.restored && Products.consumable.contains(p.productID))) {
          await state.grant(p.productID);
        }
        message = p.status == PurchaseStatus.restored ? 'Your purchases are back.' : 'Thank you! It is yours now.';
      } else if (p.status == PurchaseStatus.error) {
        message = 'The purchase did not go through.';
      } else if (p.status == PurchaseStatus.canceled) {
        message = null;
      }
      if (p.pendingCompletePurchase) {
        await _iap.completePurchase(p);
      }
    }
    busy = false;
    notifyListeners();
  }

  void clearMessage() {
    message = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
