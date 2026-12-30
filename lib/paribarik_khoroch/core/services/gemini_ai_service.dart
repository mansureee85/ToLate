import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dynamic_ai_rules_service.dart';
import 'voice_learning_service.dart';

class GeminiAiService {
  static const String defaultApiKey = String.fromEnvironment('GEMINI_API_KEY');
  static const String _prefKeyCustomApiKey = 'custom_gemini_api_key';
  static const String _model = 'gemini-3.5-flash-lite';
  static const String _fallbackModel = 'gemini-3-flash-preview';
  static const String _stableFallbackModel = 'gemini-2.5-flash';
  static String? lastAudioError;

  static Future<http.Response?> _postWithFallback(
    String apiKey,
    String requestBody,
    Duration timeout, {
    bool preferFlashPreview = false,
  }) async {
    final models = preferFlashPreview
        ? [_fallbackModel, _model, _stableFallbackModel]
        : [_model, _fallbackModel, _stableFallbackModel];
    String? lastErr;
    for (final model in models) {
      for (int attempt = 0; attempt < 2; attempt++) {
        try {
          final endpoint =
              'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey';
          final res = await http
              .post(
                Uri.parse(endpoint),
                headers: {'Content-Type': 'application/json'},
                body: requestBody,
              )
              .timeout(timeout);
          if (res.statusCode == 200) {
            lastAudioError = null;
            return res;
          }
          lastErr = 'HTTP ${res.statusCode}';
          debugPrint('Gemini [$model] HTTP ${res.statusCode}: ${res.body}');
          if ((res.statusCode == 503 || res.statusCode == 429) && attempt == 0) {
            await Future.delayed(const Duration(milliseconds: 900));
            continue;
          }
          break;
        } catch (e) {
          lastErr = e.toString().contains('TimeoutException')
              ? 'ইন্টারনেট ধীরগতির কারণে সময় শেষ হয়েছে (Timeout)'
              : 'ইন্টারনেট কানেকশন সমস্যা';
          debugPrint('Gemini [$model] error: $e');
          break;
        }
      }
    }
    lastAudioError = lastErr;
    return null;
  }

