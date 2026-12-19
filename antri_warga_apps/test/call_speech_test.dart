import 'package:antri_warga_apps/models/queue_mode.dart';
import 'package:antri_warga_apps/speech/call_speech.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads numbers in Indonesian', () {
    expect(indonesianNumber(1), 'satu');
    expect(indonesianNumber(10), 'sepuluh');
    expect(indonesianNumber(11), 'sebelas');
    expect(indonesianNumber(15), 'lima belas');
    expect(indonesianNumber(20), 'dua puluh');
    expect(indonesianNumber(47), 'empat puluh tujuh');
    expect(indonesianNumber(100), 'seratus');
    expect(indonesianNumber(111), 'seratus sebelas');
    expect(indonesianNumber(250), 'dua ratus lima puluh');
    expect(indonesianNumber(1000), 'seribu');
  });

  test('builds the call sentence per mode', () {
    expect(callSpeech(QueueMode.nomor, '12'), 'Antrian Nomor dua belas');
    expect(callSpeech(QueueMode.atasNama, 'Budi'), 'Atas nama Budi');
  });
}
