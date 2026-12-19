import 'package:flutter/material.dart';

import 'app.dart';
import 'config/app_features.dart';
import 'controllers/queue_controller.dart';
import 'services/chime_tts_announcer.dart';
import 'services/disabled_subscription_service.dart';
import 'services/shared_prefs_queue_store.dart';
import 'services/store_subscription_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await SharedPrefsQueueStore.open();
  final controller = QueueController(
    store: store,
    subscription: AppFeatures.subscriptions
        ? StoreSubscriptionService(store)
        : const DisabledSubscriptionService(),
    audio: ChimeTtsAnnouncer(),
  );
  await controller.init();
  runApp(AntriApp(controller: controller));
}
