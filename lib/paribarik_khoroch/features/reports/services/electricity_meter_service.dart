import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/services/gemini_ai_service.dart';

class ElectricityMeterReading {
  final double kwh;
  final String? photoPath;

  const ElectricityMeterReading({required this.kwh, this.photoPath});

  Map<String, dynamic> toMap() => {'kwh': kwh, 'photoPath': photoPath};

  factory ElectricityMeterReading.fromMap(Map<String, dynamic> m) => ElectricityMeterReading(
        kwh: (m['kwh'] is num) ? (m['kwh'] as num).toDouble() : 0.0,
        photoPath: m['photoPath']?.toString(),
      );
}

class ElectricityMeterService extends ChangeNotifier {
  static final ElectricityMeterService instance = ElectricityMeterService._();
  ElectricityMeterService._();

  static const _prefKey = 'electricity_meter_readings_v1';
  static const _models = ['gemini-3-flash-preview', 'gemini-3.5-flash-lite', 'gemini-2.5-flash'];

  Map<String, ElectricityMeterReading> _readings = {};
  bool _loaded = false;

  Future<void> init() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map;
        _readings = decoded.map((k, v) => MapEntry(
              k.toString(),
              ElectricityMeterReading.fromMap(Map<String, dynamic>.from(v as Map)),
            ));
      } catch (_) {}
    }
    _loaded = true;
    notifyListeners();
  }

  ElectricityMeterReading? readingOf(String txId) => _readings[txId];

  Future<void> setReading(String txId, double kwh, {String? photoPath}) async {
    await init();
    final old = _readings[txId];
    _readings[txId] = ElectricityMeterReading(
      kwh: kwh,
      photoPath: photoPath ?? old?.photoPath,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefKey,
      jsonEncode(_readings.map((k, v) => MapEntry(k, v.toMap()))),
    );
    notifyListeners();
  }

  /// Reads the cumulative kWh reading from a Bangladeshi prepaid electricity meter photo (NESCO / DESCO / DPDC / Palli Bidyut).
  static Future<double?> readKwhFromImage(File imageFile) async {
    try {
      final apiKey = await GeminiAiService.getApiKey();
      final bytes = await imageFile.readAsBytes();
      final b64 = base64Encode(bytes);
      final lower = imageFile.path.toLowerCase();
      final mime = lower.endsWith('.png') ? 'image/png' : (lower.endsWith('.webp') ? 'image/webp' : 'image/jpeg');

      const prompt = '''
Look at this Bangladeshi prepaid electricity meter photo (e.g. NESCO, DESCO, DPDC, Palli Bidyut).
Read the large LCD numeric kWh reading (for example 2868.29 kWh). Ignore small OBIS codes like 15.8.0 and ignore the printed barcode meter number below the screen.
Return ONLY valid JSON: {"kwh": 2868.29}
If no kWh reading is visible, return {"kwh": 0}.
''';

      final body = jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': prompt},
              {'inline_data': {'mime_type': mime, 'data': b64}},
            ]
          }
        ],
        'generationConfig': {
          'temperature': 0.0,
          'responseMimeType': 'application/json',
        },
      });

      for (final model in _models) {
        try {
          final uri = Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey');
          final res = await http
              .post(uri, headers: {'Content-Type': 'application/json'}, body: body)
              .timeout(const Duration(seconds: 25));
          if (res.statusCode == 200) {
            final decoded = jsonDecode(res.body);
            final text = decoded['candidates']?[0]?['content']?['parts']?[0]?['text']?.toString() ?? '';
            final clean = text.replaceAll('```json', '').replaceAll('```', '').trim();
            final map = jsonDecode(clean);
            if (map is Map && map['kwh'] is num) {
              final val = (map['kwh'] as num).toDouble();
              if (val > 0) return val;
            }
          }
        } catch (_) {}
      }
    } catch (_) {}
    return null;
  }
}
