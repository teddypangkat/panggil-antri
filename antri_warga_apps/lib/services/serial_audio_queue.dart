/// Runs audio jobs one after another. A later tap waits until the chime
/// and speech already in progress have finished.
class SerialAudioQueue {
  Future<void> _tail = Future<void>.value();
  int _epoch = 0;

  /// Returns false when the job was dropped because [cancelPending] ran
  /// before it started.
  Future<bool> enqueue(Future<void> Function() job) {
    final epoch = _epoch;
    final result = _tail.then<bool>((_) async {
      if (epoch != _epoch) return false;
      await job();
      return true;
    });
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  /// Drops jobs that have not started. The job already playing keeps going.
  void cancelPending() {
    _epoch++;
  }
}
