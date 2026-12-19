import '../models/billing_products.dart';
import 'subscription_service.dart';

/// Used while `AppFeatures.subscriptions` is off, so the app never connects
/// to Google Play Billing / the App Store.
class DisabledSubscriptionService implements SubscriptionService {
  const DisabledSubscriptionService();

  @override
  SubscriptionStatus get status => SubscriptionStatus.inactive;

  @override
  Stream<SubscriptionStatus> get changes => const Stream.empty();

  @override
  String? priceFor(SubscriptionPlan plan) => null;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> loadProducts() async {}

  @override
  Future<PurchaseOutcome> purchase(SubscriptionPlan plan) async =>
      PurchaseOutcome.unavailable;

  @override
  Future<PurchaseOutcome> restore() async => PurchaseOutcome.unavailable;

  @override
  void dispose() {}
}
