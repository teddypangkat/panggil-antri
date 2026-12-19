import 'dart:async';

import 'package:flutter/material.dart';

import '../controllers/queue_controller.dart';
import '../models/queue_item.dart';
import '../models/queue_mode.dart';
import '../services/audio_announcer.dart';
import '../theme/app_colors.dart';
import '../widgets/add_name_sheet.dart';
import '../widgets/last_called_banner.dart';
import '../widgets/queue_tile.dart';
import '../widgets/voice_warning.dart';

/// Second screen: the queue list with a "Bunyi" button on every entry.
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
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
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
        final isNomor = controller.mode == QueueMode.nomor;
        final items = controller.items;
        final lastCalled = controller.lastCalled;
        return Scaffold(
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(
                modeLabel: isNomor
                    ? 'Mode: Nomor ${controller.range.label}'
                    : 'Mode: Atas Nama',
                modeIcon: isNomor ? Icons.confirmation_number : Icons.badge,
                onChangeMode: () => Navigator.of(context).maybePop(),
              ),
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      sliver: SliverList.list(
                        children: [
                          if (controller.voiceStatus == VoiceStatus.missing ||
                              controller.voiceStatus ==
                                  VoiceStatus.needsDownload) ...[
                            VoiceWarning(controller: controller),
                            const SizedBox(height: 12),
                          ],
                          LastCalledBanner(
                            value: lastCalled == null
                                ? null
                                : isNomor
                                ? '#${lastCalled.label}'
                                : lastCalled.label,
                          ),
                          if (!isNomor) ...[
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              onPressed: () =>
                                  showAddNameSheet(context, controller),
                              icon: const Icon(Icons.person_add_alt_1),
                              label: const Text('Tambah Nama'),
                              style: FilledButton.styleFrom(
                                minimumSize: const Size.fromHeight(52),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                textStyle: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          _SectionTitle(onReset: _confirmReset),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                    if (items.isEmpty)
                      const SliverToBoxAdapter(child: _EmptyNames())
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        sliver: SliverList.builder(
                          itemCount: items.length,
                          itemBuilder: (context, index) =>
                              _buildTile(controller, items[index], lastCalled),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTile(
    QueueController controller,
    QueueItem item,
    QueueItem? lastCalled,
  ) {
    final tile = QueueTile(
      key: ValueKey('tile-${item.id}'),
      label: item.label,
      highlighted: lastCalled?.id == item.id,
      announcing: controller.announcingId == item.id,
      onCall: () => controller.call(item),
    );
    if (controller.mode != QueueMode.atasNama) return tile;
    // Swipe a served customer off the name queue.
    return Dismissible(
      key: ValueKey('dismiss-${item.id}'),
      direction: DismissDirection.endToStart,
      background: const _DeleteBackground(),
      onDismissed: (_) => _removeName(item.id, item.label),
      child: tile,
    );
  }

  Future<void> _removeName(String id, String label) async {
    await widget.controller.removeName(id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$label dihapus dari antrian.')));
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
            clearingNames ? 'Semua nama pada antrian ini akan dihapus.' : 'Tanda terakhir dipanggil akan dihapus. Daftar nomor tetap sesuai rentang.',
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

class _Header extends StatelessWidget {
  const _Header({
    required this.modeLabel,
    required this.modeIcon,
    required this.onChangeMode,
  });

  final String modeLabel;
  final IconData modeIcon;
  final VoidCallback onChangeMode;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        border: Border(bottom: BorderSide(color: AppColors.outlineVariant)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Antrian Warung',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 20,
                        height: 26 / 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    key: const Key('btn-ganti-mode'),
                    onPressed: onChangeMode,
                    icon: const Icon(
                      Icons.swap_horiz,
                      size: 20,
                      color: AppColors.primary,
                    ),
                    label: const Text('Ganti Mode'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      foregroundColor: AppColors.onSurface,
                      side: const BorderSide(color: AppColors.outlineVariant),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Container(
                key: const Key('active-mode'),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.outlineVariant),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(modeIcon, size: 16, color: AppColors.primary),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        modeLabel,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 18 / 13,
                          letterSpacing: 0.2,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.onReset});

  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Padding(
            padding: EdgeInsets.only(left: 4),
            child: Text(
              'Daftar Antrian',
              style: TextStyle(
                fontSize: 18,
                height: 24 / 18,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
          ),
        ),
        TextButton.icon(
          onPressed: onReset,
          icon: const Icon(Icons.restart_alt, size: 20),
          label: const Text('Reset'),
          style: TextButton.styleFrom(
            minimumSize: const Size(0, 40),
            foregroundColor: AppColors.onSurfaceVariant,
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      alignment: Alignment.centerRight,
      decoration: BoxDecoration(
        color: AppColors.errorContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Icon(
        Icons.delete_outline,
        color: AppColors.onErrorContainer,
      ),
    );
  }
}

class _EmptyNames extends StatelessWidget {
  const _EmptyNames();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(32, 24, 32, 32),
      child: Text(
        'Belum ada nama. Tambah pembeli yang sedang menunggu.\nGeser nama ke kiri untuk menghapusnya.',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 16,
          height: 1.4,
          color: AppColors.onSurfaceVariant,
        ),
      ),
    );
  }
}
