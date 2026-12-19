import 'package:flutter/material.dart';

import '../controllers/queue_controller.dart';
import '../models/queue_mode.dart';
import '../models/queue_range.dart';
import '../services/audio_announcer.dart';
import '../theme/app_colors.dart';
import '../widgets/paywall_sheet.dart';
import '../widgets/voice_warning.dart';
import 'queue_screen.dart';

/// First screen: the stall picks the queue type (and number range) for today.
class StartScreen extends StatefulWidget {
  const StartScreen({required this.controller, super.key});

  final QueueController controller;

  @override
  State<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends State<StartScreen> {
  late QueueMode _mode = widget.controller.mode;
  late QueueRange _range = widget.controller.range;
  bool _starting = false;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: widget.controller,
          builder: (context, _) {
            final controller = widget.controller;
            final showPremiumNote =
                controller.subscriptionsEnabled && controller.isPremium;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 32, 16, 16),
                    children: [
                      Text(
                        'Mulai Antrian',
                        style: text.headlineLarge?.copyWith(
                          fontSize: 32,
                          height: 38 / 32,
                          letterSpacing: -0.25,
                          fontWeight: FontWeight.w800,
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Pilih jenis antrian untuk hari ini',
                        style: text.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w500,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 24),
                      _VoiceWarningSlot(controller: widget.controller),
                      Semantics(
                        label: 'Jenis antrian',
                        container: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _ModeCard(
                              key: const Key('card-nomor'),
                              selected: _mode == QueueMode.nomor,
                              icon: Icons.confirmation_number,
                              title: 'Nomor',
                              subtitle: 'Panggil dengan nomor urut',
                              onTap: () =>
                                  setState(() => _mode = QueueMode.nomor),
                              footer: _RangePills(
                                selected: _mode == QueueMode.nomor
                                    ? _range
                                    : null,
                                isLocked: controller.isLocked,
                                onSelected: _onRange,
                              ),
                            ),
                            const SizedBox(height: 16),
                            _ModeCard(
                              key: const Key('card-nama'),
                              selected: _mode == QueueMode.atasNama,
                              icon: Icons.badge,
                              title: 'Atas Nama',
                              subtitle:
                                  'Panggil berdasarkan atas nama pesanan.',
                              onTap: () =>
                                  setState(() => _mode = QueueMode.atasNama),
                            ),
                          ],
                        ),
                      ),
                      if (showPremiumNote) ...[
                        const SizedBox(height: 16),
                        const _PremiumNote(),
                      ],
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: FilledButton(
                    key: const Key('btn-mulai-antrian'),
                    onPressed: _starting ? null : _start,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(56),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 16,
                        height: 20 / 16,
                        letterSpacing: 0.1,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Mulai Antrian'),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward, size: 22),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _onRange(QueueRange range) async {
    if (widget.controller.isLocked(range)) {
      final unlocked = await showPaywall(context, widget.controller);
      if (!mounted || !unlocked || widget.controller.isLocked(range)) return;
    }
    setState(() {
      _mode = QueueMode.nomor;
      _range = range;
    });
  }

  Future<void> _start() async {
    final controller = widget.controller;
    setState(() => _starting = true);
    try {
      await controller.selectMode(_mode);
      if (_mode == QueueMode.nomor) {
        final gate = await controller.selectRange(_range);
        if (gate == RangeGate.needsSubscription) {
          // The subscription lapsed while this screen was open.
          if (mounted) setState(() => _range = controller.range);
          return;
        }
      }
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => QueueScreen(controller: controller),
        ),
      );
      // Coming back: show what is actually active now (it may have been
      // downgraded if the subscription ended).
      if (mounted) {
        setState(() {
          _mode = controller.mode;
          _range = controller.range;
        });
      }
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }
}

/// The voice warning plus its spacing, collapsing to nothing when hidden.
class _VoiceWarningSlot extends StatelessWidget {
  const _VoiceWarningSlot({required this.controller});

  final QueueController controller;

  @override
  Widget build(BuildContext context) {
    final status = controller.voiceStatus;
    if (status != VoiceStatus.missing && status != VoiceStatus.needsDownload) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: VoiceWarning(controller: controller),
    );
  }
}

class _PremiumNote extends StatelessWidget {
  const _PremiumNote();

  @override
  Widget build(BuildContext context) {
    return const Row(
      key: Key('premium-note'),
      children: [
        Icon(Icons.verified, size: 18, color: AppColors.success),
        SizedBox(width: 6),
        Expanded(
          child: Text(
            'Langganan aktif. Rentang 1 – 100 dan 1 – 1000 terbuka.',
            style: TextStyle(
              fontSize: 14,
              height: 20 / 14,
              fontWeight: FontWeight.w600,
              color: AppColors.success,
            ),
          ),
        ),
      ],
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.selected,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.footer,
    super.key,
  });

  final bool selected;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      child: Material(
        color: selected
            ? AppColors.surfaceContainerLow
            : AppColors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: selected
              ? const BorderSide(color: AppColors.primary, width: 2)
              : const BorderSide(color: AppColors.outlineVariant),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.primary
                            : AppColors.surfaceContainer,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        icon,
                        size: 26,
                        color: selected
                            ? AppColors.onPrimary
                            : AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 24,
                              height: 30 / 24,
                              letterSpacing: -0.25,
                              fontWeight: FontWeight.w800,
                              color: AppColors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            subtitle,
                            style: const TextStyle(
                              fontSize: 14,
                              height: 20 / 14,
                              fontWeight: FontWeight.w500,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Icon(
                      selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      size: 28,
                      color: selected
                          ? AppColors.primary
                          : AppColors.onSurfaceVariant,
                    ),
                  ],
                ),
                if (footer != null) ...[const SizedBox(height: 20), footer!],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RangePills extends StatelessWidget {
  const _RangePills({
    required this.selected,
    required this.isLocked,
    required this.onSelected,
  });

  /// Null while the Nomor card is not the chosen mode.
  final QueueRange? selected;
  final bool Function(QueueRange range) isLocked;
  final ValueChanged<QueueRange> onSelected;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Pilihan rentang nomor',
      container: true,
      child: Row(
        children: [
          for (final range in QueueRange.values) ...[
            if (range != QueueRange.values.first) const SizedBox(width: 8),
            Expanded(
              child: _RangePill(
                range: range,
                selected: range == selected,
                locked: isLocked(range),
                onTap: () => onSelected(range),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RangePill extends StatelessWidget {
  const _RangePill({
    required this.range,
    required this.selected,
    required this.locked,
    required this.onTap,
  });

  final QueueRange range;
  final bool selected;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    final foreground = selected ? AppColors.onPrimary : AppColors.onSurface;
    return Semantics(
      button: true,
      selected: selected,
      label: locked ? 'Rentang ${range.label}, perlu langganan' : null,
      child: Material(
        key: ValueKey('range-${range.max}'),
        color: selected ? AppColors.primary : AppColors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.outlineVariant,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (locked) ...[
                        Icon(Icons.lock, size: 13, color: foreground),
                        const SizedBox(width: 3),
                      ],
                      Text(
                        '1 – ${range.max}',
                        style: TextStyle(
                          fontSize: 13,
                          height: 18 / 13,
                          letterSpacing: 0.2,
                          fontWeight: FontWeight.w600,
                          color: foreground,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
