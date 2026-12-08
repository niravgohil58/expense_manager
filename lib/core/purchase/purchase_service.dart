import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import '../preferences/app_preferences.dart';
import '../diagnostics/crash_reporter.dart';
import 'purchase_constants.dart';
import 'remove_ads_entitlement.dart';

/// Events emitted by [PurchaseService] after a purchase attempt.
enum PurchaseEvent { success, cancelled, error }

/// Low-level wrapper around [InAppPurchase].
///
/// Manages store connection, product queries, purchasing, restoring,
/// and persisting the "ads removed" flag into [AppPreferences].
class PurchaseService {
  PurchaseService({required AppPreferences appPreferences})
      : _prefs = appPreferences;

  final AppPreferences _prefs;
  final InAppPurchase _iap = InAppPurchase.instance;

  StreamSubscription<List<PurchaseDetails>>? _sub;

  /// Resolved product from the store (null until [init] completes).
  ProductDetails? removeAdsProduct;

  /// Broadcast stream that fires a [PurchaseEvent] after each purchase attempt.
  final StreamController<PurchaseEvent> _purchaseResultController =
      StreamController<PurchaseEvent>.broadcast();
  Stream<PurchaseEvent> get purchaseResultStream =>
      _purchaseResultController.stream;

  /// Whether the store is available on this platform.
  bool _storeAvailable = false;
  bool get storeAvailable => _storeAvailable;

  /// Connect to the store and query the "remove_ads" product.
  ///
  /// Safe to call on unsupported platforms (desktop) — silently no-ops.
  Future<void> init() async {
    try {
      await _init();
    } finally {
      if (!_ready.isCompleted) _ready.complete();
    }
  }

  final Completer<void> _ready = Completer<void>();

  /// Completes once [init] has finished (successfully or not).
  Future<void> get ready => _ready.future;

  Future<void> _init() async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      debugPrint('[PurchaseService] init: unsupported platform, skipping.');
      return;
    }

    _storeAvailable = await _iap.isAvailable();
    if (!_storeAvailable) {
      debugPrint('[PurchaseService] init: store not available.');
      return;
    }

    // Listen to purchase updates.
    _sub = _iap.purchaseStream.listen(
      _onPurchaseUpdated,
      onError: (Object error) {
        debugPrint('[PurchaseService] purchaseStream error: $error');
      },
    );

    // Query product details.
    final response = await _iap.queryProductDetails(
      PurchaseConstants.productIds,
    );
    if (response.error != null) {
      debugPrint(
        '[PurchaseService] queryProductDetails error: ${response.error}',
      );
    }
    if (response.productDetails.isNotEmpty) {
      // Cast to List<ProductDetails> so that `firstWhere`'s orElse closure
      // has the correct type (avoids GooglePlayProductDetails subtype error).
      final products = response.productDetails.cast<ProductDetails>();
      removeAdsProduct = products.firstWhere(
        (p) => p.id == PurchaseConstants.removeAdsProductId,
        orElse: () => products.first,
      );
      debugPrint(
        '[PurchaseService] product found: '
        '${removeAdsProduct!.id} — ${removeAdsProduct!.price}',
      );
    } else {
      debugPrint('[PurchaseService] no products found in store.');
    }

    await _syncEntitlementWithStore();
  }

  /// Re-checks Remove Ads ownership with Google Play on every launch.
  ///
  /// Grants it back after a reinstall or data clear, and revokes it after a
  /// refund. iOS is left to the manual Restore button, because an automatic
  /// restore there can prompt for the Apple ID password.
  Future<void> _syncEntitlementWithStore() async {
    if (!Platform.isAndroid) return;
    try {
      final addition = _iap
          .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
      final response = await addition.queryPastPurchases();
      final decision = evaluateRemoveAdsEntitlement(
        queryFailed: response.error != null,
        ownedPurchases: response.pastPurchases,
      );
      debugPrint(
        '[PurchaseService] ownership check: $decision '
        '(error=${response.error?.message})',
      );

      switch (decision) {
        case RemoveAdsEntitlement.grant:
          for (final p in response.pastPurchases) {
            if (p.productID == PurchaseConstants.removeAdsProductId &&
                p.pendingCompletePurchase) {
              await _iap.completePurchase(p);
            }
          }
          if (!_prefs.adsRemoved) {
            await _prefs.setAdsRemoved(true);
            _purchaseResultController.add(PurchaseEvent.success);
          }
        case RemoveAdsEntitlement.revoke:
          if (_prefs.adsRemoved) {
            // Ads come back from the next launch; the current session stays
            // ad-free rather than popping ads in mid-use.
            await _prefs.setAdsRemoved(false);
          }
        case RemoveAdsEntitlement.keep:
          break;
      }
    } catch (e, st) {
      CrashReporter.recordNonFatal(e, st, reason: 'purchase ownership check');
    }
  }

  /// Initiate purchase of the "Remove Ads" product.
  Future<bool> buyRemoveAds() async {
    final product = removeAdsProduct;
    if (product == null) {
      debugPrint('[PurchaseService] buyRemoveAds: product not loaded.');
      return false;
    }

    final param = PurchaseParam(productDetails: product);
    try {
      return await _iap.buyNonConsumable(purchaseParam: param);
    } catch (e) {
      debugPrint('[PurchaseService] buyRemoveAds error: $e');
      return false;
    }
  }

  /// Trigger a restore of past purchases.
  Future<void> restorePurchases() async {
    if (!_storeAvailable) return;
    await _iap.restorePurchases();
  }

  void _onPurchaseUpdated(List<PurchaseDetails> purchaseDetailsList) {
    for (final purchase in purchaseDetailsList) {
      debugPrint(
        '[PurchaseService] update: '
        'product="${purchase.productID}" status=${purchase.status}',
      );

      switch (purchase.status) {
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          // Only handle success for our specific product.
          if (purchase.productID == PurchaseConstants.removeAdsProductId) {
            _handleSuccessfulPurchase(purchase);
          }
          break;
        case PurchaseStatus.error:
          debugPrint(
            '[PurchaseService] purchase error: ${purchase.error?.message}',
          );
          _purchaseResultController.add(PurchaseEvent.error);
          if (purchase.pendingCompletePurchase) {
            _iap.completePurchase(purchase);
          }
          break;
        case PurchaseStatus.pending:
          debugPrint('[PurchaseService] purchase pending…');
          break;
        case PurchaseStatus.canceled:
          debugPrint('[PurchaseService] purchase cancelled.');
          _purchaseResultController.add(PurchaseEvent.cancelled);
          break;
      }
    }
  }

  Future<void> _handleSuccessfulPurchase(PurchaseDetails purchase) async {
    // Persist the ad-free state.
    await _prefs.setAdsRemoved(true);
    _purchaseResultController.add(PurchaseEvent.success);
    debugPrint('[PurchaseService] ads removed — persisted.');

    // Complete the purchase with the store.
    if (purchase.pendingCompletePurchase) {
      await _iap.completePurchase(purchase);
    }
  }

  /// Clean up subscriptions.
  void dispose() {
    _sub?.cancel();
    _purchaseResultController.close();
  }
}
