import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

class VoiceService {
  static final VoiceService _instance = VoiceService._internal();
  factory VoiceService() => _instance;
  VoiceService._internal();

  final FlutterTts _tts = FlutterTts();
  final SpeechToText _stt = SpeechToText();
  bool _ttsInitialized = false;
  bool _sttInitialized = false;

  String _ttsLocale(String code) {
    switch (code) {
      case 'kn':
        return 'kn-IN';
      case 'hi':
        return 'hi-IN';
      default:
        return 'en-IN';
    }
  }

  String _sttLocale(String code) {
    switch (code) {
      case 'kn':
        return 'kn_IN';
      case 'hi':
        return 'hi_IN';
      default:
        return 'en_IN';
    }
  }

  Future<void> _initTts() async {
    if (_ttsInitialized) return;
    await _tts.setSpeechRate(0.45);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
    _ttsInitialized = true;
  }

  Future<void> speak(String text, {String languageCode = 'kn'}) async {
    if (text.trim().isEmpty) return;
    await _initTts();
    await _tts.stop();
    await _tts.setLanguage(_ttsLocale(languageCode));
    await _tts.speak(text);
  }

  Future<void> stopSpeaking() async => await _tts.stop();

  Future<bool> initSpeech() async {
    if (_sttInitialized) return true;
    try {
      _sttInitialized = await _stt.initialize(
        onError: (err) => debugPrint('STT error: ${err.errorMsg}'),
      );
    } catch (e) {
      _sttInitialized = false;
    }
    return _sttInitialized;
  }

  Future<void> startListening({
    required String languageCode,
    required Function(String recognizedWords) onResult,
    VoidCallback? onDone,
  }) async {
    if (!await initSpeech()) {
      onDone?.call();
      return;
    }
    await _stt.listen(
      localeId: _sttLocale(languageCode),
      listenFor: const Duration(seconds: 15),
      pauseFor: const Duration(seconds: 3),
      onResult: (result) {
        onResult(result.recognizedWords);
        if (result.finalResult) onDone?.call();
      },
    );
  }

  Future<void> stopListening() async {
    if (_stt.isListening) await _stt.stop();
  }
}