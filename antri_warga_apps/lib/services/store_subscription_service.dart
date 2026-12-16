import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import '../models/billing_products.dart';
import 'queue_store.dart';
import 'subscription_service.dart';

/// Local-first entitlement cache in front of [InAppPurchase].
///
/// While the device is online on Android, an active Play subscription refreshes
/// the cache. Offline, the cached expiry keeps the paid ranges available.
/// Store receipts are not verified on a server here; swap this class if you add
/// server-side validation later. The screen only depends on [SubscriptionService].
class StoreSubscriptionService implements SubscriptionService {
  StoreSubscriptionService(this._store, {InAppPurchase? billing})
      : _billing = billing;

  final QueueStore _store;
  final InAppPurchase? _billing;

  final StreamController<SubscriptionStatus> _changes =
      StreamController<SubscriptionStatus>.broadcast();
  final Map<String, ProductDetails> _products = {};

  SubscriptionStatus _status = SubscriptionStatus.inactive;
  StreamSubscription<List<PurchaseDetails>>? _purchaseSub;
  Completer<PurchaseOutcome>? _waiter;
  bool _busy = false;

  bool get _mobileStore {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  InAppPurchase get _iap => _billing ?? InAppPurchase.instance;

  @override
  SubscriptionStatus get status => _status;

  @override
  Stream<SubscriptionStatus> get changes => _changes.stream;

  @override
  String? priceFor(SubscriptionPlan plan) => _products[plan.productId]?.price;

  @override
  Future<void> initialize() async {
    _status = await _readCache();
    if (!_mobileStore) {
      _emit();
      return;
    }
    _purchaseSub = _iap.purchaseStream.listen(
      _onPurchases,
      onError: (Object _, StackTrace _) {},
    );
    final available = await _iap.isAvailable();
    if (!available) {
      _emit();
      return;
    }
    await loadProducts();
    if (defaultTargetPlatform == TargetPlatform.android) {
      await _refreshAndroid();
    }
    _emit();
  }

  @override
  Future<void> loadProducts() async {
    if (!_mobileStore || !await _iap.isAvailable()) return;
    final response = await _iap.queryProductDetails(BillingProducts.ids);
    for (final product in response.productDetails) {
      _products[product.id] = product;
    }
    _emit();
  }

  @override
  Future<PurchaseOutcome> purchase(SubscriptionPlan plan) {
    return _runPurchase(() async {
      final response = await _iap.queryProductDetails({plan.productId});
      if (response.productDetails.isEmpty) return PurchaseOutcome.unavailable;
      final product = response.productDetails.first;
      _products[product.id] = product;
      final started = await _iap.buyNonConsumable(
        purchaseParam: _purchaseParam(product),
      );
      if (!started) return PurchaseOutcome.error;
      return _waitForStore();
    });
  }

  @override
  Future<PurchaseOutcome> restore() {
    return _runPurchase(() async {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final found = await _refreshAndroid();
        if (found == null) return PurchaseOutcome.unavailable;
        return found ? PurchaseOutcome.success : PurchaseOutcome.error;
      }
      await _iap.restorePurchases();
      return _waitForStore(const Duration(seconds: 8));
    });
  }

  @override
  void dispose() {
    _purchaseSub?.cancel();
    _changes.close();
  }

  Future<PurchaseOutcome> _runPurchase(
    Future<PurchaseOutcome> Function() action,
  ) async {
    if (!_mobileStore) return PurchaseOutcome.unavailable;
    if (_busy) return PurchaseOutcome.pending;
    _busy = true;
    try {
      if (!await _iap.isAvailable()) return PurchaseOutcome.unavailable;
      return await action();
    } catch (_) {
      return PurchaseOutcome.error;
    } finally {
      _busy = false;
    }
  }

  PurchaseParam _purchaseParam(ProductDetails product) {
    if (product is GooglePlayProductDetails) {
      final token = _offerToken(product);
      if (token != null) {
        return GooglePlayPurchaseParam(
          productDetails: product,
          offerToken: token,
        );
      }
    }
    return PurchaseParam(productDetails: product);
  }

  String? _offerToken(GooglePlayProductDetails product) {
    final offers = product.productDetails.subscriptionOfferDetails;
    if (offers == null || offers.isEmpty) return null;
    final index = product.subscriptionIndex;
    if (index != null && index >= 0 && index < offers.length) {
      return offers[index].offerToken;
    }
    return offers.first.offerToken;
  }

  Future<bool?> _refreshAndroid() async {
    try {
      final android = _iap.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
      final response = await android.queryPastPurchases();
      if (response.error != null) return null;
      final owned = response.pastPurchases.where(_isOwnedSubscription).toList();
      if (owned.isEmpty) {
        await _clear();
        return false;
      }
      await _grant(_preferredPlan(owned));
      for (final purchase in owned) {
        if (purchase.pendingCompletePurchase) {
          await _iap.completePurchase(purchase);
        }
      }
      return true;
    } catch (_) {
      return null;
    }
  }

  Future<void> _onPurchases(List<PurchaseDetails> purchases) async {
    if (purchases.isEmpty) return;
    for (final purchase in purchases) {
      if (!BillingProducts.ids.contains(purchase.productID)) continue;
      switch (purchase.status) {
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          final plan = SubscriptionPlan.fromProductId(purchase.productID);
          if (plan != null) await _grant(plan);
          _finishWaiter(PurchaseOutcome.success);
        case PurchaseStatus.canceled:
          _finishWaiter(PurchaseOutcome.cancelled);
        case PurchaseStatus.pending:
          _finishWaiter(PurchaseOutcome.pending);
        case PurchaseStatus.error:
          _finishWaiter(PurchaseOutcome.error);
      }
      if (purchase.pendingCompletePurchase) {
        await _iap.completePurchase(purchase);
      }
    }
  }

  bool _isOwnedSubscription(PurchaseDetails purchase) {
    final active = purchase.status == PurchaseStatus.purchased ||
        purchase.status == PurchaseStatus.restored;
    return active && BillingProducts.ids.contains(purchase.productID);
  }

  SubscriptionPlan _preferredPlan(List<PurchaseDetails> owned) {
    final yearly = owned.where(
      (purchase) => purchase.productID == BillingProducts.yearly,
    );
    if (yearly.isNotEmpty) return SubscriptionPlan.yearly;
    return SubscriptionPlan.monthly;
  }

  Future<void> _grant(SubscriptionPlan plan) async {
    _status = SubscriptionStatus(
      plan: plan,
      expiresAt: DateTime.now().add(plan.period),
    );
    await _store.saveSubscription(_status);
    _emit();
  }

  Future<void> _clear() async {
    _status = SubscriptionStatus.inactive;
    await _store.clearSubscription();
    _emit();
  }

  Future<SubscriptionStatus> _readCache() async {
    final saved = (await _store.load()).subscription;
    if (!saved.isActive) {
      if (saved.plan != null || saved.expiresAt != null) {
        await _store.clearSubscription();
      }
      return SubscriptionStatus.inactive;
    }
    return saved;
  }

  Future<PurchaseOutcome> _waitForStore([
    Duration timeout = const Duration(minutes: 2),
  ]) {
    final waiter = Completer<PurchaseOutcome>();
    _waiter = waiter;
    return waiter.future.timeout(timeout, onTimeout: () => PurchaseOutcome.error);
  }

  void _finishWaiter(PurchaseOutcome outcome) {
    final waiter = _waiter;
    if (waiter != null && !waiter.isCompleted) {
      waiter.complete(outcome);
    }
  }

  void _emit() {
    if (!_changes.isClosed) _changes.add(_status);
  }
}
