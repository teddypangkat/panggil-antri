import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'audio_announcer.dart';
import 'serial_audio_queue.dart';

class ChimeTtsAnnouncer implements AudioAnnouncer {
  ChimeTtsAnnouncer({SerialAudioQueue? queue})
    : _queue = queue ?? SerialAudioQueue();

  static const chimeAsset = 'audio/chime.wav';
  static const language = 'id-ID';

  /// Handled in android/app/src/main/kotlin/.../MainActivity.kt.
  static const _settingsChannel = MethodChannel(
    'id.jontilo.panggil_antri_app/tts_settings',
  );

  /// On Android every flutter_tts call waits for the engine to bind; a device
  /// without a working engine would otherwise hang forever.
  static const _engineTimeout = Duration(seconds: 5);

  final SerialAudioQueue _queue;
  AudioPlayer? _player;
  Future<FlutterTts>? _tts;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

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
  Future<VoiceStatus> checkVoice() async {
    if (kIsWeb) return VoiceStatus.unknown;
    try {
      final tts = await _ttsReady().timeout(_engineTimeout);
      final available = await tts
          .isLanguageAvailable(language)
          .timeout(_engineTimeout);
      if (available != true) return VoiceStatus.missing;
      if (_isAndroid) {
        // Only Android reports whether the offline voice data is present.
        final installed = await tts
            .isLanguageInstalled(language)
            .timeout(_engineTimeout);
        if (installed != true) return VoiceStatus.needsDownload;
      }
      return VoiceStatus.ready;
    } catch (_) {
      return VoiceStatus.unknown;
    }
  }

  @override
  Future<bool> openVoiceSettings({required bool install}) async {
    if (!_isAndroid) return false;
    try {
      final opened = await _settingsChannel.invokeMethod<bool>('open', {
        'install': install,
      });
      return opened ?? false;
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
    final tts = _tts;
    _tts = null;
    if (tts != null) {
      try {
        await (await tts.timeout(_engineTimeout)).stop();
      } catch (_) {}
    }
  }

  Future<bool> _play(String speech) async {
    await _preparePlayer();
    final chimeOk = await _playChime();
    final speechOk = await _speak(speech);
    return chimeOk || speechOk;
  }

  Future<void> _preparePlayer() async {
    if (_player != null) return;
    final player = AudioPlayer();
    await player.setReleaseMode(ReleaseMode.stop);
    _player = player;
  }

  /// One shared, configured engine for both the voice check and speaking.
  Future<FlutterTts> _ttsReady() {
    return _tts ??= _createTts().catchError((Object error, StackTrace stack) {
      _tts = null;
      Error.throwWithStackTrace(error, stack);
    });
  }

  Future<FlutterTts> _createTts() async {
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
    await tts.setLanguage(language);
    await tts.setSpeechRate(0.48);
    await tts.setVolume(1.0);
    await tts.setPitch(1.0);
    return tts;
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
    if (speech.trim().isEmpty) return false;
    try {
      final tts = await _ttsReady().timeout(_engineTimeout);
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
      await tts.stop();
      await tts.setLanguage(language);
      await tts.speak(speech);
      await done.future.timeout(const Duration(seconds: 20));
      return true;
    } catch (_) {
      return false;
    }
  }
}
