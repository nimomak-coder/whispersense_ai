import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../models/advice_model.dart';

class TtsHapticService {
  TtsHapticService() : _tts = FlutterTts();

  final FlutterTts _tts;
  bool _initialized = false;

  static const Map<String, String> _ttsLocales = {
    'en': 'en-US',
    'bn': 'bn-BD',
    'hi': 'hi-IN',
    'ar': 'ar-SA',
    'es': 'es-ES',
    'fr': 'fr-FR',
  };

  Future<void> _ensureInit() async {
    if (_initialized) return;
    await _tts.setSpeechRate(0.46);
    await _tts.setPitch(1.0);
    await _tts.setVolume(0.65); // Quiet whisper-friendly default
    _initialized = true;
  }

  Future<void> speakWhisper({
    required String text,
    required String languageCode,
    required bool whisperEnabled,
  }) async {
    if (!whisperEnabled || text.trim().isEmpty) return;
    await _ensureInit();
    await _tts.stop();
    await _tts.setLanguage(_ttsLocales[languageCode] ?? 'en-US');
    await _tts.speak(text);
  }

  Future<void> stopSpeaking() async {
    await _tts.stop();
  }

  Future<void> triggerHaptic({
    required WarningLevel level,
    required double confidence,
    required bool hapticEnabled,
    required int strength, // 1 = light, 2 = medium, 3 = strong
  }) async {
    if (!hapticEnabled) return;
    if (level == WarningLevel.critical && confidence >= 0.7) {
      await HapticFeedback.heavyImpact();
      if (strength >= 2) {
        await Future<void>.delayed(const Duration(milliseconds: 120));
        await HapticFeedback.heavyImpact();
      }
      return;
    }
    if (level == WarningLevel.high && confidence >= 0.65) {
      if (strength == 1) {
        await HapticFeedback.lightImpact();
      } else {
        await HapticFeedback.mediumImpact();
      }
    }
  }
}
