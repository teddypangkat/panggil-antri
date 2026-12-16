enum QueueMode {
  nomor,
  atasNama;

  String get label => switch (this) {
        QueueMode.nomor => 'Nomor',
        QueueMode.atasNama => 'Atas Nama',
      };

  static QueueMode fromStorage(String? raw) {
    for (final mode in values) {
      if (mode.name == raw) return mode;
    }
    return QueueMode.nomor;
  }
}
