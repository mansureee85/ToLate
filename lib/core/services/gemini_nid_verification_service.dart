import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'ai_config_service.dart';

/// Result returned by Gemini Vision NID card verification.
class NidVerificationResult {
  final bool isVerified;
  final bool isGenuineBdNid;
  final bool nidNumberMatches;
  final String? extractedName;
  final String? extractedNidNumber;
  final int confidence;
  final String messageBn;

  const NidVerificationResult({
    required this.isVerified,
    required this.isGenuineBdNid,
    required this.nidNumberMatches,
    this.extractedName,
    this.extractedNidNumber,
    required this.confidence,
    required this.messageBn,
  });
}

/// Verifies Bangladesh National ID (NID / Smart NID) cards using Gemini Vision API.
/// Privacy-first: raw NID images are sent only for instant verification and never saved.
class GeminiNidVerificationService {
  static const String _baseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models';

  /// Normalizes English and Bangla digits into plain ASCII digits for comparison.
  static String normalizeDigits(String input) {
    const bn = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
    var out = input;
    for (var i = 0; i < bn.length; i++) {
      out = out.replaceAll(bn[i], i.toString());
    }
    return out.replaceAll(RegExp(r'[^0-9]'), '');
  }

  /// Parses Gemini's JSON response and applies strict local digit matching.
  static NidVerificationResult parseVerificationJson({
    required String rawText,
    required String enteredNidNumber,
  }) {
    final cleaned = rawText
        .replaceAll('```json', '')
        .replaceAll('```', '')
        .trim();

    final start = cleaned.indexOf('{');
    final end = cleaned.lastIndexOf('}');
    if (start == -1 || end == -1 || end <= start) {
      return const NidVerificationResult(
        isVerified: false,
        isGenuineBdNid: false,
        nidNumberMatches: false,
        confidence: 0,
        messageBn: 'ছবিটি স্পষ্টভাবে পড়া যায়নি। অনুগ্রহ করে পরিষ্কার আলোতে NID-র ছবি তুলুন।',
      );
    }

    final map = jsonDecode(cleaned.substring(start, end + 1)) as Map<String, dynamic>;
    final isGenuine = map['isGenuineBdNid'] == true;
    final extractedNid = (map['extractedNidNumber'] ?? '').toString().trim();
    final extractedName = (map['extractedName'] ?? '').toString().trim();
    final confidence = (map['confidence'] as num?)?.toInt() ?? 0;
    final reasonBn = (map['reasonBn'] ?? '').toString().trim();

    final normEntered = normalizeDigits(enteredNidNumber);
    final normExtracted = normalizeDigits(extractedNid);
    final validExtractedLen = normExtracted.length == 10 ||
        normExtracted.length == 13 ||
        normExtracted.length == 17;
    final numberMatches = normEntered.isEmpty
        ? validExtractedLen
        : (normEntered.length >= 10 &&
            normExtracted.isNotEmpty &&
            normEntered == normExtracted);

    final verified = isGenuine && numberMatches && confidence >= 65;

    String finalMessage;
    if (verified) {
      finalMessage = extractedName.isNotEmpty
          ? 'NID সফলভাবে যাচাই হয়েছে ($extractedName)!'
          : 'আপনার NID সফলভাবে যাচাই হয়েছে!';
    } else if (!isGenuine) {
      finalMessage = reasonBn.isNotEmpty
          ? reasonBn
          : 'ছবিটি বাংলাদেশি জাতীয় পরিচয়পত্র (NID) হিসেবে শনাক্ত হয়নি। অনুগ্রহ করে আসল NID কার্ডের স্পষ্ট ছবি দিন।';
    } else if (!numberMatches) {
      finalMessage = normEntered.isEmpty
          ? 'কার্ডের NID নম্বরটি স্পষ্ট পড়া যায়নি। অনুগ্রহ করে আরও পরিষ্কার ছবি দিন অথবা NID নম্বরটি লিখে দিন।'
          : 'আপনার লেখা NID নম্বরের সাথে কার্ডের নম্বর মেলেনি। নম্বরটি আবার যাচাই করে স্পষ্ট ছবি দিন।';
    } else {
      finalMessage = reasonBn.isNotEmpty
          ? reasonBn
          : 'ছবিটি যথেষ্ট স্পষ্ট নয়। অনুগ্রহ করে ভালো আলোতে আবার চেষ্টা করুন।';
    }

    return NidVerificationResult(
      isVerified: verified,
      isGenuineBdNid: isGenuine,
      nidNumberMatches: numberMatches,
      extractedName: extractedName.isNotEmpty ? extractedName : null,
      extractedNidNumber: normExtracted.isNotEmpty ? normExtracted : null,
      confidence: confidence,
      messageBn: finalMessage,
    );
  }

