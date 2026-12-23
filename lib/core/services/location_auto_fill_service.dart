import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import '../../data/repositories/location_repository.dart';
import 'ai_config_service.dart';

/// Resolved Bangladesh address auto-filled from GPS coordinates or a Google Maps link.
class ResolvedBangladeshAddress {
  final double latitude;
  final double longitude;
  final String? divisionId;
  final String? divisionNameBn;
  final String? districtId;
  final String? districtNameBn;
  final String? upazilaId;
  final String? upazilaNameBn;
  final String area;
  final String detailedAddress;
  final String googleMapsUrl;

  const ResolvedBangladeshAddress({
    required this.latitude,
    required this.longitude,
    this.divisionId,
    this.divisionNameBn,
    this.districtId,
    this.districtNameBn,
    this.upazilaId,
    this.upazilaNameBn,
    required this.area,
    required this.detailedAddress,
    required this.googleMapsUrl,
  });
}

/// Structured fields parsed by Gemini AI from Bengali/Banglish voice input for a tenant's residence.
class VoiceParsedResidence {
  final String houseName;
  final String houseNumber;
  final String flatOrRoomNumber;
  final String division;
  final String district;
  final String upazilaThana;
  final String area;
  final String detailedAddress;
  final String ownerName;
  final String ownerPhone;

  const VoiceParsedResidence({
    this.houseName = '',
    this.houseNumber = '',
    this.flatOrRoomNumber = '',
    this.division = '',
    this.district = '',
    this.upazilaThana = '',
    this.area = '',
    this.detailedAddress = '',
    this.ownerName = '',
    this.ownerPhone = '',
  });
}

