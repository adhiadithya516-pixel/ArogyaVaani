import 'package:flutter/foundation.dart';
import '../services/voice_service.dart';

class VoiceProvider extends ChangeNotifier {
  final VoiceService _voiceService = VoiceService();

  bool _isSpeaking = false;
  bool _isListening = false;
  bool _voiceNavEnabled = false;
  bool _hasPromptedOnEntry = false;
  String _recognizedText = '';
  bool _handledCurrentSession = false;

  bool get isSpeaking => _isSpeaking;
  bool get isListening => _isListening;
  bool get voiceNavEnabled => _voiceNavEnabled;
  bool get hasPromptedOnEntry => _hasPromptedOnEntry;
  String get recognizedText => _recognizedText;

  void markPromptedOnEntry() {
    _hasPromptedOnEntry = true;
  }

  void setVoiceNavEnabled(bool enabled) {
    _voiceNavEnabled = enabled;
    notifyListeners();
  }

  Future<void> speak(String text, {required String languageCode}) async {
    _isSpeaking = true;
    notifyListeners();
    await _voiceService.speak(text, languageCode: languageCode);
    _isSpeaking = false;
    notifyListeners();
  }

  Future<void> stopSpeaking() async {
    await _voiceService.stopSpeaking();
    _isSpeaking = false;
    notifyListeners();
  }

  Future<void> startListening({
    required String languageCode,
    Function(String text)? onFinalResult,
  }) async {
    _recognizedText = '';
    _handledCurrentSession = false;
    _isListening = true;
    notifyListeners();

    await _voiceService.startListening(
      languageCode: languageCode,
      onResult: (words) {
        _recognizedText = words;
        notifyListeners();
      },
      onDone: () {
        _isListening = false;
        notifyListeners();
        if (!_handledCurrentSession && _recognizedText.trim().isNotEmpty) {
          _handledCurrentSession = true;
          onFinalResult?.call(_recognizedText);
        }
      },
    );
  }

  Future<void> stopListening({Function(String text)? onFinalResult}) async {
    await _voiceService.stopListening();
    _isListening = false;
    notifyListeners();
    if (!_handledCurrentSession && _recognizedText.trim().isNotEmpty) {
      _handledCurrentSession = true;
      onFinalResult?.call(_recognizedText);
    }
  }
}