import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// Stores ONLY non-sensitive app preferences locally.
/// Never stores audio, video, transcripts, or conversation history.
class PreferencesService {
  static const _kLanguage = 'pref_language';
  static const _kConsentAccepted = 'pref_consent_accepted';
  static const _kWhisperMode = 'pref_whisper_mode';
  static const _kHapticEnabled = 'pref_haptic_enabled';
  static const _kHapticStrength = 'pref_haptic_strength';
  static const _kUserId = 'pref_anon_user_id';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<String> getOrCreateUserId() async {
    final prefs = await _prefs;
    var id = prefs.getString(_kUserId);
    if (id == null || id.isEmpty) {
      id = const Uuid().v4();
      await prefs.setString(_kUserId, id);
    }
    return id;
  }

  Future<String> getLanguage() async => (await _prefs).getString(_kLanguage) ?? 'en';
  Future<void> setLanguage(String code) async => (await _prefs).setString(_kLanguage, code);

  Future<bool> hasAcceptedConsent() async => (await _prefs).getBool(_kConsentAccepted) ?? false;
  Future<void> setConsentAccepted(bool value) async => (await _prefs).setBool(_kConsentAccepted, value);

  Future<bool> getWhisperMode() async => (await _prefs).getBool(_kWhisperMode) ?? true;
  Future<void> setWhisperMode(bool value) async => (await _prefs).setBool(_kWhisperMode, value);

  Future<bool> getHapticEnabled() async => (await _prefs).getBool(_kHapticEnabled) ?? true;
  Future<void> setHapticEnabled(bool value) async => (await _prefs).setBool(_kHapticEnabled, value);

  Future<int> getHapticStrength() async => (await _prefs).getInt(_kHapticStrength) ?? 2;
  Future<void> setHapticStrength(int value) async => (await _prefs).setInt(_kHapticStrength, value);

  Future<void> clearAll() async {
    final prefs = await _prefs;
    await prefs.clear();
  }
}
