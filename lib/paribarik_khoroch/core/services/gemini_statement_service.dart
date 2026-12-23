import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../app/constants/app_constants.dart';
import '../../features/ai/statements/models/parsed_statement_item.dart';
import 'gemini_ai_service.dart';

class GeminiStatementService {
  static const List<String> _models = [
    'gemini-3-flash-preview',
    'gemini-3.5-flash-lite',
  ];

  static String _mimeType(String path) {
    final l = path.toLowerCase();
    if (l.endsWith('.pdf')) return 'application/pdf';
    if (l.endsWith('.png')) return 'image/png';
    if (l.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  static String? _normalizeSource(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final l = raw.toLowerCase();
    if (l.contains('brac')) return AppConstants.cardBrac;
    if (l.contains('meghna')) return AppConstants.cardMeghna;
    if (l.contains('pubali')) return AppConstants.accountPubaliBank;
    if (l.contains('bkash') || l.contains('বিকাশ')) return AppConstants.accountBkash;
    if (l.contains('nagad') || l.contains('নগদ')) return AppConstants.accountNagad;
    if (l.contains('rocket') || l.contains('রকেট')) return AppConstants.accountRocket;
    return null;
  }

  static String? _normalizeMode(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final l = raw.toLowerCase();
    if (l.contains('train') || l.contains('rail')) return 'train';
    if (l.contains('bus')) return 'bus';
    if (l.contains('auto')) return 'auto';
    if (l.contains('cng')) return 'cng';
    if (l.contains('rickshaw')) return 'rickshaw';
    if (l.contains('van')) return 'van';
    if (l.contains('bike')) return 'bike';
    return 'other';
  }

  static Future<ParsedStatementResult> parseFile(File file, {String? extractedText}) async {
    try {
      final apiKey = await GeminiAiService.getApiKey();
      final useTextOnly = extractedText != null && extractedText.trim().isNotEmpty;
      final parts = <Map<String, dynamic>>[];

      const prompt = '''
Read this Bangladeshi bank statement, credit card statement, mobile wallet receipt, or transport ticket (PDF or image).
1. Auto-detect which payment account/card was used if shown (e.g. "BRAC Bank Credit Card", "Meghna Bank Credit Card", "Pubali Bank", "bKash", "Nagad", "Rocket", or "" if not shown).
2. Extract all real debit/purchase expense transactions (skip opening balance, closing balance, total due, credit/payment rows).
3. If an item is a train/bus/air/transport ticket (e.g. Bangladesh Railway e-ticket), set category="Transport" and extract fromLocation, toLocation, and transportMode ("train", "bus", "auto", "cng", "rickshaw", "other").

Return ONLY valid JSON without markdown:
{
  "detectedSource": "",
  "transactions": [
    {
      "date": "YYYY-MM-DD",
      "merchant": "Concise merchant or description",
      "amount": 1200.0,
      "category": "One of: Grocery, Food, Transport, Medical, Education, Shopping, Bills, Electronics, Office, Other",
      "forWhom": "Family",
      "fromLocation": "",
      "toLocation": "",
      "transportMode": ""
    }
  ]
}
''';

      if (useTextOnly) {
        parts.add({'text': '$prompt\n\nStatement Text:\n$extractedText'});
      } else {
        final bytes = await file.readAsBytes();
        final base64Data = base64Encode(bytes);
        final mime = _mimeType(file.path);
        parts.add({'text': prompt});
        parts.add({'inline_data': {'mime_type': mime, 'data': base64Data}});
      }

      final body = jsonEncode({
        'contents': [
          {'parts': parts}
        ],
        'generationConfig': {
          'temperature': 0.1,
          'responseMimeType': 'application/json',
        }
      });

      for (final model in _models) {
        try {
          final uri = Uri.parse(
            'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey',
          );
          final res = await http
              .post(uri, headers: {'Content-Type': 'application/json'}, body: body)
              .timeout(const Duration(seconds: 40));

          if (res.statusCode == 200) {
            final text = jsonDecode(res.body)['candidates']?[0]?['content']?['parts']?[0]?['text']?.toString() ?? '';
            if (text.isEmpty) continue;
            final clean = text.replaceAll('```json', '').replaceAll('```', '').trim();
            final decoded = jsonDecode(clean);
            final detectedSource = decoded is Map ? _normalizeSource(decoded['detectedSource']?.toString()) : null;
            final list = decoded is Map ? decoded['transactions'] : null;
            if (list is List) {
              final out = <ParsedStatementItem>[];
              for (final raw in list) {
                if (raw is! Map) continue;
                final amt = (raw['amount'] is num) ? (raw['amount'] as num).toDouble() : 0.0;
                if (amt <= 0) continue;
                final dStr = raw['date']?.toString().trim() ?? '';
                final from = raw['fromLocation']?.toString().trim();
                final to = raw['toLocation']?.toString().trim();
                final mode = _normalizeMode(raw['transportMode']?.toString());
                out.add(ParsedStatementItem(
                  date: DateTime.tryParse(dStr) ?? DateTime.now(),
                  merchant: (raw['merchant'] ?? 'Transaction').toString().trim(),
                  amount: amt,
                  category: (raw['category'] ?? 'Other').toString().trim(),
                  forWhom: (raw['forWhom'] ?? 'Family').toString().trim(),
                  fromLocation: (from != null && from.isNotEmpty) ? from : null,
                  toLocation: (to != null && to.isNotEmpty) ? to : null,
                  transportMode: mode,
                ));
              }
              return ParsedStatementResult(detectedSource: detectedSource, items: out);
            }
          }
        } catch (e) {
          debugPrint('GeminiStatementService ($model) error: $e');
        }
      }
    } catch (e) {
      debugPrint('GeminiStatementService error: $e');
    }
    return const ParsedStatementResult(items: []);
  }
}
