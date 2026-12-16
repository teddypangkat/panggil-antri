import 'dart:async';

import 'package:flutter/material.dart';

import '../controllers/queue_controller.dart';
import '../models/queue_mode.dart';
import '../models/queue_range.dart';
import '../widgets/add_name_sheet.dart';
import '../widgets/last_called_banner.dart';
import '../widgets/paywall_sheet.dart';
import '../widgets/queue_controls.dart';
import '../widgets/queue_tile.dart';

class QueueScreen extends StatefulWidget {
  const QueueScreen({required this.controller, super.key});

  final QueueController controller;

  @override
  State<QueueScreen> createState() => _QueueScreenState();
}

class _QueueScreenState extends State<QueueScreen> {
  StreamSubscription<String>? _messages;

  @override
  void initState() {
    super.initState();
    _messages = widget.controller.messages.listen(_showMessage);
  }

  @override
  void dispose() {
    _messages?.cancel();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final controller = widget.controller;
        if (!controller.isReady) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final items = controller.items;
        final lastCalled = controller.lastCalled;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Antri Warga'),
            actions: [
              IconButton(
                tooltip: 'Reset Antrian',
                onPressed: _confirmReset,
                icon: const Icon(Icons.restart_alt),
              ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    QueueControls(
                      mode: controller.mode,
                      range: controller.range,
                      isPremium: controller.isPremium,
                      onMode: controller.selectMode,
                      onRange: _onRange,
                    ),
                    const SizedBox(height: 12),
                    LastCalledBanner(value: lastCalled?.label),
                    if (controller.mode == QueueMode.atasNama) ...[
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () => showAddNameSheet(context, controller),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                          textStyle: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        child: const Text('+ Tambah Nama'),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: items.isEmpty
                    ? const _EmptyNames()
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final item = items[index];
                          return QueueTile(
                            key: ValueKey('tile-${item.id}'),
                            label: item.label,
                            highlighted: lastCalled?.id == item.id,
                            announcing: controller.announcingId == item.id,
                            onCall: () => controller.call(item),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _onRange(QueueRange range) {
    final controller = widget.controller;
    if (range.requiresSubscription && !controller.isPremium) {
      showPaywall(context, controller);
      return;
    }
    controller.selectRange(range);
  }

  Future<void> _confirmReset() async {
    final controller = widget.controller;
    final clearingNames = controller.mode == QueueMode.atasNama;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Reset Antrian'),
          content: Text(
            clearingNames
                ? 'Semua nama pada antrian ini akan dihapus.'
                : 'Tanda terakhir dipanggil akan dihapus. Daftar nomor tetap sesuai rentang.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Reset'),
            ),
          ],
        );
      },
    );
    if (confirmed == true) await controller.reset();
  }
}

class _EmptyNames extends StatelessWidget {
  const _EmptyNames();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(32),
      child: Text(
        'Belum ada nama. Tambah pelanggan yang sedang menunggu.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 16, height: 1.4),
      ),
    );
  }
}
