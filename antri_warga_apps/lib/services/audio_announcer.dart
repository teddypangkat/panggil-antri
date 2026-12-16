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

  void cancelPending();

  Future<void> dispose();
}
