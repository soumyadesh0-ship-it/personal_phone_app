import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'ai/crisis_checker.dart';
import 'ai/crisis_keywords.dart';

/// Result of an on-request AI observation call.
sealed class AiObservationResult {
  const AiObservationResult();
}

class AiObservationSuccess extends AiObservationResult {
  const AiObservationSuccess({required this.observations});

  /// Each item has `'text'` and exact `'quote'` from the user's entry.
  final List<Map<String, String>> observations;
}

class AiCrisisBlocked extends AiObservationResult {
  const AiCrisisBlocked({this.message = kCrisisSupportMessage});

  final String message;
}

class AiError extends AiObservationResult {
  const AiError(this.message);

  final String message;
}

/// THE ONLY file in the application allowed to call an external AI provider.
///
/// - API key is stored in `flutter_secure_storage` (never hardcoded or logged).
/// - Runs on-device [CrisisChecker] BEFORE any network request leaves the phone.
/// - Sends only the single entry's tags and transcript when explicitly requested.
class AiClient {
  AiClient({
    FlutterSecureStorage? storage,
    http.Client? httpClient,
  })  : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(migrateOnAlgorithmChange: true),
            ),
        _httpClient = httpClient ?? http.Client();

  static const String _apiKeyStorageKey = 'personal_phone_app_ai_api_key_v1';
  static const String _providerStorageKey = 'personal_phone_app_ai_provider_v1';
  static const String _geminiModel = 'gemini-2.0-flash';

  final FlutterSecureStorage _storage;
  final http.Client _httpClient;

  Future<String?> readApiKey() => _storage.read(key: _apiKeyStorageKey);

  Future<void> saveApiKey(String key) async {
    final trimmed = key.trim();
    if (trimmed.isEmpty) {
      await _storage.delete(key: _apiKeyStorageKey);
    } else {
      await _storage.write(key: _apiKeyStorageKey, value: trimmed);
    }
  }

  Future<bool> hasApiKey() async {
    final key = await readApiKey();
    return key != null && key.trim().isNotEmpty;
  }

  Future<String> readProvider() async {
    return (await _storage.read(key: _providerStorageKey)) ?? 'gemini';
  }

  Future<void> saveProvider(String provider) =>
      _storage.write(key: _providerStorageKey, value: provider);

  /// Analyses a single entry using prompt `prompts/P2.txt`.
  /// Never runs automatically; always gated by the on-device crisis pre-check.
  Future<AiObservationResult> analyseEntry({
    required List<String> tags,
    required String transcript,
    AssetBundle? bundle,
  }) async {
    // Layer 1: on-device crisis check before any network call.
    if (CrisisChecker.containsCrisisSignal(transcript)) {
      return const AiCrisisBlocked();
    }

    final apiKey = await readApiKey();
    if (apiKey == null || apiKey.trim().isEmpty) {
      return const AiError(
        'No AI API key configured yet. Add one in Settings → AI Provider.',
      );
    }

    final promptTemplate =
        await (bundle ?? rootBundle).loadString('prompts/P2.txt');
    final filledPrompt = promptTemplate
        .replaceAll('{tags}', tags.isEmpty ? 'None' : tags.join(', '))
        .replaceAll('{transcript}', transcript);

    final parts = filledPrompt.split('USER:');
    final systemText = parts.first.replaceFirst('SYSTEM:', '').trim();
    final userText = parts.length > 1 ? parts[1].trim() : transcript;

    try {
      final responseText = await _callGemini(
        apiKey: apiKey.trim(),
        systemPrompt: systemText,
        userPrompt: userText,
      );

      final trimmed = responseText.trim();
      // Layer 2: server-side crisis guard defined in prompt P2.
      if (trimmed.toUpperCase() == 'CRISIS') {
        return const AiCrisisBlocked();
      }

      final cleaned = _stripCodeFences(trimmed);
      final decoded = jsonDecode(cleaned) as Map<String, dynamic>;
      final rawList = decoded['observations'] as List<dynamic>? ?? const [];
      final observations = rawList
          .whereType<Map<String, dynamic>>()
          .map(
            (item) => {
              'text': (item['text'] ?? '').toString(),
              'quote': (item['quote'] ?? '').toString(),
            },
          )
          .where((m) => m['text']!.isNotEmpty)
          .take(3)
          .toList(growable: false);

      return AiObservationSuccess(observations: observations);
    } catch (e) {
      return AiError('AI request failed: $e');
    }
  }

  Future<String> _callGemini({
    required String apiKey,
    required String systemPrompt,
    required String userPrompt,
  }) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$_geminiModel:generateContent',
    );
    final response = await _httpClient.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'x-goog-api-key': apiKey,
      },
      body: jsonEncode({
        'systemInstruction': {
          'parts': [
            {'text': systemPrompt},
          ],
        },
        'contents': [
          {
            'role': 'user',
            'parts': [
              {'text': userPrompt},
            ],
          },
        ],
        'generationConfig': {
          'temperature': 0.2,
          'responseMimeType': 'application/json',
        },
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError('HTTP ${response.statusCode}: ${response.body}');
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = json['candidates'] as List<dynamic>? ?? const [];
    if (candidates.isEmpty) {
      throw StateError('AI returned no response candidates.');
    }
    final content =
        (candidates.first as Map<String, dynamic>)['content'] as Map<String, dynamic>;
    final parts = content['parts'] as List<dynamic>? ?? const [];
    if (parts.isEmpty) {
      throw StateError('AI returned empty content parts.');
    }
    return ((parts.first as Map<String, dynamic>)['text'] ?? '').toString();
  }

  static String _stripCodeFences(String raw) {
    var text = raw.trim();
    if (text.startsWith('```')) {
      text = text.replaceFirst(RegExp(r'^```(?:json)?\s*'), '');
      text = text.replaceFirst(RegExp(r'\s*```$'), '');
    }
    return text.trim();
  }
}
