import 'dart:async';

import 'package:flutter/foundation.dart';

import '../config/app_features.dart';
import '../models/billing_products.dart';
import '../models/queue_item.dart';
import '../models/queue_mode.dart';
import '../models/queue_range.dart';
import '../services/audio_announcer.dart';
import '../services/queue_store.dart';
import '../services/subscription_service.dart';
import '../speech/call_speech.dart';

enum RangeGate { applied, needsSubscription }

class QueueController extends ChangeNotifier {
  QueueController({
    required QueueStore store,
    required SubscriptionService subscription,
    required AudioAnnouncer audio,
    this.subscriptionsEnabled = AppFeatures.subscriptions,
  }) : _store = store,
       _subscription = subscription,
       _audio = audio;

  /// False while the app is free (`AppFeatures.subscriptions`): every range
  /// is open and no paywall or subscription UI is shown.
  final bool subscriptionsEnabled;
  final QueueStore _store;
  final SubscriptionService _subscription;
  final AudioAnnouncer _audio;
  final StreamController<String> _messages =
      StreamController<String>.broadcast();

  QueueMode _mode = QueueMode.nomor;
  QueueRange _range = QueueRange.upTo10;
  List<QueueItem> _names = const [];
  List<QueueItem> _numbers = numberQueue(QueueRange.upTo10);
  String? _lastNomorId;
  String? _lastNamaId;
  String? _announcingId;
  SubscriptionStatus _status = SubscriptionStatus.inactive;
  StreamSubscription<SubscriptionStatus>? _statusSub;
  bool _ready = false;
  bool _purchaseBusy = false;
  int _epoch = 0;
  VoiceStatus _voice = VoiceStatus.unknown;
  bool _disposed = false;

  Stream<String> get messages => _messages.stream;

  /// Whether calls can be spoken in Bahasa Indonesia on this device.
  VoiceStatus get voiceStatus => _voice;

  bool get isReady => _ready;

  QueueMode get mode => _mode;

  QueueRange get range => _range;

  bool get isPremium => _status.isActive;

  /// Whether [range] needs a subscription the user does not have.
  bool isLocked(QueueRange range) =>
      subscriptionsEnabled && range.requiresSubscription && !_status.isActive;

  SubscriptionPlan? get activePlan => _status.isActive ? _status.plan : null;

  bool get purchaseBusy => _purchaseBusy;

  String? get announcingId => _announcingId;

  List<QueueItem> get items => _mode == QueueMode.nomor
      ? _numbers
      : List<QueueItem>.unmodifiable(_names);

