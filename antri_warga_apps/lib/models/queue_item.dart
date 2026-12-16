import 'queue_range.dart';

class QueueItem {
  const QueueItem({required this.id, required this.label});

  final String id;
  final String label;

  Map<String, String> toJson() => {'id': id, 'label': label};

  factory QueueItem.fromJson(Map<String, dynamic> json) {
    return QueueItem(
      id: json['id'] as String? ?? '',
      label: json['label'] as String? ?? '',
    );
  }
}

List<QueueItem> numberQueue(QueueRange range) {
  return List<QueueItem>.generate(range.max, (index) {
    final number = index + 1;
    return QueueItem(id: 'n-$number', label: '$number');
  }, growable: false);
}
