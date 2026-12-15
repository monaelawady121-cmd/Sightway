import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

class VoiceService {
  VoiceService._();

  static final VoiceService instance = VoiceService._();

  final FlutterTts _flutterTts = FlutterTts();

  bool _isInitialized = false;
  bool _isEnabled = true;

  bool get isEnabled => _isEnabled;

  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      await _flutterTts.awaitSpeakCompletion(true);

      final languages = await _flutterTts.getLanguages;

      debugPrint('TTS AVAILABLE LANGUAGES: $languages');

      await _flutterTts.setLanguage('ar-EG');
      await _flutterTts.setSpeechRate(0.45);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);

      _flutterTts.setStartHandler(() {
        debugPrint('TTS: Speech started');
      });

      _flutterTts.setCompletionHandler(() {
        debugPrint('TTS: Speech completed');
      });

      _flutterTts.setErrorHandler((message) {
        debugPrint('TTS ERROR: $message');
      });

      _isInitialized = true;

      debugPrint('TTS INITIALIZED SUCCESSFULLY');
    } catch (e) {
      _isInitialized = false;
      debugPrint('TTS INITIALIZATION FAILED: $e');
    }
  }

  Future<void> speak(String message) async {
    if (!_isEnabled || message.trim().isEmpty) return;

    try {
      if (!_isInitialized) {
        await initialize();
      }

      if (!_isInitialized) {
        debugPrint('TTS NOT INITIALIZED');
        return;
      }

      await _flutterTts.stop();

      final result = await _flutterTts.speak(message);

      debugPrint('TTS SPEAK RESULT: $result');
    } catch (e) {
      debugPrint('TTS SPEAK ERROR: $e');
    }
  }

  Future<void> stop() async {
    await _flutterTts.stop();
  }

  Future<void> setEnabled(bool value) async {
    _isEnabled = value;

    if (!value) {
      await stop();
    }
  }

  Future<void> setSpeechRate(double rate) async {
    await _flutterTts.setSpeechRate(rate);
  }

  Future<void> dispose() async {
    await stop();
  }
}