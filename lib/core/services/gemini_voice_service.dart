import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import '../../data/models/building_model.dart';
import '../constants/property_enums.dart';
import '../errors/app_error.dart';
import '../speech/audio_recorder_adapter.dart';
import 'ai_config_service.dart';
import 'voice_learning_service.dart';

/// Structured property search parameters extracted from natural Bangla/English speech.
/// Mirrors all manual SearchWizardScreen parameters for 100% search parity.
class VoiceSearchExtraction {
  final String transcript;
  final PropertyIntent? intent;
  final String? division;
  final String? district;
  final String? upazilaThana;
  final String? unionWard;
  final String? area;
  final double? minPrice;
  final double? maxPrice;
  final int? minBedrooms;
  final int? minBathrooms;
  final List<String> amenities;

  const VoiceSearchExtraction({
    required this.transcript,
    this.intent,
    this.division,
    this.district,
    this.upazilaThana,
    this.unionWard,
    this.area,
    this.minPrice,
    this.maxPrice,
    this.minBedrooms,
    this.minBathrooms,
    this.amenities = const [],
  });
}

/// Structured full building / mess / hostel blueprint extracted from voice description.
class VoiceBuildingSetupExtraction {
  final String transcript;
  final String? buildingName;
  final String? buildingType;
  final String? division;
  final String? district;
  final String? upazilaThana;
  final String? area;
  final String? addressText;
  final int? totalFloors;
  final String? gasType;
  final String? contactPhone;
  final List<String> amenities;
  final List<BuildingUnitTemplate> units;

  const VoiceBuildingSetupExtraction({
    required this.transcript,
    this.buildingName,
    this.buildingType,
    this.division,
    this.district,
    this.upazilaThana,
    this.area,
    this.addressText,
    this.totalFloors,
    this.gasType,
    this.contactPhone,
    this.amenities = const [],
    this.units = const [],
  });
}

/// A single parsed item from a student's voice expense/income/meal dictation.
class VoiceStudentExpenseItem {
  /// 'expense', 'income', 'mess_meal', or 'mess_bazar'
  final String entryType;
  final String categoryBn;
  final double amount; // For 'mess_meal', this holds the meal count (e.g. 2.0)
  final String paymentMethod;
  final String note;

  const VoiceStudentExpenseItem({
    required this.entryType,
    required this.categoryBn,
    required this.amount,
    this.paymentMethod = 'নগদ (Cash)',
    this.note = '',
  });
}

/// Calls Google Gemini API using fast `gemini-3.5-transcribe` for audio-to-text
/// and fast text-only `gemini-3.5-flash-lite` for structured search filter extraction.
class GeminiVoiceService {
  static const String _fastTranscribeModel = 'gemini-3.5-transcribe';

  final http.Client? _customClient;

  const GeminiVoiceService({http.Client? httpClient})
      : _customClient = httpClient;

  /// Transcribes spoken audio (Bangla, English, or mixed Banglish) into clean text (~1.5s).
  Future<String> transcribeAudio({
    required RecordedAudioClip clip,
    required AiConfigService config,
    String? fieldHint,
  }) async {
    if (!config.isVoiceEnabled) {
      throw const ValidationError('ভয়েস ইনপুট বর্তমানে এডমিন কর্তৃক বন্ধ রাখা হয়েছে।');
    }
    if (!config.hasApiKey) {
      throw const AuthError(
        'Gemini API Key সেট করা নেই। অ্যাডমিন প্যানেলের "AI ও API সেটিংস" থেকে চাবিটি যুক্ত করুন।',
      );
    }
    if (clip.isEmpty) {
      throw const ValidationError('কোনো শব্দ রেকর্ড হয়নি। অনুগ্রহ করে আবার চেষ্টা করুন।');
    }

    final contextInstruction = fieldHint != null && fieldHint.isNotEmpty
        ? 'Context: $fieldHint. '
        : '';

    final prompt =
        '${contextInstruction}Transcribe the spoken audio accurately. '
        'The speaker is from Bangladesh and may speak in Bangla (বাংলা), English, or a mix of both. '
        'Write Bangla words in clean Bengali script and keep English terms/numbers natural. '
        'Return ONLY the transcribed text without quotes or extra explanation. '
        'If there is no speech, return empty.';

    final rawResponse = await _callGemini(
      model: _fastTranscribeModel,
      apiKey: config.apiKey,
      parts: [
        {'text': prompt},
        {
          'inlineData': {
            'mimeType': clip.mimeType,
            'data': base64Encode(clip.bytes),
          },
        },
      ],
      responseMimeType: null,
    );

    final cleaned = rawResponse.trim();
    if (cleaned.isEmpty) {
      throw const ValidationError(
        'কথা স্পষ্টভাবে বোঝা যায়নি। অনুগ্রহ করে মাইক্রোফোনের কাছে স্পষ্টভাবে আবার বলুন।',
      );
    }
    return cleaned;
  }

