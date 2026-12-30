import 'package:flutter_test/flutter_test.dart';
import 'package:whispersense_ai/features/localization/app_strings.dart';
import 'package:whispersense_ai/models/advice_model.dart';

void main() {
  group('WarningLevel priority', () {
    test('orders critical above high, caution, and info', () {
      expect(WarningLevel.critical.priority, greaterThan(WarningLevel.high.priority));
      expect(WarningLevel.high.priority, greaterThan(WarningLevel.caution.priority));
      expect(WarningLevel.caution.priority, greaterThan(WarningLevel.info.priority));
    });
  });

  group('AdviceItem.fromJson', () {
    test('marks low confidence items as uncertain', () {
      final item = AdviceItem.fromJson({
        'text': 'Verify independently.',
        'level': 'caution',
        'confidence': 0.4,
      }, 'fallback-1');
      expect(item.id, 'fallback-1');
      expect(item.level, WarningLevel.caution);
      expect(item.isUncertain, isTrue);
    });
  });

  group('AppStrings localization', () {
    test('supports all 6 required languages and Arabic RTL', () {
      expect(AppStrings.languageNames.keys, containsAll(['en', 'bn', 'hi', 'ar', 'es', 'fr']));
      expect(AppStrings.isRtl('ar'), isTrue);
      expect(AppStrings.isRtl('en'), isFalse);
      expect(AppStrings.t('bn', 'disclaimer'), isNotEmpty);
    });
  });

  group('UsageStatus limits', () {
    test('blocks free user after 3 sessions or 300 seconds', () {
      const blocked = UsageStatus(
        sessionsUsed: 3,
        sessionsLimit: 3,
        secondsUsed: 60,
        secondsLimit: 300,
        isPremium: false,
        bonusSessions: 0,
        resetAtUtc: '2026-12-31T00:00:00.000Z',
      );
      expect(blocked.canStartSession, isFalse);

      const premium = UsageStatus(
        sessionsUsed: 10,
        sessionsLimit: 3,
        secondsUsed: 999,
        secondsLimit: 300,
        isPremium: true,
        bonusSessions: 0,
        resetAtUtc: '2026-12-31T00:00:00.000Z',
      );
      expect(premium.canStartSession, isTrue);
    });
  });
}
