import '../models/queue_item.dart';
import '../models/queue_mode.dart';
import '../models/queue_range.dart';
import '../models/billing_products.dart';

class PersistedQueue {
  const PersistedQueue({
    required this.mode,
    required this.range,
    required this.names,
    required this.lastNomorId,
    required this.lastNamaId,
    required this.subscription,
  });

  final QueueMode mode;
  final QueueRange range;
  final List<QueueItem> names;
  final String? lastNomorId;
  final String? lastNamaId;
  final SubscriptionStatus subscription;
}

abstract class QueueStore {
  Future<PersistedQueue> load();

  Future<void> saveMode(QueueMode mode);

  Future<void> saveRange(QueueRange range);

  Future<void> saveNames(List<QueueItem> names);

  Future<void> saveLastCalled({required QueueMode mode, required String? id});

  Future<void> saveSubscription(SubscriptionStatus status);

  Future<void> clearSubscription();
}