  /// Fast 2-stage Smart Voice Search:
  /// 1. Transcribe audio with `gemini-3.5-transcribe` (~1.5s)
  /// 2. Extract structured JSON filters from the text with `config.selectedModel` (~0.8s)
  Future<VoiceSearchExtraction> extractSmartSearch({
    required RecordedAudioClip clip,
    required AiConfigService config,
  }) async {
    final transcript = await transcribeAudio(
      clip: clip,
      config: config,
      fieldHint: 'Bangladesh property rent/buy search query',
    );
    return extractSmartSearchFromText(text: transcript, config: config);
  }

  /// Extracts structured property search filters directly from recognized or typed text (~0.8s).
  Future<VoiceSearchExtraction> extractSmartSearchFromText({
    required String text,
    required AiConfigService config,
  }) async {
    final transcript = text.trim();
    if (transcript.isEmpty) {
      throw const ValidationError('অনুগ্রহ করে কিছু বলুন বা লিখুন।');
    }
    if (!config.hasApiKey) {
      return VoiceSearchExtraction(transcript: transcript);
    }

    final learnedHints =
        VoiceLearningService.instance.buildPromptHints(domain: 'property');

    final extractionPrompt = '''
Extract Bangladesh property search filters from this query:
"$transcript"
$learnedHints
Return a valid JSON object with these exact keys (use null if not mentioned):
{
  "transcript": "$transcript",
  "intent": "flatRent" | "roomRent" | "sublet" | "messSeat" | "bachelorSeat" | "officeCommercial" | "shopShowroom" | "propertyBuySell" | null,
  "division": "Bangladesh division name in Bangla (e.g. ঢাকা, রাজশাহী, চট্টগ্রাম, সিলেট, খুলনা, বরিশাল, রংপুর, ময়মনসিংহ) if mentioned or inferable from city/district, else null",
  "district": "Bangladesh district name in Bangla (e.g. ঢাকা, রাজশাহী, গাজীপুর) or null",
  "upazilaThana": "Upazila or Thana name in Bangla (e.g. ধানমন্ডি, উত্তরা, মিরপুর, সাভার, বোয়ালিয়া) or null",
  "unionWard": "Union or Ward name in Bangla (e.g. ওয়ার্ড নং ০১) or null",
  "area": "Specific neighborhood, road, sector, or locality in Bangla/English (e.g. কোর্ট স্টেশন, সেক্টর ৭) or null",
  "minPrice": number in BDT if minimum rent/budget mentioned, else null,
  "maxPrice": number in BDT if maximum rent/budget mentioned (e.g. 10000, 20000), else null,
  "minBedrooms": integer bedroom/room count if mentioned, else null,
  "minBathrooms": integer bathroom count if mentioned, else null,
  "amenities": array containing any mentioned from ["লিফট (Lift)", "জেনারেটর (Generator)", "গ্যাস লাইন (Gas)", "গাড়ি পার্কিং (Car Parking)", "সিসিটিভি ও সিকিউরিটি", "বারান্দা (Balcony)"]
}
Return valid JSON only.
''';

    try {
      final rawJson = await _callGemini(
        model: config.selectedModel,
        apiKey: config.apiKey,
        parts: [
          {'text': extractionPrompt},
        ],
        responseMimeType: 'application/json',
      );

      final parsed = parseSearchExtractionJson(rawJson);
      final overrides = VoiceLearningService.instance.findLearnedOverrides(
        domain: 'property',
        spokenTranscript: transcript,
        aiPredicted: {
          'division': parsed.division,
          'district': parsed.district,
          'upazila': parsed.upazilaThana,
          'area': parsed.area,
        },
      );
      return VoiceSearchExtraction(
        transcript: parsed.transcript.isEmpty ? transcript : parsed.transcript,
        intent: parsed.intent,
        division: overrides['division'] ?? parsed.division,
        district: overrides['district'] ?? parsed.district,
        upazilaThana: overrides['upazila'] ?? parsed.upazilaThana,
        unionWard: parsed.unionWard,
        area: overrides['area'] ?? parsed.area,
        minPrice: parsed.minPrice,
        maxPrice: parsed.maxPrice,
        minBedrooms: parsed.minBedrooms,
        minBathrooms: parsed.minBathrooms,
        amenities: parsed.amenities,
      );
    } catch (e) {
      debugPrint('[GeminiVoiceService] Smart filter fallback notice: $e');
      return VoiceSearchExtraction(transcript: transcript);
    }
  }