/// Handles 1-tap GPS reverse-geocoding, Google Maps link coordinate extraction,
/// and Gemini Voice parsing into exact Bangladesh Division/District/Thana/Area fields.
class LocationAutoFillService {
  /// Acquires current phone GPS position and resolves Bangladesh Division/District/Thana/Area.
  static Future<ResolvedBangladeshAddress> resolveCurrentGps(
    LocationRepository locationRepo,
  ) async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('ফোনের লোকেশন (GPS) বন্ধ আছে। অনুগ্রহ করে GPS চালু করুন।');
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw Exception('লোকেশন পারমিশন দেওয়া হয়নি। সেটিংস থেকে লোকেশন অনুমতি দিন।');
    }

    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );

    return resolveCoordinates(pos.latitude, pos.longitude, locationRepo);
  }

  /// Extracts coordinates from a Google Maps URL (e.g. `@24.3745,88.6042` or `q=24.3745,88.6042`)
  /// and resolves Bangladesh Division/District/Thana/Area.
  static Future<ResolvedBangladeshAddress?> resolveFromGoogleMapsLink(
    String rawUrl,
    LocationRepository locationRepo,
  ) async {
    final match = RegExp(r'(-?\d{1,2}\.\d{3,}),\s*(-?\d{1,3}\.\d{3,})').firstMatch(rawUrl);
    if (match == null) return null;
    final lat = double.tryParse(match.group(1)!);
    final lng = double.tryParse(match.group(2)!);
    if (lat == null || lng == null) return null;
    return resolveCoordinates(lat, lng, locationRepo, originalUrl: rawUrl.trim());
  }

  /// Reverse-geocodes `(lat, lng)` via OpenStreetMap Nominatim and matches
  /// cleanly against `LocationRepository`'s authoritative Bangladesh hierarchy.
  static Future<ResolvedBangladeshAddress> resolveCoordinates(
    double lat,
    double lng,
    LocationRepository locationRepo, {
    String? originalUrl,
  }) async {
    final mapsUrl = (originalUrl != null && originalUrl.isNotEmpty)
        ? originalUrl
        : 'https://www.google.com/maps/search/?api=1&query=$lat,$lng';

    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=jsonv2&lat=$lat&lon=$lng&accept-language=bn,en&addressdetails=1',
      );
      final res = await http.get(
        uri,
        headers: const {'User-Agent': 'ToLateBangladeshApp/1.0'},
      ).timeout(const Duration(seconds: 12));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final addr = (data['address'] as Map<String, dynamic>?) ?? const {};
        final displayName = (data['display_name'] ?? '').toString();

        final rawAllText = [
          addr['state'],
          addr['state_district'],
          addr['county'],
          addr['city'],
          addr['city_district'],
          addr['municipality'],
          addr['town'],
          addr['suburb'],
          addr['neighbourhood'],
          addr['quarter'],
          addr['road'],
          displayName,
        ].whereType<String>().join(' ').toLowerCase();

        // 1. Match District first (most specific reliable anchor in Bangladesh)
        String? matchedDivId;
        String? matchedDivBn;
        String? matchedDistId;
        String? matchedDistBn;
        String? matchedUpazilaId;
        String? matchedUpazilaBn;

        for (final d in locationRepo.districts) {
          final bn = d.nameBn.toLowerCase();
          final en = d.nameEn.toLowerCase();
          if (rawAllText.contains(bn) || rawAllText.contains(en)) {
            matchedDistId = d.id;
            matchedDistBn = d.nameBn;
            matchedDivId = d.divisionId;
            break;
          }
        }

        // 2. Match Division
        if (matchedDivId != null) {
          for (final div in locationRepo.divisions) {
            if (div.id == matchedDivId) {
              matchedDivBn = div.nameBn;
              break;
            }
          }
        } else {
          for (final div in locationRepo.divisions) {
            if (rawAllText.contains(div.nameBn.toLowerCase()) ||
                rawAllText.contains(div.nameEn.toLowerCase())) {
              matchedDivId = div.id;
              matchedDivBn = div.nameBn;
              break;
            }
          }
        }

        // 3. Match Upazila / Thana within the matched district
        if (matchedDistId != null) {
          final distUpazilas = locationRepo.upazilas
              .where((u) => u.districtId == matchedDistId)
              .toList();
          for (final u in distUpazilas) {
            final bn = u.nameBn.toLowerCase();
            final en = u.nameEn.toLowerCase();
            final shortEn = en.replaceAll(' thana', '').replaceAll(' upazila', '').replaceAll(' sadar', '').trim();
            if (rawAllText.contains(bn) ||
                rawAllText.contains(en) ||
                (shortEn.length >= 4 && rawAllText.contains(shortEn))) {
              matchedUpazilaId = u.id;
              matchedUpazilaBn = u.nameBn;
              break;
            }
          }
        }

        // 4. Extract Area / Neighbourhood
        final areaCandidate = [
          addr['neighbourhood'],
          addr['suburb'],
          addr['quarter'],
          addr['village'],
          addr['hamlet'],
          addr['road'],
        ].whereType<String>().firstWhere(
              (s) => s.trim().isNotEmpty,
              orElse: () => '',
            );

        return ResolvedBangladeshAddress(
          latitude: lat,
          longitude: lng,
          divisionId: matchedDivId,
          divisionNameBn: matchedDivBn,
          districtId: matchedDistId,
          districtNameBn: matchedDistBn,
          upazilaId: matchedUpazilaId,
          upazilaNameBn: matchedUpazilaBn,
          area: areaCandidate.trim(),
          detailedAddress: displayName.trim(),
          googleMapsUrl: mapsUrl,
        );
      }
    } catch (_) {}

    return ResolvedBangladeshAddress(
      latitude: lat,
      longitude: lng,
      area: '',
      detailedAddress: '',
      googleMapsUrl: mapsUrl,
    );
  }

  /// Uses Gemini AI to parse spoken Bengali/Banglish residence description into form fields.
  static Future<VoiceParsedResidence> parseVoiceResidence({
    required AiConfigService aiConfig,
    required String spokenText,
  }) async {
    if (!aiConfig.hasApiKey || spokenText.trim().isEmpty) {
      return VoiceParsedResidence(detailedAddress: spokenText.trim());
    }

    final model = aiConfig.selectedModel.isNotEmpty
        ? aiConfig.selectedModel
        : AiConfigService.defaultModel;
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=${aiConfig.apiKey}',
    );

    final prompt = '''
Extract Bangladesh tenant current residence details from the user's spoken Bengali/Banglish/English sentence.
Return ONLY a valid JSON object (no markdown, no code fences):
{
  "houseName": "Building or house name if mentioned, else empty string",
  "houseNumber": "House or holding number if mentioned, else empty string",
  "flatOrRoomNumber": "Flat, unit, floor, or room number if mentioned, else empty string",
  "division": "Bangladesh division name in Bangla (e.g. ঢাকা, রাজশাহী, চট্টগ্রাম, খুলনা, বরিশাল, সিলেট, রংপুর, ময়মনসিংহ) or empty",
  "district": "Bangladesh district name in Bangla or empty",
  "upazilaThana": "Thana or Upazila name in Bangla or empty",
  "area": "Area / moholla / para / road name in Bangla or empty",
  "detailedAddress": "Short clean address summary in Bangla",
  "ownerName": "Landlord / house owner name if mentioned, else empty string",
  "ownerPhone": "Landlord phone number digits if mentioned, else empty string"
}

Sentence: "$spokenText"
''';

    try {
      final res = await http
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'contents': [
                {
                  'parts': [
                    {'text': prompt}
                  ]
                }
              ],
              'generationConfig': {
                'temperature': 0.1,
                'responseMimeType': 'application/json',
              },
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final candidates = decoded['candidates'] as List?;
        if (candidates != null && candidates.isNotEmpty) {
          final text = (candidates[0]['content']?['parts']?[0]?['text'] ?? '').toString();
          final cleaned = text.replaceAll('```json', '').replaceAll('```', '').trim();
          final start = cleaned.indexOf('{');
          final end = cleaned.lastIndexOf('}');
          if (start != -1 && end > start) {
            final map = jsonDecode(cleaned.substring(start, end + 1)) as Map<String, dynamic>;
            return VoiceParsedResidence(
              houseName: (map['houseName'] ?? '').toString().trim(),
              houseNumber: (map['houseNumber'] ?? '').toString().trim(),
              flatOrRoomNumber: (map['flatOrRoomNumber'] ?? '').toString().trim(),
              division: (map['division'] ?? '').toString().trim(),
              district: (map['district'] ?? '').toString().trim(),
              upazilaThana: (map['upazilaThana'] ?? '').toString().trim(),
              area: (map['area'] ?? '').toString().trim(),
              detailedAddress: (map['detailedAddress'] ?? '').toString().trim(),
              ownerName: (map['ownerName'] ?? '').toString().trim(),
              ownerPhone: (map['ownerPhone'] ?? '').toString().trim(),
            );
          }
        }
      }
    } catch (_) {}

    return VoiceParsedResidence(detailedAddress: spokenText.trim());
  }
}
