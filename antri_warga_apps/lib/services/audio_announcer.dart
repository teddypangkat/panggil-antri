/// Whether the device can speak the calls in Bahasa Indonesia.
enum VoiceStatus {
  /// Indonesian voice is installed and works offline.
  ready,

  /// The engine supports Indonesian but the voice data is not downloaded,
  /// so speech only works while online (Android).
  needsDownload,

  /// The speech engine has no Indonesian voice; calls only play the chime.
  missing,

  /// Not checked yet, or the check failed. Show nothing.
  unknown,
}

abstract class AudioAnnouncer {
  /// Plays the chime, then speaks [speech]. [onStart] runs when this call
  /// actually begins, after any earlier call has finished.
  ///
  /// Returns false when no audio could be produced, or null when this call
  /// was dropped before it started.
  Future<bool?> enqueue({
    required String speech,
    required Future<void> Function() onStart,
  });

  /// Checks the device speech engine for an Indonesian voice.
  Future<VoiceStatus> checkVoice();

  /// Opens the system text-to-speech settings. With [install], prefers the
  /// engine's voice-download screen. Returns false when nothing could open
  /// (always false outside Android).
  Future<bool> openVoiceSettings({required bool install});

  void cancelPending();

  Future<void> dispose();
}