  /// Extracts full Building / Mess / Hostel blueprint (name, type, location, floors,
  /// amenities, phone, AND per-floor flats/rooms with bedrooms/washrooms/balconies) from voice text.
  Future<VoiceBuildingSetupExtraction> extractBuildingSetupFromText({
    required String text,
    required AiConfigService config,
  }) async {
    final transcript = text.trim();
    if (transcript.isEmpty) {
      throw const ValidationError('অনুগ্রহ করে ভবন বা মেসের বিবরণ বলুন বা লিখুন।');
    }
    if (!config.hasApiKey) {
      return VoiceBuildingSetupExtraction(transcript: transcript);
    }

    final prompt = '''
Extract a complete Bangladesh residential building, house, mess, or hostel setup from this spoken Bangla/English description:
"$transcript"

Return ONLY a valid JSON object with these exact keys (use null if not mentioned):
{
  "buildingName": "Building or Mess/Hostel name or null",
  "buildingType": "ফ্ল্যাট / অ্যাপার্টমেন্ট ভবন" | "স্বতন্ত্র বাড়ি" | "ছাত্র মেস" | "ছাত্রী মেস" | "ছাত্র হোস্টেল" | "ছাত্রী হোস্টেল" | "বাণিজ্যিক / অফিস ভবন" | null,
  "division": "Division in Bangla or null",
  "district": "District in Bangla or null",
  "upazilaThana": "Thana/Upazila in Bangla or null",
  "area": "Area/Moholla/Road in Bangla or null",
  "addressText": "Holding/House number or null",
  "totalFloors": integer 1-25 or null,
  "gasType": "লাইন গ্যাস" | "সিলিন্ডার গ্যাস" | "নেই" | null,
  "contactPhone": "Bangladesh phone number digits or null",
  "amenities": ["লিফট", "জেনারেটর", "গ্যাস লাইন", "সিসিটিভি ও নিরাপত্তা", "গাড়ি/বাইক পার্কিং", "হাই-স্পিড WiFi", "বিশুদ্ধ ফিল্টার পানি"],
  "units": [
    {
      "floorNumber": integer (0 for ground/নিচতলা, 1, 2, ...),
      "unitLabel": "e.g. ফ্ল্যাট ২-এ or রুম ২০১",
      "bedrooms": integer,
      "bathrooms": integer,
      "balconies": integer,
      "areaSqFt": number or 0,
      "seatCount": integer or null (for mess/hostel),
      "defaultRent": number in BDT or null
    }
  ]
}
''';

    try {
      final rawJson = await _callGemini(
        model: config.selectedModel,
        apiKey: config.apiKey,
        parts: [
          {'text': prompt},
        ],
        responseMimeType: 'application/json',
      );
      return parseBuildingSetupJson(rawJson, fallbackTranscript: transcript);
    } catch (e) {
      debugPrint('[GeminiVoiceService] Building setup extraction notice: $e');
      return VoiceBuildingSetupExtraction(transcript: transcript);
    }
  }

