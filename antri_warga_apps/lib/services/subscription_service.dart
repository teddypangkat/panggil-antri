import '../models/billing_products.dart';

enum PurchaseOutcome { success, cancelled, pending, unavailable, error }

abstract class SubscriptionService {
  SubscriptionStatus get status;

  Stream<SubscriptionStatus> get changes;

  String? priceFor(SubscriptionPlan plan);

  Future<void> initialize();

  Future<void> loadProducts();

  Future<PurchaseOutcome> purchase(SubscriptionPlan plan);

  Future<PurchaseOutcome> restore();

  void dispose();
}
