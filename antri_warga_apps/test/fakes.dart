import 'dart:async';

import 'package:antri_warga_apps/models/billing_products.dart';
import 'package:antri_warga_apps/models/queue_item.dart';
import 'package:antri_warga_apps/models/queue_mode.dart';
import 'package:antri_warga_apps/models/queue_range.dart';
import 'package:antri_warga_apps/services/audio_announcer.dart';
import 'package:antri_warga_apps/services/queue_store.dart';
import 'package:antri_warga_apps/services/serial_audio_queue.dart';
import 'package:antri_warga_apps/services/subscription_service.dart';

class MemoryQueueStore implements QueueStore {
  QueueMode mode = QueueMode.nomor;
  QueueRange range = QueueRange.upTo10;
  List<QueueItem> names = [];
  String? lastNomorId;
  String? lastNamaId;
  SubscriptionStatus subscription = SubscriptionStatus.inactive;

  @override
  Future<PersistedQueue> load() async {
    return PersistedQueue(
      mode: mode,
      range: range,
      names: List<QueueItem>.of(names),
      lastNomorId: lastNomorId,
      lastNamaId: lastNamaId,
      subscription: subscription,
    );
  }

  @override
  Future<void> saveMode(QueueMode value) async => mode = value;

  @override
  Future<void> saveRange(QueueRange value) async => range = value;

  @override
  Future<void> saveNames(List<QueueItem> value) async {
    names = List<QueueItem>.of(value);
  }

  @override
  Future<void> saveLastCalled({
    required QueueMode mode,
    required String? id,
  }) async {
    if (mode == QueueMode.nomor) {
      lastNomorId = id;
    } else {
      lastNamaId = id;
    }
  }

  @override
  Future<void> saveSubscription(SubscriptionStatus status) async {
    subscription = status;
  }

  @override
  Future<void> clearSubscription() async {
    subscription = SubscriptionStatus.inactive;
  }
}

class FakeSubscriptionService implements SubscriptionService {
  FakeSubscriptionService([this.status = SubscriptionStatus.inactive]);

  @override
  SubscriptionStatus status;

  final _changes = StreamController<SubscriptionStatus>.broadcast();

  void emit(SubscriptionStatus next) {
    status = next;
    _changes.add(next);
  }

  @override
  Stream<SubscriptionStatus> get changes => _changes.stream;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> loadProducts() async {}

  @override
  String? priceFor(SubscriptionPlan plan) => null;

  /// When true, [purchase] activates [plan] and reports success.
  bool purchaseSucceeds = false;

  @override
  Future<PurchaseOutcome> purchase(SubscriptionPlan plan) async {
    if (!purchaseSucceeds) return PurchaseOutcome.unavailable;
    emit(
      SubscriptionStatus(
        plan: plan,
        expiresAt: DateTime.now().add(plan.period),
      ),
    );
    return PurchaseOutcome.success;
  }

  @override
  Future<PurchaseOutcome> restore() async => PurchaseOutcome.unavailable;

  @override
  void dispose() {
    _changes.close();
  }
}

class ImmediateAnnouncer implements AudioAnnouncer {
  final speeches = <String>[];
  bool succeed = true;

  /// What [checkVoice] reports.
  VoiceStatus voice = VoiceStatus.ready;

  /// The `install` flag of every [openVoiceSettings] call.
  final settingsOpened = <bool>[];

  /// What [openVoiceSettings] returns.
  bool settingsOpen = true;

  @override
  Future<bool?> enqueue({
    required String speech,
    required Future<void> Function() onStart,
  }) async {
    speeches.add(speech);
    await onStart();
    return succeed;
  }

  @override
  Future<VoiceStatus> checkVoice() async => voice;

  @override
  Future<bool> openVoiceSettings({required bool install}) async {
    settingsOpened.add(install);
    return settingsOpen;
  }

  @override
  void cancelPending() {}

  @override
  Future<void> dispose() async {}
}

class GatedAnnouncer implements AudioAnnouncer {
  final SerialAudioQueue queue = SerialAudioQueue();
  final holds = <Completer<void>>[];

  @override
  Future<bool?> enqueue({
    required String speech,
    required Future<void> Function() onStart,
  }) async {
    final started = await queue.enqueue(() async {
      await onStart();
      final hold = Completer<void>();
      holds.add(hold);
      await hold.future;
    });
    return started ? true : null;
  }

  @override
  Future<VoiceStatus> checkVoice() async => VoiceStatus.ready;

  @override
  Future<bool> openVoiceSettings({required bool install}) async => false;

  @override
  void cancelPending() => queue.cancelPending();

  @override
  Future<void> dispose() async {}
}
