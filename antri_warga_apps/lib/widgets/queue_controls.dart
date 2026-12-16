import 'package:flutter/material.dart';

import '../models/queue_mode.dart';
import '../models/queue_range.dart';

class QueueControls extends StatelessWidget {
  const QueueControls({
    required this.mode,
    required this.range,
    required this.isPremium,
    required this.onMode,
    required this.onRange,
    super.key,
  });

  final QueueMode mode;
  final QueueRange range;
  final bool isPremium;
  final ValueChanged<QueueMode> onMode;
  final ValueChanged<QueueRange> onRange;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<QueueMode>(
          showSelectedIcon: false,
          segments: [
            for (final item in QueueMode.values)
              ButtonSegment(value: item, label: Text(item.label)),
          ],
          selected: {mode},
          onSelectionChanged: (selection) => onMode(selection.first),
        ),
        if (mode == QueueMode.nomor) ...[
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final item in QueueRange.values) ...[
                  _RangeChip(
                    range: item,
                    selected: item == range,
                    locked: item.requiresSubscription && !isPremium,
                    onTap: () => onRange(item),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _RangeChip extends StatelessWidget {
  const _RangeChip({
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
    final scheme = Theme.of(context).colorScheme;
    return ChoiceChip(
      label: Text(range.label),
        avatar: locked ? const Icon(Icons.lock, size: 18) : null,
        showCheckmark: false,
      selected: selected,
      onSelected: (_) => onTap(),
      labelStyle: TextStyle(
        fontWeight: FontWeight.w800,
        color: selected ? scheme.onPrimary : scheme.onSurface,
      ),
      selectedColor: scheme.primary,
      backgroundColor: Colors.white,
      side: BorderSide(color: selected ? scheme.primary : const Color(0xFFE7E1D8)),
      visualDensity: VisualDensity.comfortable,
    );
  }
}