  /// Get currently active Gemini API Key
  static Future<String> getApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    final customKey = prefs.getString(_prefKeyCustomApiKey);
    if (customKey != null && customKey.trim().isNotEmpty) {
      return customKey.trim();
    }
    return defaultApiKey;
  }

  /// Save custom API key
  static Future<void> setApiKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    if (key.trim().isEmpty) {
      await prefs.remove(_prefKeyCustomApiKey);
    } else {
      await prefs.setString(_prefKeyCustomApiKey, key.trim());
    }
  }

  /// Reset to default system API key
  static Future<void> resetToDefault() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefKeyCustomApiKey);
  }

  /// Test any API key validity against Google Gemini endpoint
  static Future<bool> testApiKey(String key) async {
    try {
      final endpoint = 'https://generativelanguage.googleapis.com/v1beta/models?key=${key.trim()}';
      final res = await http.get(Uri.parse(endpoint)).timeout(const Duration(seconds: 8));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// DIRECT AUDIO MULTIMODAL PARSING VIA GEMINI
  /// Sends raw recorded audio file directly to Gemini Flash Multimodal Audio Model.
  /// Bypasses device Google Speech Recognition completely, supporting full Bengali native dialect!
  static Future<Map<String, dynamic>?> parseAudioDirectly({
    required File audioFile,
    required List<String> familyMembers,
    required List<String> availableAccounts,
  }) async {
    try {
      lastAudioError = null;
      final apiKey = await getApiKey();

      final bytes = await audioFile.readAsBytes();
      if (bytes.length < 1500) {
        lastAudioError = 'মাইক্রোফোনে কোনো শব্দ রেকর্ড হয়নি (ফোন কল বা অন্য অ্যাপ মাইক ব্যবহার করছে কিনা দেখুন)।';
        return null;
      }
      final base64Audio = base64Encode(bytes);

      // Determine mime type based on extension (Gemini accepts audio/mp4 for .m4a)
      String mimeType = 'audio/mp4';
      final pathLower = audioFile.path.toLowerCase();
      if (pathLower.endsWith('.wav')) {
        mimeType = 'audio/wav';
      } else if (pathLower.endsWith('.mp3')) {
        mimeType = 'audio/mp3';
      } else if (pathLower.endsWith('.aac')) {
        mimeType = 'audio/aac';
      } else if (pathLower.endsWith('.m4a')) {
        mimeType = 'audio/mp4';
      }

      final dynamicRules = DynamicAiRulesService.instance.getPromptAddition() +
          VoiceLearningService.instance.getFewShotPromptAddition();
      final prompt = '''
Listen to this audio carefully. The speaker is talking in Bengali, Banglish, or English about a financial expense or income in Bangladesh.
Known family members: ${familyMembers.join(', ')}.
Available accounts: ${availableAccounts.join(', ')}.
$dynamicRules
Extract structured JSON strictly with:
1. "transcription": Exact words spoken by the user in Bengali script.
2. "amount": Number (total money/taka).
3. "forWhom": Member name, 'Office', or 'Family'. If related to office/daptorik/khata/pen/conveyance for office, set "forWhom": "Office".
4. "category": Standard category (e.g., Office Personal, Office Meal, Office, Transport, Medicine, Grocery, Food, Salary, etc.). Note: Office tea/snacks/ছোলা/বুট/ছানা/নাস্তা = "Office Personal" (NOT "Office Meal").
5. "subcategory": Specific subcategory if applicable.
6. "item": Concise description of what was purchased or done. If colleagues/companions ate together (e.g. আমি আর পরাগ), include them concisely like "ছোলা বুট (আমি ও পরাগ)".
7. "paidBy": Payment method or account. Default to 'Mansur Pocket' if cash/pocket or unspecified.
8. "isOffice": true if related to office or office duties, otherwise false.
9. "isReimbursable": true if reimbursable from office, otherwise false.
10. "isIncome": true if salary, bonus, or income, otherwise false.
11. "splits": Optional array. If the user mentions 2 or more separate items/snacks/food with individual prices (e.g. ছোলা বুট ৪০ টাকা আর দুধের ছানা ৬০ টাকা), shares for multiple family members, OR payment split across 2+ accounts, ALWAYS return each item separately in "splits" with its own "item", "amount", "category", "forWhom", and "paidBy". Otherwise return [].

Return ONLY a valid JSON object without any code fences or markdown:
{
  "transcription": "...",
  "amount": 100.0,
  "forWhom": "Office",
  "category": "Office Purchase",
  "subcategory": "Office Purchase",
  "item": "অফিসের খাতা ক্রয়",
  "paidBy": "Mansur Pocket",
  "isOffice": true,
  "isReimbursable": true,
  "isIncome": false
}
''';

      final requestBody = jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': prompt},
              {
                'inline_data': {
                  'mime_type': mimeType,
                  'data': base64Audio,
                }
              }
            ]
          }
        ],
        'generationConfig': {
          'temperature': 0.1,
          'responseMimeType': 'application/json',
        }
      });

      final response = await _postWithFallback(
        apiKey,
        requestBody,
        const Duration(seconds: 25),
        preferFlashPreview: true,
      );

      if (response != null && response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final candidates = data['candidates'] as List?;
        if (candidates != null && candidates.isNotEmpty) {
          final content = candidates[0]['content'];
          final parts = content['parts'] as List?;
          if (parts != null && parts.isNotEmpty) {
            String rawJson = parts[0]['text'] ?? '{}';
            rawJson = rawJson.replaceAll('```json', '').replaceAll('```', '').trim();
            // In case of surrounding text, extract JSON substring
            final startIdx = rawJson.indexOf('{');
            final endIdx = rawJson.lastIndexOf('}');
            if (startIdx != -1 && endIdx != -1 && endIdx >= startIdx) {
              rawJson = rawJson.substring(startIdx, endIdx + 1);
            }
            return jsonDecode(rawJson) as Map<String, dynamic>;
          }
        }
      }
    } catch (_) {}
    return null;
  }

  /// Parses typed or transcribed text into structured JSON using Gemini AI
  static Future<Map<String, dynamic>?> parseVoiceExpense({
    required String promptText,
    required List<String> familyMembers,
    required List<String> availableAccounts,
  }) async {
    try {
      final apiKey = await getApiKey();

      final dynamicRules = DynamicAiRulesService.instance.getPromptAddition() +
          VoiceLearningService.instance.getFewShotPromptAddition();
      final systemInstruction = '''
You are an expert Bangladeshi Family & Office Expense accounting assistant.
Your job is to analyze spoken or typed financial transaction sentences (in Bengali, Banglish, or English) and extract structured data.
$dynamicRules
Rules:
1. "amount": Number (extract total taka/amount).
2. "forWhom": Which family member or 'Office' or 'Family'. Known members: ${familyMembers.join(', ')}. If related to office/daptorik/khata/pen/conveyance for work, set "forWhom": "Office".
3. "category": Standard category (e.g., Office Personal, Office Meal, Office, Medicine, Grocery, Transport, Food, Education, Bills, Shopping, Electronics, Charity / Donation, Salary, Other). Note: Office tea/snacks/ছোলা/বুট/ছানা/নাস্তা = "Office Personal" (NOT "Office Meal").
4. "subcategory": Specific subcategory if applicable (e.g. 'Office Purchase', 'Office Meal Bazar', 'Office Meal Payment', 'Official Travel', 'Bike Fuel', 'General').
5. "item": Concise description of item/reason in Bengali or English. If colleagues/companions ate together (e.g. আমি আর পরাগ), include them concisely like "ছোলা বুট (আমি ও পরাগ)".
6. "paidBy": Payment method or account from available options: ${availableAccounts.join(', ')}. Default to 'Mansur Pocket' or 'Cash' if not specified.
7. "isOffice": true if related to office or office duties, otherwise false.
8. "isReimbursable": true if office purchase/conveyance to be reimbursed from company.
9. "isIncome": true if this is salary/bonus/incoming money, otherwise false.
10. "splits": Optional array. If the user mentions 2 or more separate items/snacks/food with individual prices (e.g. ছোলা বুট ৪০ টাকা আর দুধের ছানা ৬০ টাকা) OR shares for multiple family members, ALWAYS return each item separately in "splits" with its own "item", "amount", "category", "forWhom", and "paidBy". Otherwise return [].

Sentence: "$promptText"

Return ONLY a valid JSON object without markdown or code fences:
{
  "amount": 100.0,
  "forWhom": "Office",
  "category": "Office Purchase",
  "subcategory": "Office Purchase",
  "item": "খাতা ক্রয়",
  "paidBy": "Mansur Pocket",
  "isOffice": true,
  "isReimbursable": true,
  "isIncome": false
}
''';

      final requestBody = jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': systemInstruction}
            ]
          }
        ],
        'generationConfig': {
          'temperature': 0.1,
          'responseMimeType': 'application/json',
        }
      });

      final response = await _postWithFallback(
        apiKey,
        requestBody,
        const Duration(seconds: 12),
      );

      if (response != null && response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final candidates = data['candidates'] as List?;
        if (candidates != null && candidates.isNotEmpty) {
          final content = candidates[0]['content'];
          final parts = content['parts'] as List?;
          if (parts != null && parts.isNotEmpty) {
            String rawJson = parts[0]['text'] ?? '{}';
            rawJson = rawJson.replaceAll('```json', '').replaceAll('```', '').trim();
            return jsonDecode(rawJson) as Map<String, dynamic>;
          }
        }
      }
    } catch (_) {}
    return null;
  }
}
