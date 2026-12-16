/// Store product ids. Replace these with the ids created in
/// Play Console and App Store Connect before publishing.
class BillingProducts {
  static const monthly = 'antri_warga_premium_monthly';
  static const yearly = 'antri_warga_premium_yearly';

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
