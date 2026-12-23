import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'gemini_ai_service.dart';

class GeminiReceiptService {
  static const List<String> _models = [
    'gemini-3-flash-preview',
    'gemini-3.5-flash-lite',
  ];

  static String _mimeType(String path) {
    final l = path.toLowerCase();
    if (l.endsWith('.png')) return 'image/png';
    if (l.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  static Future<Map<String, dynamic>?> parseImage(File imageFile) async {
    try {
      final apiKey = await GeminiAiService.getApiKey();
      final bytes = await imageFile.readAsBytes();
      final base64Image = base64Encode(bytes);
      final mime = _mimeType(imageFile.path);

      const prompt = '''
You are an expert Bangladeshi receipt, ticket, cash memo, and bill reader.
Read this image carefully (it may be in Bengali or English: e.g. Bangladesh Railway train ticket, bus ticket, supermarket cash memo, pharmacy receipt, bKash/card slip, restaurant bill, utility bill).

Extract structured JSON strictly with:
1. "merchant": Merchant or issuer name (e.g. "Bangladesh Railway", "Shwapno", "Lazz Pharma").
2. "date": Transaction/journey/issue date in "YYYY-MM-DD" format if visible, otherwise "".
3. "totalAmount": Number — the final total payable amount in BDT/Taka.
4. "category": One of: "Transport & Ticket", "Grocery", "Medicine", "Food", "Education", "Shopping", "Mobile Recharge", "Bills", "Office", "Other".
5. "item": Concise description in Bengali or English (for train/bus tickets include route like "Rohanpur → Rajshahi Train Ticket").
6. "note": Extra useful details from the image (e.g. train name, seat/coach, PNR, invoice number, or summary).
7. "paidBy": If payment source is visible ("BRAC Credit Card", "Meghna Credit Card", "bKash", "Nagad", "Rocket", "Pubali Bank"), otherwise "".
8. "items": Array of line items if there are 2+ separate purchased items: [{"item": "...", "quantity": 1, "unit": "pcs", "unitPrice": 0, "amount": 0, "category": "Grocery"}]. For a single ticket/bill return [].

Return ONLY valid JSON without markdown or code fences.
''';

      final body = jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': prompt},
              {
                'inline_data': {
                  'mime_type': mime,
                  'data': base64Image,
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

      for (final model in _models) {
        try {
          final uri = Uri.parse(
            'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey',
          );
          final res = await http
              .post(uri, headers: {'Content-Type': 'application/json'}, body: body)
              .timeout(const Duration(seconds: 30));

          if (res.statusCode == 200) {
            final decoded = jsonDecode(res.body);
            final text = decoded['candidates']?[0]?['content']?['parts']?[0]?['text']?.toString() ?? '';
            if (text.isEmpty) continue;
            final clean = text.replaceAll('```json', '').replaceAll('```', '').trim();
            final parsed = jsonDecode(clean);
            if (parsed is Map<String, dynamic>) return parsed;
          } else {
            debugPrint('GeminiReceiptService ($model) HTTP ${res.statusCode}');
          }
        } catch (e) {
          debugPrint('GeminiReceiptService ($model) error: $e');
        }
      }
    } catch (e) {
      debugPrint('GeminiReceiptService error: $e');
    }
    return null;
  }
}
