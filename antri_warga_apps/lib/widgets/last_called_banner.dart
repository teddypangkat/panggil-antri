import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class LastCalledBanner extends StatelessWidget {
  const LastCalledBanner({required this.value, super.key});

  /// What was called last, already formatted (e.g. "#4" or "Budi").
  final String? value;

  @override
  Widget build(BuildContext context) {
    final called = value;
    final headline = called == null
        ? 'Belum ada panggilan'
        : 'Terakhir dipanggil: $called';
    return Semantics(
      liveRegion: true,
      label: headline,
      excludeSemantics: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.primary, width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.campaign, size: 18, color: AppColors.primary),
                SizedBox(width: 6),
                Text(
                  'TERAKHIR DIPANGGIL',
                  style: TextStyle(
                    fontSize: 13,
                    height: 18 / 13,
                    letterSpacing: 0.2,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              headline,
              key: const Key('last-called-value'),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: called == null ? 24 : 32,
                height: called == null ? 30 / 24 : 38 / 32,
                letterSpacing: -0.25,
                fontWeight: FontWeight.w800,
                color: AppColors.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
