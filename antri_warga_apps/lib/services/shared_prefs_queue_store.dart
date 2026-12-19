import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/billing_products.dart';
import '../models/queue_item.dart';
import '../models/queue_mode.dart';
import '../models/queue_range.dart';
import 'queue_store.dart';

class StoreKeys {
  static const mode = 'queue.mode';
  static const range = 'queue.range';
  static const names = 'queue.names';
  static const lastNomor = 'queue.last_nomor';
  static const lastNama = 'queue.last_nama';
  static const subPlan = 'sub.plan';
  static const subExpires = 'sub.expires';

  static const all = <String>{
    mode,
    range,
    names,
    lastNomor,
    lastNama,
    subPlan,
    subExpires,
  };
}

class SharedPrefsQueueStore implements QueueStore {
  SharedPrefsQueueStore(this._prefs);

  final SharedPreferencesWithCache _prefs;

  static Future<SharedPrefsQueueStore> open() async {
    final prefs = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        allowList: StoreKeys.all,
      ),
    );
    return SharedPrefsQueueStore(prefs);
  }

  @override
  Future<PersistedQueue> load() async {
    return PersistedQueue(
      mode: QueueMode.fromStorage(_prefs.getString(StoreKeys.mode)),
      range: QueueRange.fromMax(_prefs.getInt(StoreKeys.range)),
      names: _decodeNames(_prefs.getString(StoreKeys.names)),
      lastNomorId: _blankToNull(_prefs.getString(StoreKeys.lastNomor)),
      lastNamaId: _blankToNull(_prefs.getString(StoreKeys.lastNama)),
      subscription: _loadSubscription(),
    );
  }

  @override
  Future<void> saveMode(QueueMode mode) {
    return _prefs.setString(StoreKeys.mode, mode.name);
  }

  @override
  Future<void> saveRange(QueueRange range) {
    return _prefs.setInt(StoreKeys.range, range.max);
  }

  @override
  Future<void> saveNames(List<QueueItem> names) {
    final encoded = jsonEncode(names.map((item) => item.toJson()).toList());
    return _prefs.setString(StoreKeys.names, encoded);
  }

  @override
  Future<void> saveLastCalled({required QueueMode mode, required String? id}) {
    final key = mode == QueueMode.nomor
        ? StoreKeys.lastNomor
        : StoreKeys.lastNama;
    if (id == null || id.isEmpty) return _prefs.remove(key);
    return _prefs.setString(key, id);
  }

  @override
  Future<void> saveSubscription(SubscriptionStatus status) async {
    final plan = status.plan;
    final expiresAt = status.expiresAt;
    if (plan == null || expiresAt == null) {
      await clearSubscription();
      return;
    }
    await _prefs.setString(StoreKeys.subPlan, plan.name);
    await _prefs.setString(StoreKeys.subExpires, expiresAt.toIso8601String());
  }

  @override
  Future<void> clearSubscription() async {
    await _prefs.remove(StoreKeys.subPlan);
    await _prefs.remove(StoreKeys.subExpires);
  }

  SubscriptionStatus _loadSubscription() {
    final plan = SubscriptionPlan.fromStorage(
      _prefs.getString(StoreKeys.subPlan),
    );
    final rawExpiry = _prefs.getString(StoreKeys.subExpires);
    final expiresAt = rawExpiry == null ? null : DateTime.tryParse(rawExpiry);
    return SubscriptionStatus(plan: plan, expiresAt: expiresAt);
  }

  List<QueueItem> _decodeNames(String? raw) {
    if (raw == null || raw.isEmpty) return <QueueItem>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <QueueItem>[];
      return decoded
          .whereType<Map>()
          .map((entry) => QueueItem.fromJson(Map<String, dynamic>.from(entry)))
          .where((item) => item.id.isNotEmpty && item.label.isNotEmpty)
          .toList();
    } on FormatException {
      return <QueueItem>[];
    }
  }

  String? _blankToNull(String? value) {
    if (value == null || value.isEmpty) return null;
    return value;
  }
}
