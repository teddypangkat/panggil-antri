import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'audio_announcer.dart';
import 'serial_audio_queue.dart';

class ChimeTtsAnnouncer implements AudioAnnouncer {
  ChimeTtsAnnouncer({SerialAudioQueue? queue}) : _queue = queue ?? SerialAudioQueue();

  static const chimeAsset = 'audio/chime.wav';

  final SerialAudioQueue _queue;
  AudioPlayer? _player;
  FlutterTts? _tts;
  bool _prepared = false;

  @override
  Future<bool?> enqueue({
    required String speech,
    required Future<void> Function() onStart,
  }) async {
    bool? played;
    try {
      final started = await _queue.enqueue(() async {
        await onStart();
        played = await _play(speech);
      });
      if (!started) return null;
      return played ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  void cancelPending() => _queue.cancelPending();

  @override
  Future<void> dispose() async {
    _queue.cancelPending();
    await _player?.dispose();
    _player = null;
    await _tts?.stop();
    _tts = null;
    _prepared = false;
  }

  Future<bool> _play(String speech) async {
    await _prepare();
    final chimeOk = await _playChime();
    final speechOk = await _speak(speech);
    return chimeOk || speechOk;
  }

  Future<void> _prepare() async {
    if (_prepared) return;
    final player = AudioPlayer();
    await player.setReleaseMode(ReleaseMode.stop);
    _player = player;

    final tts = FlutterTts();
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      await tts.setSharedInstance(true);
      await tts.setIosAudioCategory(
        IosTextToSpeechAudioCategory.playback,
        const [
          IosTextToSpeechAudioCategoryOptions.defaultToSpeaker,
          IosTextToSpeechAudioCategoryOptions.duckOthers,
        ],
      );
    }
    await tts.awaitSpeakCompletion(true);
    await tts.setLanguage('id-ID');
    await tts.setSpeechRate(0.48);
    await tts.setVolume(1.0);
    await tts.setPitch(1.0);
    _tts = tts;
    _prepared = true;
  }

  Future<bool> _playChime() async {
    final player = _player;
    if (player == null) return false;
    try {
      await player.stop();
      final done = player.onPlayerComplete.first.timeout(
        const Duration(seconds: 2),
      );
      await player.play(AssetSource(chimeAsset));
      await done;
      await player.stop();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _speak(String speech) async {
    final tts = _tts;
    if (tts == null || speech.trim().isEmpty) return false;
    final done = Completer<void>();
    tts.setCompletionHandler(() {
      if (!done.isCompleted) done.complete();
    });
    tts.setErrorHandler((_) {
      if (!done.isCompleted) done.complete();
    });
    tts.setCancelHandler(() {
      if (!done.isCompleted) done.complete();
    });
    try {
      await tts.stop();
      await tts.setLanguage('id-ID');
      await tts.speak(speech);
      await done.future.timeout(const Duration(seconds: 20));
      return true;
    } catch (_) {
      return false;
    }
  }
}
