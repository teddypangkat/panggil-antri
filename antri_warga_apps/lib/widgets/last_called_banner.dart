import 'package:flutter/material.dart';

class LastCalledBanner extends StatelessWidget {
  const LastCalledBanner({required this.value, super.key});

  final String? value;

  @override
  Widget build(BuildContext context) {
    final called = value ?? 'Belum ada';
    return Semantics(
      label: 'Terakhir dipanggil: $called',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
        decoration: BoxDecoration(
          color: const Color(0xFF2A211C),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Terakhir dipanggil',
              style: TextStyle(
                color: Color(0xFFF3E6D8),
                fontSize: 14,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              called,
              key: const Key('last-called-value'),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: const Color(0xFFFFF8F1),
                fontSize: value == null ? 32 : 40,
                fontWeight: FontWeight.w800,
                height: 1.05,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
