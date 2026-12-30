import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../models/advice_model.dart';
import '../services/api_service.dart';
import '../services/preferences_service.dart';
import '../services/speech_service.dart';
import '../services/tts_haptic_service.dart';

class CopilotState {
  const CopilotState({
    this.initialized = false,
    this.userId = '',
    this.languageCode = 'en',
    this.consentAccepted = false,
    this.whisperMode = true,
    this.hapticEnabled = true,
    this.hapticStrength = 2,
    this.selectedMode = CopilotMode.scamAlert,
    this.isActive = false,
    this.micActive = false,
    this.cameraActive = false,
    this.elapsedSeconds = 0,
    this.advice = const [],
    this.usage,
    this.errorMessage,
    this.isAnalyzing = false,
  });

  final bool initialized;
  final String userId;
  final String languageCode;
  final bool consentAccepted;
  final bool whisperMode;
  final bool hapticEnabled;
  final int hapticStrength;
  final CopilotMode selectedMode;
  final bool isActive;
  final bool micActive;
  final bool cameraActive;
  final int elapsedSeconds;
  final List<AdviceItem> advice;
  final UsageStatus? usage;
  final String? errorMessage;
  final bool isAnalyzing;

  CopilotState copyWith({
    bool? initialized,
    String? userId,
    String? languageCode,
    bool? consentAccepted,
    bool? whisperMode,
    bool? hapticEnabled,
    int? hapticStrength,
    CopilotMode? selectedMode,
    bool? isActive,
    bool? micActive,
    bool? cameraActive,
    int? elapsedSeconds,
    List<AdviceItem>? advice,
    UsageStatus? usage,
    String? errorMessage,
    bool clearError = false,
    bool? isAnalyzing,
  }) {
    return CopilotState(
      initialized: initialized ?? this.initialized,
      userId: userId ?? this.userId,
      languageCode: languageCode ?? this.languageCode,
      consentAccepted: consentAccepted ?? this.consentAccepted,
      whisperMode: whisperMode ?? this.whisperMode,
      hapticEnabled: hapticEnabled ?? this.hapticEnabled,
      hapticStrength: hapticStrength ?? this.hapticStrength,
      selectedMode: selectedMode ?? this.selectedMode,
      isActive: isActive ?? this.isActive,
      micActive: micActive ?? this.micActive,
      cameraActive: cameraActive ?? this.cameraActive,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      advice: advice ?? this.advice,
      usage: usage ?? this.usage,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isAnalyzing: isAnalyzing ?? this.isAnalyzing,
    );
  }
}

final preferencesProvider = Provider((_) => PreferencesService());
final apiServiceProvider = Provider((_) => ApiService());
final speechServiceProvider = Provider((_) => SpeechService());
final ttsHapticServiceProvider = Provider((_) => TtsHapticService());

final copilotProvider =
    StateNotifierProvider<CopilotController, CopilotState>((ref) {
  return CopilotController(
    ref.read(preferencesProvider),
    ref.read(apiServiceProvider),
    ref.read(speechServiceProvider),
    ref.read(ttsHapticServiceProvider),
  );
});

class CopilotController extends StateNotifier<CopilotState> {
  CopilotController(this._prefs, this._api, this._speech, this._ttsHaptic)
      : super(const CopilotState()) {
    _init();
  }

  final PreferencesService _prefs;
  final ApiService _api;
  final SpeechService _speech;
  final TtsHapticService _ttsHaptic;
  Timer? _timer;
  String? _currentSessionId;

  Future<void> _init() async {
    final userId = await _prefs.getOrCreateUserId();
    final lang = await _prefs.getLanguage();
    final consent = await _prefs.hasAcceptedConsent();
    final whisper = await _prefs.getWhisperMode();
    final haptic = await _prefs.getHapticEnabled();
    final strength = await _prefs.getHapticStrength();

    state = state.copyWith(
      initialized: true,
      userId: userId,
      languageCode: lang,
      consentAccepted: consent,
      whisperMode: whisper,
      hapticEnabled: haptic,
      hapticStrength: strength,
    );
    await refreshUsage();
  }

  Future<void> refreshUsage() async {
    try {
      final usage = await _api.getUsage(state.userId);
      state = state.copyWith(usage: usage, clearError: true);
    } catch (_) {
      // Non-fatal in offline startup.
    }
  }

  Future<void> acceptConsent() async {
    await _prefs.setConsentAccepted(true);
    state = state.copyWith(consentAccepted: true);
  }

