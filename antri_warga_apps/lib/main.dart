import 'package:flutter/material.dart';

import 'app.dart';
import 'controllers/queue_controller.dart';
import 'services/chime_tts_announcer.dart';
import 'services/shared_prefs_queue_store.dart';
import 'services/store_subscription_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await SharedPrefsQueueStore.open();
  final controller = QueueController(
    store: store,
    subscription: StoreSubscriptionService(store),
    audio: ChimeTtsAnnouncer(),
  );
  await controller.init();
  runApp(AntriApp(controller: controller));
}