  /// Sends the NID card front photo to Gemini Vision for real-time verification.
  static Future<NidVerificationResult> verifyNidCard({
    required AiConfigService aiConfig,
    required Uint8List imageBytes,
    required String mimeType,
    required String enteredNidNumber,
    String? profileDisplayName,
  }) async {
    final normEntered = normalizeDigits(enteredNidNumber);
    if (normEntered.isNotEmpty &&
        normEntered.length != 10 &&
        normEntered.length != 13 &&
        normEntered.length != 17) {
      return const NidVerificationResult(
        isVerified: false,
        isGenuineBdNid: false,
        nidNumberMatches: false,
        confidence: 0,
        messageBn: 'সঠিক ১০, ১৩ অথবা ১৭ ডিজিটের বাংলাদেশি NID নম্বর দিন।',
      );
    }

    if (!aiConfig.hasApiKey) {
      return const NidVerificationResult(
        isVerified: false,
        isGenuineBdNid: false,
        nidNumberMatches: false,
        confidence: 0,
        messageBn: 'Gemini AI কী সেট করা নেই। অনুগ্রহ করে অ্যাডমিন প্যানেল থেকে API Key যুক্ত করুন।',
      );
    }

    final model = aiConfig.selectedModel.isNotEmpty
        ? aiConfig.selectedModel
        : AiConfigService.defaultModel;
    final uri = Uri.parse('$_baseUrl/$model:generateContent?key=${aiConfig.apiKey}');

    final prompt = '''
You are a strict Bangladesh National ID (NID / Smart NID) document verifier.
Inspect the attached image carefully and respond ONLY with a valid JSON object (no markdown, no explanation outside JSON):
{
  "isGenuineBdNid": true or false,
  "extractedName": "Name printed on the NID card or empty string",
  "extractedNidNumber": "Exact digits of ID NO / NID No printed on the card (English digits only) or empty string",
  "confidence": integer 0 to 100,
  "reasonBn": "Short concise Bangla explanation if rejected or blurry, else empty string"
}

Rules:
- Set isGenuineBdNid=true ONLY if the photo clearly shows a real Bangladesh National ID card (Smart NID or laminated NID) with official layout ("জাতীয় পরিচয় পত্র" / "National ID Card" / Bangladesh govt crest).
- Reject random objects, blank screens, selfies without NID, or unreadable blurry images (isGenuineBdNid=false).
- User entered NID number: ${normEntered.isEmpty ? 'Not provided (extract directly from card)' : normEntered}
- User profile name: ${profileDisplayName ?? 'Unknown'}
''';

    final body = jsonEncode({
      'contents': [
        {
          'parts': [
            {'text': prompt},
            {
              'inlineData': {
                'mimeType': mimeType.startsWith('image/') ? mimeType : 'image/jpeg',
                'data': base64Encode(imageBytes),
              },
            },
          ],
        },
      ],
      'generationConfig': {
        'temperature': 0.1,
        'maxOutputTokens': 256,
      },
    });

    try {
      final response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: body,
          )
          .timeout(const Duration(seconds: 25));

      if (response.statusCode != 200) {
        return NidVerificationResult(
          isVerified: false,
          isGenuineBdNid: false,
          nidNumberMatches: false,
          confidence: 0,
          messageBn: 'Gemini AI সার্ভার থেকে সাড়া পাওয়া যায়নি (${response.statusCode})। আবার চেষ্টা করুন।',
        );
      }

      final jsonResp = jsonDecode(response.body) as Map<String, dynamic>;
      final candidates = jsonResp['candidates'] as List<dynamic>?;
      final text = candidates != null && candidates.isNotEmpty
          ? ((candidates.first['content']?['parts'] as List<dynamic>?)
                  ?.first?['text']
                  ?.toString() ??
              '')
          : '';

      return parseVerificationJson(
        rawText: text,
        enteredNidNumber: normEntered,
      );
    } catch (_) {
      return const NidVerificationResult(
        isVerified: false,
        isGenuineBdNid: false,
        nidNumberMatches: false,
        confidence: 0,
        messageBn: 'ইন্টারনেট সংযোগ বা AI যাচাইয়ে সমস্যা হয়েছে। অনুগ্রহ করে আবার চেষ্টা করুন।',
      );
    }
  }
}
