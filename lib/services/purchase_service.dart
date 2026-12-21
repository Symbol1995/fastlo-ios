import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../config/app_config.dart';

enum RestoreResult { restored, none, unavailable }

class PurchaseService extends ChangeNotifier {
  PurchaseService();

  void Function(bool pro)? onPro;

  InAppPurchase get _iap => InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _sub;
  final Map<String, ProductDetails> _products = {};

  bool available = false;
  bool pending = false;
  String? lastError;

  Completer<RestoreResult>? _restoreCompleter;
  bool _restoredSomething = false;

  ProductDetails? product(String id) => _products[id];
  String? priceFor(String id) => _products[id]?.price;

  Future<void> start() async {
    if (_sub != null) return;
    try {
      _sub = _iap.purchaseStream.listen(_onPurchases, onError: (Object error) {
        debugPrint('Fastly IAP stream: $error');
      });
      available = await _iap.isAvailable();
      if (!available) {
        notifyListeners();
        return;
      }
      final response = await _iap.queryProductDetails({
        AppConfig.monthlyProductId,
        AppConfig.yearlyProductId,
      });
      for (final product in response.productDetails) {
        _products[product.id] = product;
      }
      if (kDebugMode && response.notFoundIDs.isNotEmpty) {
        debugPrint('Fastly IAP missing: ${response.notFoundIDs}');
      }
      notifyListeners();
    } catch (error) {
      available = false;
      debugPrint('Fastly IAP start failed: $error');
      notifyListeners();
    }
  }

  Future<bool> buy(String productId) async {
    final product = _products[productId];
    if (!available || product == null) return false;
    try {
      pending = true;
      notifyListeners();
      return await _iap.buyNonConsumable(purchaseParam: PurchaseParam(productDetails: product));
    } catch (error) {
      pending = false;
      lastError = '$error';
      notifyListeners();
      return false;
    }
  }

  Future<RestoreResult> restore() async {
    if (!available) return RestoreResult.unavailable;
    _restoredSomething = false;
    final completer = _restoreCompleter = Completer<RestoreResult>();
    try {
      await _iap.restorePurchases();
    } catch (error) {
      debugPrint('Fastly IAP restore failed: $error');
      _restoreCompleter = null;
      return RestoreResult.unavailable;
    }
    Future<void>.delayed(const Duration(seconds: 4), () {
      if (!completer.isCompleted) {
        completer.complete(_restoredSomething ? RestoreResult.restored : RestoreResult.none);
      }
    });
    return completer.future;
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    const ids = {AppConfig.monthlyProductId, AppConfig.yearlyProductId};
    for (final purchase in list) {
      if (!ids.contains(purchase.productID)) {
        if (purchase.pendingCompletePurchase) {
          try {
            await _iap.completePurchase(purchase);
          } catch (_) {}
        }
        continue;
      }
      switch (purchase.status) {
        case PurchaseStatus.pending:
          pending = true;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          pending = false;
          onPro?.call(true);
          if (purchase.status == PurchaseStatus.restored) _restoredSomething = true;
        case PurchaseStatus.error:
          pending = false;
          lastError = purchase.error?.message;
        case PurchaseStatus.canceled:
          pending = false;
      }
      if (purchase.pendingCompletePurchase) {
        try {
          await _iap.completePurchase(purchase);
        } catch (_) {}
      }
    }
    final completer = _restoreCompleter;
    if (completer != null && !completer.isCompleted && _restoredSomething) {
      completer.complete(RestoreResult.restored);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
