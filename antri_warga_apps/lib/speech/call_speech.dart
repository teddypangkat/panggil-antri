import '../models/queue_mode.dart';

const _units = <String>[
  'nol',
  'satu',
  'dua',
  'tiga',
  'empat',
  'lima',
  'enam',
  'tujuh',
  'delapan',
  'sembilan',
];

/// Speaks 1..1000 the way a stall caller would, so TTS does not read digits.
String indonesianNumber(int value) {
  if (value < 0 || value > 1000) return '$value';
  if (value == 0) return _units[0];
  if (value == 1000) return 'seribu';
  if (value < 10) return _units[value];
  if (value == 10) return 'sepuluh';
  if (value == 11) return 'sebelas';
  if (value < 20) return '${_units[value - 10]} belas';
  if (value < 100) {
    final tens = value ~/ 10;
    final rest = value % 10;
    final head = '${_units[tens]} puluh';
    return rest == 0 ? head : '$head ${_units[rest]}';
  }
  final hundreds = value ~/ 100;
  final rest = value % 100;
  final head = hundreds == 1 ? 'seratus' : '${_units[hundreds]} ratus';
  return rest == 0 ? head : '$head ${indonesianNumber(rest)}';
}

String callSpeech(QueueMode mode, String label) {
  if (mode == QueueMode.nomor) {
    final number = int.tryParse(label);
    if (number != null) return 'Antrian Nomor ${indonesianNumber(number)}';
  }
  return 'Atas nama $label';
}