  QueueItem? get lastCalled {
    final id = _mode == QueueMode.nomor ? _lastNomorId : _lastNamaId;
    if (id == null) return null;
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  String? priceFor(SubscriptionPlan plan) => _subscription.priceFor(plan);

  Future<void> init() async {
    final saved = await _store.load();
    _mode = saved.mode;
    _range = saved.range;
    _names = List<QueueItem>.of(saved.names);
    _lastNomorId = saved.lastNomorId;
    _lastNamaId = saved.lastNamaId;
    _numbers = numberQueue(_range);
    _statusSub = _subscription.changes.listen(_onSubscription);
    try {
      // A stuck or broken store connection must not keep the stall from
      // opening the app; the cached entitlement is used instead.
      await _subscription.initialize().timeout(const Duration(seconds: 8));
    } catch (_) {}
    _status = _subscription.status;
    await _enforcePremiumRange();
    _ready = true;
    notifyListeners();
  }

  /// Refuses a paid range unless the subscription is active.
  Future<RangeGate> selectRange(QueueRange range) async {
    if (isLocked(range)) {
      return RangeGate.needsSubscription;
    }
    if (_range != range) {
      _range = range;
      _numbers = numberQueue(range);
      await _clearNomorIfOutOfRange();
      await _store.saveRange(range);
      notifyListeners();
    }
    return RangeGate.applied;
  }

  Future<void> selectMode(QueueMode mode) async {
    if (_mode == mode) return;
    _mode = mode;
    await _store.saveMode(mode);
    notifyListeners();
  }

  Future<bool> addName(String raw) async {
    final name = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (name.isEmpty) return false;
    final label = name.length > 40 ? name.substring(0, 40) : name;
    _names = [
      ..._names,
      QueueItem(id: 'a-${DateTime.now().microsecondsSinceEpoch}', label: label),
    ];
    await _store.saveNames(_names);
    notifyListeners();
    return true;
  }

  /// Removes one name from the Atas Nama queue (e.g. the customer was served).
  Future<void> removeName(String id) async {
    final next = _names.where((item) => item.id != id).toList();
    if (next.length == _names.length) return;
    _names = next;
    if (_lastNamaId == id) {
      _lastNamaId = null;
      await _store.saveLastCalled(mode: QueueMode.atasNama, id: null);
    }
    await _store.saveNames(_names);
    notifyListeners();
  }

  Future<void> call(QueueItem item) async {
    final mode = _mode;
    final epoch = _epoch;
    final speech = callSpeech(mode, item.label);
    final played = await _audio.enqueue(
      speech: speech,
      onStart: () async {
        if (epoch != _epoch) return;
        if (mode == QueueMode.nomor) {
          _lastNomorId = item.id;
        } else {
          _lastNamaId = item.id;
        }
        _announcingId = item.id;
        notifyListeners();
        await _store.saveLastCalled(mode: mode, id: item.id);
      },
    );
    if (_announcingId == item.id) {
      _announcingId = null;
      notifyListeners();
    }
    if (played == false && epoch == _epoch && !_messages.isClosed) {
      _messages.add(
        'Panggilan tercatat, tetapi suara tidak keluar. Cek mesin TTS Bahasa Indonesia.',
      );
    }
  }

  Future<void> reset() async {
    _epoch++;
    _audio.cancelPending();
    _announcingId = null;
    if (_mode == QueueMode.nomor) {
      _lastNomorId = null;
      await _store.saveLastCalled(mode: QueueMode.nomor, id: null);
    } else {
      _names = [];
      _lastNamaId = null;
      await _store.saveNames(_names);
      await _store.saveLastCalled(mode: QueueMode.atasNama, id: null);
    }
    notifyListeners();
  }

  /// Re-checks the Indonesian voice. Run at start and whenever the app
  /// resumes, since the user may have just installed it in Settings.
  Future<void> checkVoice() async {
    final status = await _audio.checkVoice();
    if (_disposed || status == _voice) return;
    _voice = status;
    notifyListeners();
  }

  Future<bool> openVoiceSettings() {
    return _audio.openVoiceSettings(
      install: _voice == VoiceStatus.needsDownload,
    );
  }

  Future<void> refreshPrices() => _subscription.loadProducts();

  Future<PurchaseOutcome> purchase(SubscriptionPlan plan) {
    return _withPurchase(() => _subscription.purchase(plan));
  }

  Future<PurchaseOutcome> restorePurchases() {
    return _withPurchase(_subscription.restore);
  }

  @override
  void dispose() {
    _disposed = true;
    _statusSub?.cancel();
    _messages.close();
    _audio.cancelPending();
    unawaited(_audio.dispose());
    _subscription.dispose();
    super.dispose();
  }

  Future<PurchaseOutcome> _withPurchase(
    Future<PurchaseOutcome> Function() action,
  ) async {
    if (_purchaseBusy) return PurchaseOutcome.pending;
    _purchaseBusy = true;
    notifyListeners();
    try {
      final outcome = await action();
      _status = _subscription.status;
      await _enforcePremiumRange();
      return outcome;
    } catch (_) {
      return PurchaseOutcome.error;
    } finally {
      _purchaseBusy = false;
      notifyListeners();
    }
  }

  void _onSubscription(SubscriptionStatus status) {
    _status = status;
    // Late store events (a pending payment that clears, a renewal) must
    // unlock or relock the range chips without another interaction.
    if (_ready) notifyListeners();
    unawaited(_enforcePremiumRange());
  }

  Future<void> _enforcePremiumRange() async {
    if (!isLocked(_range)) return;
    _range = QueueRange.upTo20;
    _numbers = numberQueue(_range);
    await _clearNomorIfOutOfRange();
    await _store.saveRange(_range);
    notifyListeners();
  }

  Future<void> _clearNomorIfOutOfRange() async {
    final id = _lastNomorId;
    if (id == null) return;
    final number = int.tryParse(id.replaceFirst('n-', ''));
    if (number == null || number > _range.max) {
      _lastNomorId = null;
      await _store.saveLastCalled(mode: QueueMode.nomor, id: null);
    }
  }
}
