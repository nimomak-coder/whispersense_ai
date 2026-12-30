/// App-wide configuration. Never place API keys or secrets in this file.
class AppConfig {
  const AppConfig._();

  static const String appName = 'WhisperSense AI';
  static const String appVersion = '1.0.0';
  static const String packageId = 'com.whispersense.ai';

  /// Override at build time using:
  /// flutter run --dart-define=BACKEND_BASE_URL=https://your-service.run.app
  static const String backendBaseUrl = String.fromEnvironment(
    'BACKEND_BASE_URL',
    defaultValue: 'http://10.0.2.2:8080',
  );

  /// Official Google AdMob TEST Rewarded Ad Unit IDs.
  /// Replace ONLY after receiving your real IDs from Google AdMob.
  static const String androidRewardedAdUnitId = String.fromEnvironment(
    'ADMOB_ANDROID_REWARDED_ID',
    defaultValue: 'ca-app-pub-3940256099942544/5224354917',
  );
  static const String iosRewardedAdUnitId = String.fromEnvironment(
    'ADMOB_IOS_REWARDED_ID',
    defaultValue: 'ca-app-pub-3940256099942544/1712485313',
  );

  /// Store subscription product ID ($4.99/month target).
  static const String premiumMonthlyProductId = 'whispersense_premium_monthly';

  /// Free tier limits (mirrored and enforced on backend).
  static const int freeMaxSessionsPerDay = 3;
  static const int freeMaxSecondsPerDay = 300; // 5 minutes
}
