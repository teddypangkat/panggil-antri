enum QueueRange {
  upTo10(10),
  upTo20(20),
  upTo100(100),
  upTo1000(1000);

  const QueueRange(this.max);

  final int max;

  static const freeLimit = 20;

  /// Ranges above 20 are a paid feature.
  bool get requiresSubscription => max > freeLimit;

  String get label => '1-$max';

  static QueueRange fromMax(int? max) {
    for (final range in values) {
      if (range.max == max) return range;
    }
    return QueueRange.upTo10;
  }
}
