import 'package:flutter/material.dart';

class QueueTile extends StatelessWidget {
  const QueueTile({
    required this.label,
    required this.highlighted,
    required this.announcing,
    required this.onCall,
    super.key,
  });

  final String label;
  final bool highlighted;
  final bool announcing;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: highlighted ? const Color(0xFFF8E7D8) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: highlighted ? const Color(0xFFE2B08A) : const Color(0xFFE7E1D8),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.tonalIcon(
                onPressed: onCall,
                icon: Icon(announcing ? Icons.graphic_eq : Icons.volume_up_rounded),
                label: Text(announcing ? 'Memanggil' : 'Bunyi'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(124, 48),
                  backgroundColor: announcing
                      ? scheme.secondaryContainer
                      : scheme.primaryContainer,
                  foregroundColor: scheme.onPrimaryContainer,
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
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