  /// Parses Gemini's JSON response into [VoiceBuildingSetupExtraction].
  static VoiceBuildingSetupExtraction parseBuildingSetupJson(
    String rawText, {
    String fallbackTranscript = '',
  }) {
    final cleaned = rawText
        .replaceAll('```json', '')
        .replaceAll('```', '')
        .trim();
    try {
      final start = cleaned.indexOf('{');
      final end = cleaned.lastIndexOf('}');
      if (start == -1 || end == -1 || end <= start) {
        return VoiceBuildingSetupExtraction(transcript: fallbackTranscript);
      }
      final decoded =
          jsonDecode(cleaned.substring(start, end + 1)) as Map<String, dynamic>;

      String? str(dynamic v) {
        if (v is String && v.trim().isNotEmpty && v.trim().toLowerCase() != 'null') {
          return v.trim();
        }
        return null;
      }

      final rawUnits = decoded['units'] as List<dynamic>? ?? const [];
      final units = <BuildingUnitTemplate>[];
      for (final item in rawUnits) {
        if (item is Map<String, dynamic>) {
          units.add(
            BuildingUnitTemplate(
              id: const Uuid().v4(),
              floorNumber: (item['floorNumber'] as num?)?.toInt() ?? 1,
              unitLabel: str(item['unitLabel']) ?? 'ইউনিট ${units.length + 1}',
              bedrooms: (item['bedrooms'] as num?)?.toInt() ?? 2,
              bathrooms: (item['bathrooms'] as num?)?.toInt() ?? 1,
              balconies: (item['balconies'] as num?)?.toInt() ?? 1,
              areaSqFt: (item['areaSqFt'] as num?)?.toDouble() ?? 0,
              seatCount: (item['seatCount'] as num?)?.toInt(),
              defaultRent: (item['defaultRent'] as num?)?.toDouble(),
            ),
          );
        }
      }

      final rawAmenities = decoded['amenities'] as List<dynamic>? ?? const [];
      final amenities = rawAmenities
          .whereType<String>()
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();

      return VoiceBuildingSetupExtraction(
        transcript: fallbackTranscript,
        buildingName: str(decoded['buildingName']),
        buildingType: str(decoded['buildingType']),
        division: str(decoded['division']),
        district: str(decoded['district']),
        upazilaThana: str(decoded['upazilaThana']),
        area: str(decoded['area']),
        addressText: str(decoded['addressText']),
        totalFloors: (decoded['totalFloors'] as num?)?.toInt(),
        gasType: str(decoded['gasType']),
        contactPhone: str(decoded['contactPhone']),
        amenities: amenities,
        units: units,
      );
    } catch (_) {
      return VoiceBuildingSetupExtraction(transcript: fallbackTranscript);
    }
  }

