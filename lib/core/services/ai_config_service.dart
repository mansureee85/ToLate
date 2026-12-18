import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_service.dart';

/// Supported Gemini multimodal models for audio transcription and smart search.
class GeminiModelOption {
  final String id;
  final String labelBn;

  const GeminiModelOption({required this.id, required this.labelBn});
}

/// Manages runtime Gemini API key, selected model, and voice feature toggle.
/// Editable anytime from the Admin Panel without hardcoding keys in source control.
class AiConfigService extends ChangeNotifier {
  static const String _prefApiKey = 'sys_gemini_api_key';
  static const String _prefModel = 'sys_gemini_model';
  static const String _prefVoiceEnabled = 'sys_voice_input_enabled';
  static const String _prefUpdatedAt = 'sys_gemini_updated_at';
  static const String _prefUpdatedBy = 'sys_gemini_updated_by';

  static const String defaultModel = 'gemini-3.5-flash-lite';

  static const List<GeminiModelOption> supportedModels = [
    GeminiModelOption(
      id: 'gemini-3.5-flash-lite',
      labelBn: 'Gemini 3.5 Flash Lite (প্রস্তাবিত - দ্রুত ও সাশ্রয়ী)',
    ),
    GeminiModelOption(
      id: 'gemini-flash-latest',
      labelBn: 'Gemini Flash Latest (সর্বশেষ স্থিতিশীল সংস্করণ)',
    ),
    GeminiModelOption(
      id: 'gemini-3.5-flash',
      labelBn: 'Gemini 3.5 Flash (উচ্চ নির্ভুলতা)',
    ),
  ];

  static bool isSupportedModel(String id) =>
      supportedModels.any((m) => m.id == id);

  String _apiKey = const String.fromEnvironment('GEMINI_API_KEY');
  String _selectedModel = defaultModel;
  bool _isVoiceEnabled = true;
  bool _isInitialized = false;
  DateTime? _lastUpdatedAt;
  String? _lastUpdatedBy;

  String get apiKey => _apiKey.trim();
  String get selectedModel => _selectedModel;
  bool get isVoiceEnabled => _isVoiceEnabled;
  bool get isInitialized => _isInitialized;
  bool get hasApiKey => _apiKey.trim().isNotEmpty;
  bool get isReadyForVoice => _isVoiceEnabled && hasApiKey;
  DateTime? get lastUpdatedAt => _lastUpdatedAt;
  String? get lastUpdatedBy => _lastUpdatedBy;

  /// Safe masked representation for display and audit logs (never exposes full secret).
  String get maskedApiKey {
    final clean = _apiKey.trim();
    if (clean.isEmpty) return 'কনফিগার করা হয়নি';
    if (clean.length <= 10) return '••••••••';
    return '${clean.substring(0, 6)}••••••••${clean.substring(clean.length - 4)}';
  }

