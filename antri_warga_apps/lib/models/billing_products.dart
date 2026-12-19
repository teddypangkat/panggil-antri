/// Store product ids. Create subscriptions with exactly these ids in
/// Play Console (app id.jontilo.panggil_antri_app) and App Store Connect
/// (bundle id.jontilo.panggilAntriApp).
class BillingProducts {
  static const monthly = 'id.jontilo.panggil_antri_app.premium_monthly';
  static const yearly = 'id.jontilo.panggil_antri_app.premium_yearly';

  static const ids = <String>{monthly, yearly};
}

enum SubscriptionPlan {
  monthly,
  yearly;

  String get productId => switch (this) {
    SubscriptionPlan.monthly => BillingProducts.monthly,
    SubscriptionPlan.yearly => BillingProducts.yearly,
  };

  Duration get period => switch (this) {
    SubscriptionPlan.monthly => const Duration(days: 30),
    SubscriptionPlan.yearly => const Duration(days: 365),
  };

  String get title => switch (this) {
    SubscriptionPlan.monthly => 'Bulanan',
    SubscriptionPlan.yearly => 'Tahunan',
  };

  static SubscriptionPlan? fromStorage(String? raw) {
    for (final plan in values) {
      if (plan.name == raw) return plan;
    }
    return null;
  }

  static SubscriptionPlan? fromProductId(String productId) {
    for (final plan in values) {
      if (plan.productId == productId) return plan;
    }
    return null;
  }
}

class SubscriptionStatus {
  const SubscriptionStatus({this.plan, this.expiresAt});

  static const inactive = SubscriptionStatus();

  final SubscriptionPlan? plan;
  final DateTime? expiresAt;

  bool get isActive {
    final expiry = expiresAt;
    if (plan == null || expiry == null) return false;
    return expiry.isAfter(DateTime.now());
  }
}
