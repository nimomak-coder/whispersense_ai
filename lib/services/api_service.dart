import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/config/app_config.dart';
import '../models/advice_model.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiService {
  ApiService({
    http.Client? client,
    String? baseUrl,
    this.authTokenProvider,
    this.appCheckTokenProvider,
  })  : _client = client ?? http.Client(),
        _baseUrl = baseUrl ?? AppConfig.backendBaseUrl;

  final http.Client _client;
  final String _baseUrl;
  final Future<String?> Function()? authTokenProvider;
  final Future<String?> Function()? appCheckTokenProvider;

  static const Duration _timeout = Duration(seconds: 20);

  Future<Map<String, String>> _headers(String userId) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'X-Client-User-Id': userId,
    };
    final auth = await authTokenProvider?.call();
    if (auth != null && auth.isNotEmpty) {
      headers['Authorization'] = 'Bearer $auth';
    }
    final appCheck = await appCheckTokenProvider?.call();
    if (appCheck != null && appCheck.isNotEmpty) {
      headers['X-Firebase-AppCheck'] = appCheck;
    }
    return headers;
  }

  Future<UsageStatus> getUsage(String userId) async {
    final uri = Uri.parse('$_baseUrl/v1/usage');
    final resp = await _client
        .get(uri, headers: await _headers(userId))
        .timeout(_timeout);
    if (resp.statusCode != 200) {
      throw ApiException('Unable to check daily usage.', statusCode: resp.statusCode);
    }
    return UsageStatus.fromJson(jsonDecode(resp.body) as Map<String, dynamic>);
  }

  Future<UsageStatus> startSession(String userId, String sessionId) async {
    final uri = Uri.parse('$_baseUrl/v1/usage/start');
    final resp = await _client
        .post(
          uri,
          headers: await _headers(userId),
          body: jsonEncode({'sessionId': sessionId}),
        )
        .timeout(_timeout);
    if (resp.statusCode == 429) {
      throw ApiException('Daily free limit reached.', statusCode: 429);
    }
    if (resp.statusCode != 200) {
      throw ApiException('Unable to start session.', statusCode: resp.statusCode);
    }
    return UsageStatus.fromJson(jsonDecode(resp.body) as Map<String, dynamic>);
  }

  Future<List<AdviceItem>> analyzeSituation({
    required String userId,
    required String sessionId,
    required CopilotMode mode,
    required String languageCode,
    String? transcriptChunk,
    String? imageBase64Jpeg,
  }) async {
    final uri = Uri.parse('$_baseUrl/v1/interactions/analyze');
    final payload = <String, dynamic>{
      'sessionId': sessionId,
      'mode': mode.apiValue,
      'language': languageCode,
      'store': false,
      if (transcriptChunk != null && transcriptChunk.trim().isNotEmpty)
        'transcript': transcriptChunk.trim(),
      if (imageBase64Jpeg != null && imageBase64Jpeg.isNotEmpty)
        'imageBase64': imageBase64Jpeg,
    };

    final resp = await _client
        .post(uri, headers: await _headers(userId), body: jsonEncode(payload))
        .timeout(_timeout);

    if (resp.statusCode == 429) {
      throw ApiException('Rate or daily limit reached.', statusCode: 429);
    }
    if (resp.statusCode != 200) {
      throw ApiException('Analysis temporarily unavailable.', statusCode: resp.statusCode);
    }

    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final list = (data['advice'] as List<dynamic>? ?? []);
    return list
        .asMap()
        .entries
        .map((e) => AdviceItem.fromJson(
              e.value as Map<String, dynamic>,
              '${sessionId}_${DateTime.now().millisecondsSinceEpoch}_${e.key}',
            ))
        .toList();
  }

  Future<UsageStatus> claimRewardedSession(
    String userId,
    String rewardToken,
  ) async {
    final uri = Uri.parse('$_baseUrl/v1/rewards/claim');
    final resp = await _client
        .post(
          uri,
          headers: await _headers(userId),
          body: jsonEncode({'rewardToken': rewardToken}),
        )
        .timeout(_timeout);
    if (resp.statusCode != 200) {
      throw ApiException('Could not verify reward.', statusCode: resp.statusCode);
    }
    return UsageStatus.fromJson(jsonDecode(resp.body) as Map<String, dynamic>);
  }

  void dispose() => _client.close();
}