  /// Parses Gemini's JSON response safely into [VoiceSearchExtraction].
  static VoiceSearchExtraction parseSearchExtractionJson(String rawText) {
    final cleaned = rawText
        .replaceAll('```json', '')
        .replaceAll('```', '')
        .trim();

    try {
      final decoded = jsonDecode(cleaned) as Map<String, dynamic>;
      final transcript = (decoded['transcript'] as String?)?.trim() ?? '';
      final intentStr = (decoded['intent'] as String?)?.trim();
      PropertyIntent? matchedIntent;
      if (intentStr != null && intentStr.isNotEmpty) {
        for (final item in PropertyIntent.values) {
          if (item.name.toLowerCase() == intentStr.toLowerCase()) {
            matchedIntent = item;
            break;
          }
        }
      }

      double? parseDouble(dynamic val) {
        if (val is num) return val.toDouble();
        if (val is String) return double.tryParse(val.trim());
        return null;
      }

      int? parseInt(dynamic val) {
        if (val is num) return val.toInt();
        if (val is String) return int.tryParse(val.trim());
        return null;
      }

      String? parseString(dynamic val) {
        if (val is String && val.trim().isNotEmpty && val.trim().toLowerCase() != 'null') {
          return val.trim();
        }
        return null;
      }

      final rawAmenities = decoded['amenities'];
      final amenities = <String>[];
      if (rawAmenities is List) {
        for (final item in rawAmenities) {
          if (item is String && item.trim().isNotEmpty) {
            amenities.add(item.trim());
          }
        }
      }

      return VoiceSearchExtraction(
        transcript: transcript,
        intent: matchedIntent,
        division: parseString(decoded['division']),
        district: parseString(decoded['district']),
        upazilaThana: parseString(decoded['upazilaThana']),
        unionWard: parseString(decoded['unionWard']),
        area: parseString(decoded['area']),
        minPrice: parseDouble(decoded['minPrice']),
        maxPrice: parseDouble(decoded['maxPrice']),
        minBedrooms: parseInt(decoded['minBedrooms']),
        minBathrooms: parseInt(decoded['minBathrooms']),
        amenities: amenities,
      );
    } catch (_) {
      if (cleaned.isEmpty) {
        throw const ValidationError('ভয়েস সার্চ থেকে কোনো তথ্য বোঝা যায়নি। আবার বলুন।');
      }
      return VoiceSearchExtraction(transcript: cleaned);
    }
  }

  /// Parses natural Bangla/English student voice speech into multiple structured
  /// personal/study expenses, income (family allowance/tuition), or mess meal/bazar items.
  Future<List<VoiceStudentExpenseItem>> parseStudentExpensesFromText({
    required String spokenText,
    required AiConfigService config,
  }) async {
    final clean = spokenText.trim();
    if (clean.isEmpty) return const [];

    if (!config.hasApiKey) {
      return _fallbackParseStudentExpenses(clean);
    }

    final prompt = '''
You are a smart financial assistant for Bangladeshi students living in a mess or hostel.
Extract EVERY expense, income, mess meal, or mess bazar item mentioned in this text.
A single sentence may contain MULTIPLE items — return ALL of them as a JSON array.

Text: "$clean"

Allowed entryType values:
- "expense" (personal, education, coaching, school/college fee, books, photocopy, snacks, transport, mobile recharge, medicine, seat rent, etc.)
- "income" (money received from parents/family, tuition salary, scholarship, etc.)
- "mess_meal" (daily meal count e.g. "আজ ২টা মিল হয়েছে" -> amount = meal count like 2.0)
- "mess_bazar" (mess bazar deposit or buying mess groceries e.g. "৫০০ টাকা বাজার জমা দিলাম")

Allowed categoryBn values (pick the closest Bengali label):
Expenses: "কোচিং / প্রাইভেট ফি", "স্কুল / কলেজ / ভার্সিটি ফি", "বই, খাতা, কলম", "ফটোকপি / প্রিন্ট", "পরীক্ষা / ফর্ম ফিলাপ / কোর্স", "সিট / রুম ভাড়া", "মেস মিল / বাজার জমা", "নাস্তা / চা-কফি / টিফিন", "রিকশা / বাস / অটো ভাড়া", "বাড়ি যাওয়ার টিকেট", "মোবাইল রিচার্জ / ইন্টারনেট", "লন্ড্রি / সেলুন", "ওষুধ ও ডাক্তার", "জামাকাপড় / প্রসাধনী", "অন্যান্য খরচ"
Income: "বাসা থেকে পাওয়া টাকা", "টিউশনি / পার্ট-টাইম আয়", "বৃত্তি / উপবৃত্তি", "অন্যান্য আয়"
Mess: "মেস মিল", "মেস বাজার"

Allowed paymentMethod: "নগদ (Cash)", "বিকাশ", "নগদ (Nagad)", "রকেট", "ব্যাংক / কার্ড"

Return ONLY valid JSON:
{"items": [{"entryType": "expense", "categoryBn": "...", "amount": 0, "paymentMethod": "নগদ (Cash)", "note": "..."}]}
''';

    try {
      final raw = await _callGemini(
        model: config.selectedModel,
        apiKey: config.apiKey,
        parts: [
          {'text': prompt},
        ],
        responseMimeType: 'application/json',
      );
      final cleanedJson = raw
          .replaceAll(RegExp(r'^```json\s*', multiLine: true), '')
          .replaceAll(RegExp(r'^```\s*', multiLine: true), '')
          .replaceAll('```', '')
          .trim();
      final decoded = jsonDecode(cleanedJson);
      final rawItems = decoded is Map<String, dynamic>
          ? (decoded['items'] as List<dynamic>? ?? const [])
          : (decoded is List<dynamic> ? decoded : const []);

      final parsed = <VoiceStudentExpenseItem>[];
      for (final item in rawItems) {
        if (item is! Map) continue;
        final amount = (item['amount'] as num?)?.toDouble() ??
            double.tryParse((item['amount'] ?? '').toString()) ??
            0;
        if (amount <= 0) continue;
        parsed.add(
          VoiceStudentExpenseItem(
            entryType: (item['entryType'] ?? 'expense').toString(),
            categoryBn: (item['categoryBn'] ?? 'অন্যান্য খরচ').toString(),
            amount: amount,
            paymentMethod: (item['paymentMethod'] ?? 'নগদ (Cash)').toString(),
            note: (item['note'] ?? '').toString(),
          ),
        );
      }
      if (parsed.isNotEmpty) return parsed;
    } catch (e) {
      debugPrint('[GeminiVoiceService] Student expense parse fallback: $e');
    }
    return _fallbackParseStudentExpenses(clean);
  }

