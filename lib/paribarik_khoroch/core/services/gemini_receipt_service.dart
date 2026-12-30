import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'gemini_ai_service.dart';

class GeminiReceiptService {
  static const List<String> _models = [
    'gemini-3-flash-preview',
    'gemini-3.5-flash-lite',
    'gemini-2.5-flash',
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
3. "subtotal": Number — subtotal BEFORE discount if printed on the receipt, otherwise 0.
4. "discount": Number — total discount / order discount / rebate / less amount as a positive number (e.g. 11.33). Put 0 if there is NO discount on the receipt.
5. "totalAmount": Number — the final payable Grand Total AFTER subtracting any discount, in BDT/Taka.
6. "category": One of: "Transport & Ticket", "Grocery", "Medicine", "Food", "Education", "Shopping", "Mobile Recharge", "Bills", "Office", "Other".
7. "item": Concise standardized description in Bengali or English. IMPORTANT: Always unify closely related names: use "ভর্তি / সেশন ফি" for any Admission Fee / Session Charge / ভর্তি ফি / সেশন চার্জ; use "বিদ্যুৎ বিল" for any Electricity / Prepaid Meter / NESCO / Palli Bidyut bill; for train/bus tickets include route like "Rohanpur → Rajshahi Train Ticket".
8. "note": Extra useful details from the image (e.g. train name, seat/coach, PNR, invoice number, student/patient name, or summary).
9. "paidBy": If payment source is visible ("BRAC Credit Card", "Meghna Credit Card", "bKash", "Nagad", "Rocket", "Pubali Bank"), otherwise "".
10. "forWhom": Check carefully for any student name, patient name, passenger name, or recipient name printed on the receipt/fee slip/prescription/ticket. Match to: "Samia Rahman", "Saria Rahman", "Mayaz Rahman", "Mansur Rahman", "Sarmin Khatun", "Majibur Rahman (Abba)", "Manjarul (Vatija)", or "Office". Use "Family" ONLY if no specific person is named.
11. "items": Array of line items if there are 2+ separate purchased items: [{"item": "...", "quantity": 1, "unit": "pcs", "unitPrice": 0, "amount": 0, "category": "Grocery", "forWhom": "Family"}]. Keep each item's printed line total in "amount". For a single ticket/bill return [].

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
