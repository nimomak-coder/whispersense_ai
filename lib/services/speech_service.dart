import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart';

class SpeechService {
  SpeechService() : _speech = SpeechToText();

  final SpeechToText _speech;
  final List<String> _inMemoryBuffer = [];

  static const Map<String, String> _locales = {
    'en': 'en_US',
    'bn': 'bn_BD',
    'hi': 'hi_IN',
    'ar': 'ar_SA',
    'es': 'es_ES',
    'fr': 'fr_FR',
  };

  Future<bool> requestMicPermission() async {
    final status = await Permission.microphone.request();
    return status.isGranted;
  }

  Future<bool> startListening({
    required String languageCode,
    required void Function(String partialOrFinal, bool isFinal) onResult,
  }) async {
    final granted = await requestMicPermission();
    if (!granted) return false;

    final available = await _speech.initialize();
    if (!available) return false;

    _inMemoryBuffer.clear();
    await _speech.listen(
      localeId: _locales[languageCode] ?? 'en_US',
      listenOptions: SpeechListenOptions(
        partialResults: true,
        cancelOnError: false,
      ),
      onResult: (result) {
        final text = result.recognizedWords.trim();
        if (text.isEmpty) return;
        if (result.finalResult) {
          _inMemoryBuffer.add(text);
          if (_inMemoryBuffer.length > 10) {
            _inMemoryBuffer.removeAt(0);
          }
        }
        onResult(text, result.finalResult);
      },
    );
    return true;
  }

  Future<void> stopAndClear() async {
    await _speech.stop();
    await _speech.cancel();
    // Privacy guarantee: immediately wipe in-memory speech buffer.
    _inMemoryBuffer.clear();
  }
}