  List<VoiceStudentExpenseItem> _fallbackParseStudentExpenses(String text) {
    final normalized = _bnDigitsToEn(text);
    final match = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(normalized);
    if (match == null) return const [];
    final amount = double.tryParse(match.group(1) ?? '') ?? 0;
    if (amount <= 0) return const [];

    final lower = text.toLowerCase();
    final isIncome = lower.contains('পাঠিয়েছে') ||
        lower.contains('পেয়েছি') ||
        lower.contains('টিউশনি') ||
        lower.contains('আব্বু') ||
        lower.contains('আম্মু') ||
        lower.contains('বৃত্তি');
    final isMeal = lower.contains('মিল') && amount <= 10;

    String payment = 'নগদ (Cash)';
    if (lower.contains('বিকাশ') || lower.contains('bkash')) {
      payment = 'বিকাশ';
    } else if (lower.contains('রকেট') || lower.contains('rocket')) {
      payment = 'রকেট';
    } else if (lower.contains('নগদ') && (lower.contains('nagad') || lower.contains('অ্যাপ'))) {
      payment = 'নগদ (Nagad)';
    }

    if (isMeal) {
      return [
        VoiceStudentExpenseItem(
          entryType: 'mess_meal',
          categoryBn: 'মেস মিল',
          amount: amount,
          note: text,
        ),
      ];
    }

    String cat = isIncome ? 'বাসা থেকে পাওয়া টাকা' : 'অন্যান্য খরচ';
    if (!isIncome) {
      if (lower.contains('কোচিং') || lower.contains('প্রাইভেট')) {
        cat = 'কোচিং / প্রাইভেট ফি';
      } else if (lower.contains('স্কুল') || lower.contains('কলেজ') || lower.contains('ভার্সিটি')) {
        cat = 'স্কুল / কলেজ / ভার্সিটি ফি';
      } else if (lower.contains('বই') || lower.contains('খাতা') || lower.contains('কলম')) {
        cat = 'বই, খাতা, কলম';
      } else if (lower.contains('ফটোকপি') || lower.contains('প্রিন্ট')) {
        cat = 'ফটোকপি / প্রিন্ট';
      } else if (lower.contains('নাস্তা') || lower.contains('চা') || lower.contains('টিফিন')) {
        cat = 'নাস্তা / চা-কফি / টিফিন';
      } else if (lower.contains('রিকশা') || lower.contains('বাস') || lower.contains('অটো')) {
        cat = 'রিকশা / বাস / অটো ভাড়া';
      } else if (lower.contains('রিচার্জ') || lower.contains('ইন্টারনেট') || lower.contains('এমবি')) {
        cat = 'মোবাইল রিচার্জ / ইন্টারনেট';
      } else if (lower.contains('ওষুধ') || lower.contains('ডাক্তার')) {
        cat = 'ওষুধ ও ডাক্তার';
      }
    }

    return [
      VoiceStudentExpenseItem(
        entryType: isIncome ? 'income' : 'expense',
        categoryBn: cat,
        amount: amount,
        paymentMethod: payment,
        note: text,
      ),
    ];
  }

