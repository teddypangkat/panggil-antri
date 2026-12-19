/// Product switches decided at build time.
abstract final class AppFeatures {
  /// Paid subscription (Google Play / App Store) for ranges above
  /// `QueueRange.freeLimit`.
  ///
  /// Off for now: the app is free and every range is open. The subscription
  /// code (paywall, `StoreSubscriptionService`, billing products) is kept and
  /// still compiled so it can be switched back on by setting this to true.
  static const subscriptions = false;
}