  /// Loads saved configuration from local storage and syncs from Firestore if configured.
  Future<void> initialize() async {
    if (_isInitialized) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedKey = prefs.getString(_prefApiKey);
      if (savedKey != null && savedKey.trim().isNotEmpty) {
        _apiKey = savedKey.trim();
      }
      final savedModel = prefs.getString(_prefModel);
      _selectedModel = savedModel != null && isSupportedModel(savedModel)
          ? savedModel
          : defaultModel;
      _isVoiceEnabled = prefs.getBool(_prefVoiceEnabled) ?? true;

      final updatedStr = prefs.getString(_prefUpdatedAt);
      if (updatedStr != null) {
        _lastUpdatedAt = DateTime.tryParse(updatedStr);
      }
      _lastUpdatedBy = prefs.getString(_prefUpdatedBy);

      // Sync from Firestore system_settings/ai_config when live Firebase is active
      final firestore = FirebaseService.firestore;
      if (firestore != null && FirebaseService.isConfigured) {
        try {
          final doc = await firestore
              .collection('system_settings')
              .doc('ai_config')
              .get()
              .timeout(const Duration(seconds: 3));
          final data = doc.data();
          if (doc.exists && data != null) {
            final remoteKey = (data['geminiApiKey'] as String?)?.trim();
            if (remoteKey != null && remoteKey.isNotEmpty) {
              _apiKey = remoteKey;
              await prefs.setString(_prefApiKey, _apiKey);
            }
            if (data['selectedModel'] is String &&
                isSupportedModel(data['selectedModel'] as String)) {
              _selectedModel = data['selectedModel'] as String;
              await prefs.setString(_prefModel, _selectedModel);
            }
            if (data['isVoiceEnabled'] is bool) {
              _isVoiceEnabled = data['isVoiceEnabled'] as bool;
              await prefs.setBool(_prefVoiceEnabled, _isVoiceEnabled);
            }
          }
        } catch (e) {
          debugPrint('[AiConfigService] Firestore config fetch notice: $e');
        }
      }
    } catch (e) {
      debugPrint('[AiConfigService] Initialization notice: $e');
    } finally {
      _isInitialized = true;
      notifyListeners();
    }
  }

  /// Updates Gemini API settings from the Admin Panel.
  Future<void> updateSettings({
    required String apiKey,
    required String model,
    required bool isVoiceEnabled,
    String? updatedBy,
  }) async {
    _apiKey = apiKey.trim();
    _selectedModel = model.trim().isNotEmpty ? model.trim() : defaultModel;
    _isVoiceEnabled = isVoiceEnabled;
    _lastUpdatedAt = DateTime.now();
    _lastUpdatedBy = updatedBy;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefApiKey, _apiKey);
    await prefs.setString(_prefModel, _selectedModel);
    await prefs.setBool(_prefVoiceEnabled, _isVoiceEnabled);
    await prefs.setString(_prefUpdatedAt, _lastUpdatedAt!.toIso8601String());
    if (updatedBy != null) {
      await prefs.setString(_prefUpdatedBy, updatedBy);
    }

    final firestore = FirebaseService.firestore;
    if (firestore != null && FirebaseService.isConfigured) {
      try {
        await firestore
            .collection('system_settings')
            .doc('ai_config')
            .set({
              'geminiApiKey': _apiKey,
              'selectedModel': _selectedModel,
              'isVoiceEnabled': _isVoiceEnabled,
              'updatedAt': _lastUpdatedAt!.toIso8601String(),
              'updatedBy': updatedBy,
            }, SetOptions(merge: true))
            .timeout(const Duration(seconds: 3));
      } catch (e) {
        debugPrint('[AiConfigService] Firestore config save notice: $e');
      }
    }

    notifyListeners();
  }

  /// Verifies whether a candidate (or saved) Gemini API key is valid and active.
  Future<({bool success, String message})> testConnection({
    String? candidateKey,
    String? candidateModel,
    http.Client? httpClient,
  }) async {
    final keyToTest = (candidateKey ?? _apiKey).trim();
    final modelToTest = (candidateModel ?? _selectedModel).trim();

    if (keyToTest.isEmpty) {
      return (
        success: false,
        message: 'অনুগ্রহ করে আগে একটি Gemini API Key লিখুন।',
      );
    }

    final client = httpClient ?? http.Client();
    try {
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$modelToTest:generateContent',
      );

      final response = await client
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'x-goog-api-key': keyToTest,
            },
            body: jsonEncode({
              'contents': [
                {
                  'parts': [
                    {'text': 'Reply with OK'},
                  ],
                },
              ],
              'generationConfig': {
                'maxOutputTokens': 8,
              },
            }),
          )
          .timeout(const Duration(seconds: 12));

      if (response.statusCode == 200) {
        return (
          success: true,
          message: 'সংযোগ সফল! Gemini API ($modelToTest) সচল রয়েছে।',
        );
      } else if (response.statusCode == 400 || response.statusCode == 403) {
        return (
          success: false,
          message: 'API Key সঠিক নয় বা অনুমতি নেই (HTTP ${response.statusCode})। অনুগ্রহ করে চাবিটি যাচাই করুন।',
        );
      } else if (response.statusCode == 404) {
        return (
          success: false,
          message: 'নির্বাচিত মডেল ($modelToTest) পাওয়া যায়নি। অন্য মডেল নির্বাচন করুন।',
        );
      } else if (response.statusCode == 429) {
        return (
          success: false,
          message: 'কোটা বা রিকোয়েস্ট সীমা অতিক্রম করেছে (HTTP 429)। কিছুক্ষণ পর চেষ্টা করুন।',
        );
      } else {
        return (
          success: false,
          message: 'সার্ভার থেকে অপ্রত্যাশিত সাড়া পাওয়া গেছে (HTTP ${response.statusCode})।',
        );
      }
    } catch (e) {
      return (
        success: false,
        message: 'নেটওয়ার্ক ত্রুটি বা সংযোগ বিচ্ছিন্ন হয়েছে। ইন্টারনেট চেক করুন।',
      );
    } finally {
      if (httpClient == null) {
        client.close();
      }
    }
  }
}
