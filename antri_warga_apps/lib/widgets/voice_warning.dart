import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../controllers/queue_controller.dart';
import '../services/audio_announcer.dart';
import '../theme/app_colors.dart';

/// Warns when calls cannot be spoken in Bahasa Indonesia and links to the
/// system speech settings. Renders nothing while the voice is fine.
class VoiceWarning extends StatelessWidget {
  const VoiceWarning({required this.controller, super.key});

  final QueueController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final status = controller.voiceStatus;
        if (status != VoiceStatus.missing &&
            status != VoiceStatus.needsDownload) {
          return const SizedBox.shrink();
        }
        final android = defaultTargetPlatform == TargetPlatform.android;
        final download = status == VoiceStatus.needsDownload;
        final title = download
            ? 'Unduh suara Bahasa Indonesia'
            : 'Suara Bahasa Indonesia belum tersedia';
        final body = switch ((download, android)) {
          (true, _) => 'Saat ini suara panggilan butuh internet. Unduh paket suara Indonesia agar tetap bersuara saat offline.',
          (false, true) => 'Panggilan hanya akan berbunyi chime. Pasang "Speech Services by Google", jadikan mesin utama, lalu unduh suara Bahasa Indonesia.',
          (false, false) => 'Panggilan hanya akan berbunyi chime. Buka Pengaturan › Aksesibilitas › Konten Lisan › Suara, lalu unduh suara Bahasa Indonesia.',
        };
        return Semantics(
          container: true,
          liveRegion: true,
          child: Container(
            key: const Key('voice-warning'),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            decoration: BoxDecoration(
              color: AppColors.secondaryContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      download ? Icons.download : Icons.voice_over_off,
                      size: 22,
                      color: AppColors.onSecondaryContainer,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 16,
                              height: 22 / 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSecondaryContainer,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            body,
                            style: const TextStyle(
                              fontSize: 14,
                              height: 20 / 14,
                              fontWeight: FontWeight.w500,
                              color: AppColors.onSecondaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (android)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      key: const Key('btn-voice-settings'),
                      onPressed: () => _open(context),
                      icon: const Icon(Icons.settings_voice, size: 20),
                      label: Text(
                        download ? 'Unduh Suara' : 'Buka Pengaturan Suara',
                      ),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        foregroundColor: AppColors.primary,
                        textStyle: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _open(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final opened = await controller.openVoiceSettings();
    if (opened) return;
    messenger.showSnackBar(
      const SnackBar(
        content: Text(
          'Tidak bisa membuka pengaturan. Buka Pengaturan › Text-to-speech secara manual.',
        ),
      ),
    );
  }
}
