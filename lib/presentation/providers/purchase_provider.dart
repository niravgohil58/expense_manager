import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../core/ads/ads_controller.dart';
import '../../core/preferences/app_preferences.dart';
import '../../core/purchase/purchase_service.dart';

/// Purchase state for the Remove Ads flow.
enum PurchaseState { idle, loading, purchased, error }

/// State management for in-app purchases (specifically "Remove Ads").
class PurchaseProvider extends ChangeNotifier {
  PurchaseProvider({
    required PurchaseService service,
    required AppPreferences prefs,
    required AdsController adsController,
  })  : _service = service,
        _prefs = prefs,
        _adsController = adsController {
    _adsRemoved = _prefs.adsRemoved;
    _purchaseState = _adsRemoved ? PurchaseState.purchased : PurchaseState.idle;

    // Store setup runs after the first frame; refresh price/availability then.
    _service.ready.then((_) {
      if (!_disposed) notifyListeners();
    });

    // Listen for purchase results from the service.
    _sub = _service.purchaseResultStream.listen((event) {
      switch (event) {
        case PurchaseEvent.success:
          _adsRemoved = true;
          _purchaseState = PurchaseState.purchased;
          _adsController.disableAllAds();
          break;
        case PurchaseEvent.cancelled:
          _purchaseState = PurchaseState.idle;
          break;
        case PurchaseEvent.error:
          _purchaseState = PurchaseState.error;
          _errorMessage = 'Purchase failed. Please try again.';
          break;
      }
      notifyListeners();
    });
  }

  final PurchaseService _service;
  final AppPreferences _prefs;
  final AdsController _adsController;
  StreamSubscription<PurchaseEvent>? _sub;

  bool _adsRemoved = false;
  bool _disposed = false;
  PurchaseState _purchaseState = PurchaseState.idle;
  String? _errorMessage;

  /// Whether ads have been permanently removed.
  bool get adsRemoved => _adsRemoved;

  /// Current state of the purchase flow.
  PurchaseState get purchaseState => _purchaseState;

  /// Error message from the last failed purchase, if any.
  String? get errorMessage => _errorMessage;

  /// Store product details (price, title). Null if not yet loaded or unavailable.
  ProductDetails? get removeAdsProduct => _service.removeAdsProduct;

  /// Whether the store is available and the feature is usable.
  bool get isAvailable =>
      (Platform.isAndroid || Platform.isIOS) && _service.storeAvailable;

  /// Initiate a purchase of the "Remove Ads" product.
  Future<void> buyRemoveAds() async {
    if (_adsRemoved) return;

    _purchaseState = PurchaseState.loading;
    _errorMessage = null;
    notifyListeners();

    // The product loads after the first frame; wait for it on early taps.
    await _service.ready;
    final started = await _service.buyRemoveAds();
    if (!started) {
      _purchaseState = PurchaseState.error;
      _errorMessage = 'Could not start the purchase. '
          'Please check that the product is available in the store.';
      notifyListeners();
      return;
    }

    // Safety timeout: if the store never delivers a result (e.g. user
    // dismisses the overlay without the plugin firing an event), reset
    // after 60 seconds so the UI isn't stuck forever.
    Future.delayed(const Duration(seconds: 60), () {
      if (_purchaseState == PurchaseState.loading) {
        debugPrint('[PurchaseProvider] purchase timeout — resetting to idle.');
        _purchaseState = PurchaseState.idle;
        notifyListeners();
      }
    });
  }

  /// Restore past purchases (e.g. after reinstall).
  Future<void> restorePurchases() async {
    _purchaseState = PurchaseState.loading;
    _errorMessage = null;
    notifyListeners();

    await _service.ready;
    await _service.restorePurchases();

    // Give the store stream a moment to deliver results.
    await Future.delayed(const Duration(seconds: 2));

    if (!_adsRemoved) {
      _purchaseState = PurchaseState.idle;
      notifyListeners();
    }
  }

  /// Clear a transient error state (e.g. after showing a SnackBar).
  void clearError() {
    _errorMessage = null;
    _purchaseState = _adsRemoved ? PurchaseState.purchased : PurchaseState.idle;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    super.dispose();
  }
}
