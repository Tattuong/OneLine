import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';

import '../constants/iap_constants.dart';
import 'app_store.dart';
import 'iap_config_service.dart';

class BillingService extends ChangeNotifier {
  final AppStore store;
  final IapConfigService config = IapConfigService();
  InAppPurchase? _iap;
  StreamSubscription<List<PurchaseDetails>>? _subscription;
  Future<void> _events = Future.value();
  List<ProductDetails> products = [];
  bool available = false;
  bool loading = false;
  bool pending = false;
  String? message;

  BillingService(this.store);
  bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  bool get canBuy => available && !config.isBillingDisabled;

  Future<void> init() async {
    if (!supported || loading) return;
    loading = true;
    notifyListeners();
    try {
      _iap = InAppPurchase.instance;
      // Subscribe before requesting product details so pending transactions
      // delivered on startup cannot be lost.
      _subscription ??= _iap!.purchaseStream.listen(
        (purchases) {
          _events = _events.then((_) => _handle(purchases));
        },
        onError: (Object error) {
          message = 'The store could not connect. Please try again.';
          pending = false;
          notifyListeners();
        },
      );
      await config.fetch();
      available = await _iap!.isAvailable();
      if (canBuy) {
        final result = await _iap!.queryProductDetails(
          IapConstants.allProductIds.toSet(),
        );
        products = result.productDetails
          ..sort(
            (a, b) => IapConstants.allProductIds
                .indexOf(a.id)
                .compareTo(IapConstants.allProductIds.indexOf(b.id)),
          );
        if (result.error != null) {
          message = 'The store could not load prices. Please try again.';
        }
      }
    } catch (_) {
      message =
          'Purchases are unavailable right now. You can still earn stars.';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> _handle(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      if (purchase.status == PurchaseStatus.pending) {
        pending = true;
        notifyListeners();
        continue;
      }
      if (purchase.status == PurchaseStatus.canceled ||
          purchase.status == PurchaseStatus.error) {
        pending = false;
        message = purchase.status == PurchaseStatus.canceled
            ? 'Purchase canceled.'
            : 'Purchase failed. Please try again.';
        if (purchase.pendingCompletePurchase) {
          try {
            await _iap!.completePurchase(purchase);
          } catch (_) {
            /* Retry at startup. */
          }
        }
        notifyListeners();
        continue;
      }
      try {
        final id =
            purchase.purchaseID ??
            purchase.verificationData.serverVerificationData;
        final added = await store.fulfillPurchase(
          transactionId: id,
          productId: purchase.productID,
        );
        // The local fulfillment commit completes before consuming. Replayed callbacks are
        // idempotent because the receipt ID is saved with the wallet credit.
        if (defaultTargetPlatform == TargetPlatform.android &&
            IapConstants.coinPackIds.contains(purchase.productID)) {
          final android = _iap!
              .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
          final result = await android.consumePurchase(purchase);
          if (result.responseCode != BillingResponse.ok &&
              result.responseCode != BillingResponse.itemNotOwned) {
            throw StateError('Could not consume purchase');
          }
        }
        if (purchase.pendingCompletePurchase) {
          await _iap!.completePurchase(purchase);
        }
        message = added > 0 ? '+$added stars' : 'Purchases restored.';
      } catch (_) {
        message =
            'Your purchase is saved by the store. Reopen the app to retry delivery.';
      }
      pending = false;
      notifyListeners();
    }
  }

  Future<void> buy(ProductDetails product) async {
    if (!canBuy || pending) return;
    pending = true;
    message = null;
    notifyListeners();
    try {
      final param = PurchaseParam(productDetails: product);
      final started = product.id == IapConstants.removeAdsProductId
          ? await _iap!.buyNonConsumable(purchaseParam: param)
          : await _iap!.buyConsumable(purchaseParam: param, autoConsume: false);
      if (!started) pending = false;
    } catch (_) {
      pending = false;
      message = 'Purchase could not start. Please try again.';
    }
    notifyListeners();
  }

  Future<void> restore() async {
    if (!available) {
      message = 'Connect to the store to restore purchases.';
      notifyListeners();
      return;
    }
    try {
      await _iap!.restorePurchases();
      message = 'Restore requested. Spent star packs cannot be restored.';
    } catch (_) {
      message = 'Could not restore purchases. Please try again.';
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
