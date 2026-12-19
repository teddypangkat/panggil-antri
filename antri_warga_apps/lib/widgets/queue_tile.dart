import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class QueueTile extends StatelessWidget {
  const QueueTile({
    required this.label,
    required this.highlighted,
    required this.announcing,
    required this.onCall,
    super.key,
  });

  final String label;

  /// True for the entry that was called last.
  final bool highlighted;

  /// True while this entry's chime and speech are playing.
  final bool announcing;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: highlighted
              ? AppColors.surfaceContainerLow
              : AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: highlighted ? AppColors.primary : AppColors.outlineVariant,
            width: highlighted ? 2 : 1,
          ),
        ),
        child: Padding(
          // Keep the row height steady when the border thickens.
          padding: EdgeInsets.fromLTRB(
            highlighted ? 23 : 24,
            highlighted ? 11 : 12,
            highlighted ? 11 : 12,
            highlighted ? 11 : 12,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 24,
                    height: 30 / 24,
                    letterSpacing: -0.25,
                    fontWeight: FontWeight.w800,
                    color: highlighted
                        ? AppColors.primary
                        : AppColors.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: onCall,
                icon: Icon(
                  announcing ? Icons.graphic_eq : Icons.volume_up,
                  size: 22,
                ),
                label: Text(announcing ? 'Memanggil' : 'Bunyi'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(112, 52),
                  backgroundColor: announcing
                      ? AppColors.primaryContainer
                      : AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