  String _bnDigitsToEn(String input) {
    const bn = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
    var out = input;
    for (var i = 0; i < bn.length; i++) {
      out = out.replaceAll(bn[i], i.toString());
    }
    return out;
  }

  Future<String> _callGemini({
    required String model,
    required String apiKey,
    required List<Map<String, dynamic>> parts,
    String? responseMimeType,
  }) async {
    final client = _customClient ?? http.Client();
    try {
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent',
      );

      final genConfig = <String, dynamic>{
        'temperature': 0.1,
      };
      if (responseMimeType != null) {
        genConfig['responseMimeType'] = responseMimeType;
      }

      final payload = {
        'contents': [
          {'parts': parts},
        ],
        'generationConfig': genConfig,
      };

      final response = await client
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'x-goog-api-key': apiKey,
            },
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 35));

      if (response.statusCode == 200) {
        final data =
            jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
        final candidates = data['candidates'] as List<dynamic>?;
        if (candidates != null && candidates.isNotEmpty) {
          final content = candidates.first['content'] as Map<String, dynamic>?;
          final responseParts = content?['parts'] as List<dynamic>?;
          if (responseParts != null && responseParts.isNotEmpty) {
            final answerTexts = responseParts
                .whereType<Map<String, dynamic>>()
                .where((p) => p['thought'] != true && p['text'] is String)
                .map((p) => p['text'] as String)
                .toList();
            if (answerTexts.isNotEmpty) {
              return answerTexts.join('\n').trim();
            }
          }
        }
        return '';
      } else if (response.statusCode == 400 || response.statusCode == 403) {
        debugPrint('[GeminiVoiceService] Auth/BadRequest (${response.statusCode}): ${response.body}');
        throw const AuthError(
          'Gemini API Key সঠিক নয় বা নিষ্ক্রিয় হয়ে গেছে। অ্যাডমিন প্যানেল থেকে চাবিটি আপডেট করুন।',
        );
      } else if (response.statusCode == 429) {
        throw const NetworkError(
          'Gemini API রিকোয়েস্ট সীমা অতিক্রম করেছে। কিছুক্ষণ অপেক্ষা করে আবার চেষ্টা করুন।',
        );
      } else {
        debugPrint('[GeminiVoiceService] Server error (${response.statusCode}): ${response.body}');
        throw NetworkError(
          'ভয়েস প্রসেসিং সার্ভারে সমস্যা হয়েছে (HTTP ${response.statusCode})।',
        );
      }
    } on TimeoutException {
      debugPrint('[GeminiVoiceService] Request timed out on model $model');
      throw const NetworkError(
        'সার্ভার থেকে উত্তর আসতে বেশি সময় লাগছে। অনুগ্রহ করে সংক্ষিপ্তভাবে আবার বলুন।',
      );
    } catch (e) {
      debugPrint('[GeminiVoiceService] Call error ($model): $e');
      if (e is AppError) rethrow;
      throw const NetworkError(
        'ইন্টারনেট সংযোগের কারণে ভয়েস প্রসেস করা যায়নি। সংযোগ চেক করে আবার চেষ্টা করুন।',
      );
    } finally {
      if (_customClient == null) {
        client.close();
      }
    }
  }
}