  Future<void> setLanguage(String code) async {
    await _prefs.setLanguage(code);
    state = state.copyWith(languageCode: code);
  }

  Future<void> setMode(CopilotMode mode) async {
    state = state.copyWith(selectedMode: mode);
  }

  Future<void> toggleWhisper(bool enabled) async {
    await _prefs.setWhisperMode(enabled);
    if (!enabled) await _ttsHaptic.stopSpeaking();
    state = state.copyWith(whisperMode: enabled);
  }

  Future<void> toggleHaptic(bool enabled) async {
    await _prefs.setHapticEnabled(enabled);
    state = state.copyWith(hapticEnabled: enabled);
  }

  Future<void> startSession() async {
    if (state.isActive) return;
    final sessionId = const Uuid().v4();
    _currentSessionId = sessionId;

    try {
      final usage = await _api.startSession(state.userId, sessionId);
      state = state.copyWith(usage: usage, clearError: true);
    } on ApiException catch (e) {
      state = state.copyWith(errorMessage: e.message);
      return;
    } catch (_) {
      // Allow graceful local fallback message when backend is unreachable.
      state = state.copyWith(
        errorMessage: 'Backend offline. Running in local demo mode.',
      );
    }

    final micStarted = await _speech.startListening(
      languageCode: state.languageCode,
      onResult: (text, isFinal) {
        if (isFinal) {
          analyzeTranscript(text);
        }
      },
    );

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      state = state.copyWith(elapsedSeconds: state.elapsedSeconds + 1);
    });

    state = state.copyWith(
      isActive: true,
      micActive: micStarted,
      cameraActive: state.selectedMode == CopilotMode.scanSituation,
      elapsedSeconds: 0,
      advice: const [],
    );
  }

  Future<void> stopSession() async {
    _timer?.cancel();
    await _speech.stopAndClear();
    await _ttsHaptic.stopSpeaking();
    _currentSessionId = null;
    state = state.copyWith(
      isActive: false,
      micActive: false,
      cameraActive: false,
      isAnalyzing: false,
    );
  }

  Future<void> analyzeTranscript(String transcript) async {
    if (!state.isActive || _currentSessionId == null) return;
    state = state.copyWith(isAnalyzing: true, clearError: true);
    try {
      final items = await _api.analyzeSituation(
        userId: state.userId,
        sessionId: _currentSessionId!,
        mode: state.selectedMode,
        languageCode: state.languageCode,
        transcriptChunk: transcript,
      );
      await _mergeAndAlert(items);
    } catch (_) {
      state = state.copyWith(
        isAnalyzing: false,
        errorMessage: 'Could not reach AI analysis service.',
      );
    }
  }

  Future<void> analyzeCameraFrame(String base64Jpeg) async {
    final sessionId = _currentSessionId ?? const Uuid().v4();
    state = state.copyWith(isAnalyzing: true, clearError: true);
    try {
      final items = await _api.analyzeSituation(
        userId: state.userId,
        sessionId: sessionId,
        mode: CopilotMode.scanSituation,
        languageCode: state.languageCode,
        imageBase64Jpeg: base64Jpeg,
      );
      await _mergeAndAlert(items);
    } catch (_) {
      state = state.copyWith(
        isAnalyzing: false,
        errorMessage: 'Camera frame analysis failed.',
      );
    }
  }

  Future<void> _mergeAndAlert(List<AdviceItem> incoming) async {
    if (incoming.isEmpty) {
      state = state.copyWith(isAnalyzing: false);
      return;
    }
    final combined = [...incoming, ...state.advice];
    combined.sort((a, b) {
      final p = b.level.priority.compareTo(a.level.priority);
      if (p != 0) return p;
      return b.timestamp.compareTo(a.timestamp);
    });
    final trimmed = combined.take(20).toList();
    state = state.copyWith(advice: trimmed, isAnalyzing: false);

    final top = incoming.first;
    await _ttsHaptic.triggerHaptic(
      level: top.level,
      confidence: top.confidence,
      hapticEnabled: state.hapticEnabled,
      strength: state.hapticStrength,
    );
    await _ttsHaptic.speakWhisper(
      text: top.text,
      languageCode: state.languageCode,
      whisperEnabled: state.whisperMode,
    );
  }

  Future<void> deleteLocalData() async {
    await stopSession();
    await _prefs.clearAll();
    state = const CopilotState(initialized: true);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
