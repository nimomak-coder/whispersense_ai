enum CopilotMode {
  negotiation('negotiation'),
  scamAlert('scam_alert'),
  scanSituation('scan_situation');

  const CopilotMode(this.apiValue);
  final String apiValue;
}

enum WarningLevel {
  info('info'),
  caution('caution'),
  high('high'),
  critical('critical');

  const WarningLevel(this.apiValue);
  final String apiValue;

  static WarningLevel fromString(String? value) {
    return WarningLevel.values.firstWhere(
      (e) => e.apiValue == value?.toLowerCase(),
      orElse: () => WarningLevel.info,
    );
  }

  int get priority {
    switch (this) {
      case WarningLevel.critical:
        return 3;
      case WarningLevel.high:
        return 2;
      case WarningLevel.caution:
        return 1;
      case WarningLevel.info:
        return 0;
    }
  }
}

class AdviceItem {
  const AdviceItem({
    required this.id,
    required this.text,
    required this.level,
    required this.confidence,
    required this.timestamp,
    this.isUncertain = false,
  });

  final String id;
  final String text;
  final WarningLevel level;
  final double confidence;
  final DateTime timestamp;
  final bool isUncertain;

  factory AdviceItem.fromJson(Map<String, dynamic> json, String fallbackId) {
    final conf = (json['confidence'] as num?)?.toDouble() ?? 0.5;
    return AdviceItem(
      id: (json['id'] as String?) ?? fallbackId,
      text: (json['text'] as String?) ?? '',
      level: WarningLevel.fromString(json['level'] as String?),
      confidence: conf.clamp(0.0, 1.0),
      timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ??
          DateTime.now(),
      isUncertain: (json['isUncertain'] as bool?) ?? conf < 0.6,
    );
  }
}

class UsageStatus {
  const UsageStatus({
    required this.sessionsUsed,
    required this.sessionsLimit,
    required this.secondsUsed,
    required this.secondsLimit,
    required this.isPremium,
    required this.bonusSessions,
    required this.resetAtUtc,
  });

  final int sessionsUsed;
  final int sessionsLimit;
  final int secondsUsed;
  final int secondsLimit;
  final bool isPremium;
  final int bonusSessions;
  final String resetAtUtc;

  bool get canStartSession =>
      isPremium ||
      (sessionsUsed < sessionsLimit + bonusSessions &&
          secondsUsed < secondsLimit);

  factory UsageStatus.fromJson(Map<String, dynamic> json) {
    return UsageStatus(
      sessionsUsed: (json['sessionsUsed'] as num?)?.toInt() ?? 0,
      sessionsLimit: (json['sessionsLimit'] as num?)?.toInt() ?? 3,
      secondsUsed: (json['secondsUsed'] as num?)?.toInt() ?? 0,
      secondsLimit: (json['secondsLimit'] as num?)?.toInt() ?? 300,
      isPremium: (json['isPremium'] as bool?) ?? false,
      bonusSessions: (json['bonusSessions'] as num?)?.toInt() ?? 0,
      resetAtUtc: (json['resetAtUtc'] as String?) ?? '',
    );
  }
}
