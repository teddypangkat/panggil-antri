import 'package:antri_warga_apps/app.dart';
import 'package:antri_warga_apps/controllers/queue_controller.dart';
import 'package:antri_warga_apps/models/billing_products.dart';
import 'package:antri_warga_apps/models/queue_mode.dart';
import 'package:antri_warga_apps/models/queue_range.dart';
import 'package:antri_warga_apps/services/audio_announcer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  late MemoryQueueStore store;
  late FakeSubscriptionService subscription;
  late ImmediateAnnouncer audio;
  late QueueController controller;

  Future<void> pumpApp(
    WidgetTester tester, {
    bool subscriptionsEnabled = false,
  }) async {
    controller = QueueController(
      store: store,
      subscription: subscription,
      audio: audio,
      subscriptionsEnabled: subscriptionsEnabled,
    );
    await controller.init();
    await tester.pumpWidget(AntriApp(controller: controller));
    await tester.pumpAndSettle();
  }

  setUp(() {
    store = MemoryQueueStore();
    subscription = FakeSubscriptionService();
    audio = ImmediateAnnouncer();
  });

  Future<void> startQueue(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('btn-mulai-antrian')));
    await tester.pumpAndSettle();
  }

  String lastCalledText(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('last-called-value'))).data!;

  testWidgets('no voice warning when the Indonesian voice is ready', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(controller.voiceStatus, VoiceStatus.ready);
    expect(find.byKey(const Key('voice-warning')), findsNothing);
  });

  testWidgets('missing voice warns on both screens and opens TTS settings', (
    tester,
  ) async {
    audio.voice = VoiceStatus.missing;
    await pumpApp(tester);

    expect(find.text('Suara Bahasa Indonesia belum tersedia'), findsOneWidget);
    await tester.tap(find.byKey(const Key('btn-voice-settings')));
    await tester.pumpAndSettle();
    expect(audio.settingsOpened, [false]);

    await startQueue(tester);
    expect(find.byKey(const Key('voice-warning')), findsOneWidget);

    // User installs the voice in Settings and returns to the app.
    audio.voice = VoiceStatus.ready;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('voice-warning')), findsNothing);
  });

  testWidgets('voice not downloaded asks to download it', (tester) async {
    audio.voice = VoiceStatus.needsDownload;
    await pumpApp(tester);

    expect(find.text('Unduh suara Bahasa Indonesia'), findsOneWidget);
    await tester.tap(find.text('Unduh Suara'));
    await tester.pumpAndSettle();
    expect(audio.settingsOpened, [true]);
  });

  testWidgets('settings that cannot open fall back to manual steps', (
    tester,
  ) async {
    audio
      ..voice = VoiceStatus.missing
      ..settingsOpen = false;
    await pumpApp(tester);

    await tester.tap(find.byKey(const Key('btn-voice-settings')));
    await tester.pump();
    expect(find.textContaining('secara manual'), findsOneWidget);
  });

  testWidgets('start screen opens on Nomor and lists 1-10 after Mulai', (
    tester,
  ) async {
    await pumpApp(tester);

    expect(find.text('Mulai Antrian'), findsWidgets);
    expect(find.text('Pilih jenis antrian untuk hari ini'), findsOneWidget);

    await startQueue(tester);

    expect(find.text('Antrian Warung'), findsOneWidget);
    expect(find.text('Mode: Nomor 1-10'), findsOneWidget);
    expect(find.text('Daftar Antrian'), findsOneWidget);
    expect(controller.items.length, 10);
    expect(lastCalledText(tester), 'Belum ada panggilan');

    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('tile-n-3')),
        matching: find.text('Bunyi'),
      ),
    );
    await tester.pumpAndSettle();

    expect(lastCalledText(tester), 'Terakhir dipanggil: #3');
    expect(store.lastNomorId, 'n-3');
  });

  testWidgets('Ganti Mode returns to the start screen', (tester) async {
    await pumpApp(tester);
    await startQueue(tester);

    await tester.tap(find.byKey(const Key('btn-ganti-mode')));
    await tester.pumpAndSettle();

    expect(find.text('Pilih jenis antrian untuk hari ini'), findsOneWidget);
  });

  testWidgets('free app: every range is open without a paywall', (
    tester,
  ) async {
    await pumpApp(tester);

    expect(find.byIcon(Icons.lock), findsNothing);
    await tester.tap(find.byKey(const ValueKey('range-1000')));
    await tester.pumpAndSettle();
    expect(find.text('Antrian besar butuh langganan'), findsNothing);
    expect(find.byKey(const Key('premium-note')), findsNothing);
    await startQueue(tester);

    expect(controller.range, QueueRange.upTo1000);
    expect(store.range, QueueRange.upTo1000);
    expect(find.text('Mode: Nomor 1-1000'), findsOneWidget);
  });

  test('free app keeps a saved range above 20 on start', () async {
    store.range = QueueRange.upTo100;
    controller = QueueController(
      store: store,
      subscription: subscription,
      audio: ImmediateAnnouncer(),
      subscriptionsEnabled: false,
    );
    await controller.init();

    expect(controller.range, QueueRange.upTo100);
    expect(
      await controller.selectRange(QueueRange.upTo1000),
      RangeGate.applied,
    );
  });

  testWidgets('1-20 is free, 1-100 opens the paywall when not subscribed', (
    tester,
  ) async {
    await pumpApp(tester, subscriptionsEnabled: true);

    await tester.tap(find.byKey(const ValueKey('range-20')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('range-100')));
    await tester.pumpAndSettle();
    expect(find.text('Antrian besar butuh langganan'), findsOneWidget);

    await tester.tap(find.text('Nanti saja'));
    await tester.pumpAndSettle();
    await startQueue(tester);

    expect(controller.range, QueueRange.upTo20);
    expect(find.text('Mode: Nomor 1-20'), findsOneWidget);
  });

  testWidgets('subscribing from the paywall applies the tapped range', (
    tester,
  ) async {
    subscription.purchaseSucceeds = true;
    await pumpApp(tester, subscriptionsEnabled: true);

    await tester.tap(find.byKey(const ValueKey('range-100')));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Bulanan'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('premium-note')), findsOneWidget);
    expect(find.byIcon(Icons.lock), findsNothing);
    await startQueue(tester);

    expect(controller.isPremium, isTrue);
    expect(controller.range, QueueRange.upTo100);
    expect(store.range, QueueRange.upTo100);
    expect(find.text('Mode: Nomor 1-100'), findsOneWidget);
  });

  testWidgets('atas nama mode adds, calls and swipes away a name', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.byKey(const Key('card-nama')));
    await tester.pumpAndSettle();
    await startQueue(tester);
    expect(find.text('Mode: Atas Nama'), findsOneWidget);
    expect(find.textContaining('Belum ada nama'), findsOneWidget);

    await tester.tap(find.text('Tambah Nama'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '  budi   santoso ');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('budi santoso'), findsWidgets);
    expect(store.names.single.label, 'budi santoso');

    await tester.tap(find.text('Bunyi'));
    await tester.pumpAndSettle();
    expect(lastCalledText(tester), 'Terakhir dipanggil: budi santoso');

    await tester.drag(
      find.byKey(ValueKey('dismiss-${store.names.single.id}')),
      const Offset(-600, 0),
    );
    await tester.pumpAndSettle();

    expect(store.names, isEmpty);
    expect(store.lastNamaId, isNull);
    expect(find.textContaining('Belum ada nama'), findsOneWidget);
  });

  test('expired subscription falls back to 1-20 on start', () async {
    store.range = QueueRange.upTo100;
    controller = QueueController(
      store: store,
      subscription: FakeSubscriptionService(
        SubscriptionStatus(
          plan: SubscriptionPlan.monthly,
          expiresAt: DateTime.now().subtract(const Duration(days: 1)),
        ),
      ),
      audio: ImmediateAnnouncer(),
      subscriptionsEnabled: true,
    );
    await controller.init();

    expect(controller.range, QueueRange.upTo20);
    expect(store.range, QueueRange.upTo20);
    expect(
      await controller.selectRange(QueueRange.upTo100),
      RangeGate.needsSubscription,
    );
  });

  test(
    'a late subscription event unlocks ranges and notifies the UI',
    () async {
      controller = QueueController(
        store: store,
        subscription: subscription,
        audio: ImmediateAnnouncer(),
        subscriptionsEnabled: true,
      );
      await controller.init();
      var notified = 0;
      controller.addListener(() => notified++);

      subscription.emit(
        SubscriptionStatus(
          plan: SubscriptionPlan.yearly,
          expiresAt: DateTime.now().add(const Duration(days: 365)),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(notified, greaterThan(0));
      expect(controller.isPremium, isTrue);
      expect(
        await controller.selectRange(QueueRange.upTo1000),
        RangeGate.applied,
      );
      expect(controller.items.length, 1000);
    },
  );

  test('mode survives a restart', () async {
    controller = QueueController(
      store: store,
      subscription: subscription,
      audio: ImmediateAnnouncer(),
    );
    await controller.init();
    await controller.selectMode(QueueMode.atasNama);
    await controller.addName('Siti');

    final again = QueueController(
      store: store,
      subscription: FakeSubscriptionService(),
      audio: ImmediateAnnouncer(),
    );
    await again.init();
    expect(again.mode, QueueMode.atasNama);
    expect(again.items.single.label, 'Siti');
  });
}
