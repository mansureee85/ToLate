import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import '../../data/data_sources/bangladesh_popular_areas_data.dart';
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
  final int? totalBuildingFloors;
  final int? floorNumber;
  final int? bedrooms;
  final int? bathrooms;
  final int? balconies;
  final double? monthlyRent;
  final double? serviceCharge;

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
    this.totalBuildingFloors,
    this.floorNumber,
    this.bedrooms,
    this.bathrooms,
    this.balconies,
    this.monthlyRent,
    this.serviceCharge,
  });
}

/// Handles 1-tap GPS reverse-geocoding, Google Maps link coordinate extraction,
/// and Gemini Voice parsing into exact Bangladesh Division/District/Thana/Area fields.
class LocationAutoFillService {
  /// Acquires current phone GPS position and resolves Bangladesh Division/District/Thana/Area.
  static Future<ResolvedBangladeshAddress> resolveCurrentGps(
    LocationRepository locationRepo, {
    AiConfigService? aiConfig,
  }) async {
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

    return resolveCoordinates(
      pos.latitude,
      pos.longitude,
      locationRepo,
      aiConfig: aiConfig,
    );
  }

  /// Extracts coordinates from a Google Maps URL (e.g. `@24.3745,88.6042` or `q=24.3745,88.6042`)
  /// and resolves Bangladesh Division/District/Thana/Area.
  static Future<ResolvedBangladeshAddress?> resolveFromGoogleMapsLink(
    String rawUrl,
    LocationRepository locationRepo, {
    AiConfigService? aiConfig,
  }) async {
    final match = RegExp(r'(-?\d{1,2}\.\d{3,}),\s*(-?\d{1,3}\.\d{3,})').firstMatch(rawUrl);
    if (match == null) return null;
    final lat = double.tryParse(match.group(1)!);
    final lng = double.tryParse(match.group(2)!);
    if (lat == null || lng == null) return null;
    return resolveCoordinates(
      lat,
      lng,
      locationRepo,
      originalUrl: rawUrl.trim(),
      aiConfig: aiConfig,
    );
  }

  /// Reverse-geocodes `(lat, lng)` via OpenStreetMap Nominatim (zoom=18) + BigDataCloud
  /// + Gemini AI fallback for fine-grained Bangladesh Thana/Upazila and Area/Moholla.
  static Future<ResolvedBangladeshAddress> resolveCoordinates(
    double lat,
    double lng,
    LocationRepository locationRepo, {
    String? originalUrl,
    AiConfigService? aiConfig,
  }) async {
    final mapsUrl = (originalUrl != null && originalUrl.isNotEmpty)
        ? originalUrl
        : 'https://www.google.com/maps/search/?api=1&query=$lat,$lng';

    final collectedTokens = <String>[];
    String displayName = '';
    String areaCandidate = '';

    // 1. OpenStreetMap Nominatim (zoom=18 for street/suburb detail)
    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=jsonv2&zoom=18&lat=$lat&lon=$lng&accept-language=bn,en&addressdetails=1',
      );
      final res = await http.get(
        uri,
        headers: const {'User-Agent': 'ToLateBangladeshApp/1.0'},
      ).timeout(const Duration(seconds: 10));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final addr = (data['address'] as Map<String, dynamic>?) ?? const {};
        displayName = (data['display_name'] ?? '').toString();

        for (final v in [
          addr['state'],
          addr['state_district'],
          addr['county'],
          addr['city'],
          addr['city_district'],
          addr['borough'],
          addr['municipality'],
          addr['town'],
          addr['suburb'],
          addr['residential'],
          addr['neighbourhood'],
          addr['quarter'],
          addr['village'],
          addr['road'],
          displayName,
        ]) {
          if (v is String && v.trim().isNotEmpty) collectedTokens.add(v.trim());
        }

        areaCandidate = [
          addr['neighbourhood'],
          addr['suburb'],
          addr['residential'],
          addr['quarter'],
          addr['village'],
          addr['hamlet'],
          addr['road'],
        ].whereType<String>().firstWhere(
              (s) => s.trim().isNotEmpty,
              orElse: () => '',
            );
      }
    } catch (_) {}

    // 2. BigDataCloud Reverse Geocode (rich admin levels for Bangladesh Thanas/Localities)
    try {
      final bdcUri = Uri.parse(
        'https://api.bigdatacloud.net/data/reverse-geocode-client?latitude=$lat&longitude=$lng&localityLanguage=en',
      );
      final bdcRes = await http.get(bdcUri).timeout(const Duration(seconds: 8));
      if (bdcRes.statusCode == 200) {
        final bdc = jsonDecode(bdcRes.body) as Map<String, dynamic>;
        final locality = (bdc['locality'] ?? '').toString().trim();
        final city = (bdc['city'] ?? '').toString().trim();
        if (locality.isNotEmpty) collectedTokens.add(locality);
        if (city.isNotEmpty) collectedTokens.add(city);
        final adminList = (bdc['localityInfo']?['administrative'] as List?) ?? const [];
        for (final item in adminList) {
          if (item is Map && item['name'] != null) {
            collectedTokens.add(item['name'].toString());
          }
        }
        if (areaCandidate.isEmpty && locality.isNotEmpty && locality.toLowerCase() != city.toLowerCase()) {
          areaCandidate = locality;
        }
      }
    } catch (_) {}

    final rawAllText = collectedTokens.join(' ').toLowerCase();

    String? matchedDivId;
    String? matchedDivBn;
    String? matchedDistId;
    String? matchedDistBn;
    String? matchedUpazilaId;
    String? matchedUpazilaBn;

    // Match District
    for (final d in locationRepo.districts) {
      if (rawAllText.contains(d.nameBn.toLowerCase()) ||
          rawAllText.contains(d.nameEn.toLowerCase())) {
        matchedDistId = d.id;
        matchedDistBn = d.nameBn;
        matchedDivId = d.divisionId;
        break;
      }
    }

    // Match Division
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

    // Match Upazila / Thana within the matched district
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

      // 3. Deterministic Gemini AI Coordinate Fallback when Thana or Area is still missing
      if ((matchedUpazilaId == null || areaCandidate.trim().isEmpty) &&
          aiConfig != null &&
          aiConfig.hasApiKey) {
        try {
          final validThanas = distUpazilas.map((u) => u.nameBn).join(', ');
          final knownAreas = kBangladeshPopularAreas
              .where((a) => a.districtId == matchedDistId)
              .map((a) => a.nameBn)
              .take(60)
              .join(', ');
          // Round to 3 decimal places (~100m grid) so minor GPS jitter always gives the exact same result
          final latFixed = lat.toStringAsFixed(3);
          final lngFixed = lng.toStringAsFixed(3);
          final model = aiConfig.selectedModel.isNotEmpty
              ? aiConfig.selectedModel
              : AiConfigService.defaultModel;
          final gUri = Uri.parse(
            'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=${aiConfig.apiKey}',
          );
          final gPrompt = '''
Identify the exact Bangladesh Thana/Upazila and local Area/Moholla for GPS coordinates ($latFixed, $lngFixed) in district "$matchedDistBn".
Known address context: "$displayName".
Valid Thanas in $matchedDistBn: [$validThanas].
${knownAreas.isNotEmpty ? 'Known official areas in $matchedDistBn: [$knownAreas]. Pick the closest matching area name from this list if applicable.' : ''}

Return ONLY valid JSON:
{
  "upazilaThana": "Exact matching Thana/Upazila name from the valid list above (in Bangla)",
  "area": "Exact matching neighborhood/moholla name in Bangla"
}
''';
          final gRes = await http
              .post(
                gUri,
                headers: const {'Content-Type': 'application/json'},
                body: jsonEncode({
                  'contents': [
                    {
                      'parts': [
                        {'text': gPrompt}
                      ]
                    }
                  ],
                  'generationConfig': {
                    'temperature': 0.0,
                    'responseMimeType': 'application/json',
                  },
                }),
              )
              .timeout(const Duration(seconds: 10));
          if (gRes.statusCode == 200) {
            final gData = jsonDecode(gRes.body) as Map<String, dynamic>;
            final gText = (gData['candidates']?[0]?['content']?['parts']?[0]?['text'] ?? '').toString();
            final cleaned = gText.replaceAll('```json', '').replaceAll('```', '').trim();
            final s = cleaned.indexOf('{');
            final e = cleaned.lastIndexOf('}');
            if (s != -1 && e > s) {
              final gMap = jsonDecode(cleaned.substring(s, e + 1)) as Map<String, dynamic>;
              final aiThana = (gMap['upazilaThana'] ?? '').toString().trim().toLowerCase();
              final aiArea = (gMap['area'] ?? '').toString().trim();
              if (matchedUpazilaId == null && aiThana.isNotEmpty) {
                for (final u in distUpazilas) {
                  if (u.nameBn.toLowerCase().contains(aiThana) ||
                      aiThana.contains(u.nameBn.toLowerCase()) ||
                      u.nameEn.toLowerCase().contains(aiThana)) {
                    matchedUpazilaId = u.id;
                    matchedUpazilaBn = u.nameBn;
                    break;
                  }
                }
              }
              if (areaCandidate.trim().isEmpty && aiArea.isNotEmpty) {
                areaCandidate = aiArea;
              }
            }
          }
        } catch (_) {}
      }
    }

    String cleanDupes(String input) => input
        .trim()
        .replaceAllMapped(
          RegExp(r'\b(.{3,}?)\s+\1\b', caseSensitive: false),
          (m) => m.group(1)!,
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
      area: cleanDupes(areaCandidate),
      detailedAddress: cleanDupes(displayName),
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
  "ownerPhone": "Landlord phone number digits if mentioned, else empty string",
  "totalBuildingFloors": integer total floors in building if mentioned else null,
  "floorNumber": integer floor the tenant lives on (0 for ground/নিচতলা, 1 for 2nd/২য় তলা, 2 for 3rd/৩য় তলা, etc.) else null,
  "bedrooms": integer number of bedrooms/rooms if mentioned else null,
  "bathrooms": integer number of washrooms/bathrooms if mentioned else null,
  "balconies": integer number of balconies/baranda if mentioned else null,
  "monthlyRent": number monthly rent in BDT if mentioned else null,
  "serviceCharge": number monthly service charge in BDT if mentioned else null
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
              totalBuildingFloors: (map['totalBuildingFloors'] as num?)?.toInt(),
              floorNumber: (map['floorNumber'] as num?)?.toInt(),
              bedrooms: (map['bedrooms'] as num?)?.toInt(),
              bathrooms: (map['bathrooms'] as num?)?.toInt(),
              balconies: (map['balconies'] as num?)?.toInt(),
              monthlyRent: (map['monthlyRent'] as num?)?.toDouble(),
              serviceCharge: (map['serviceCharge'] as num?)?.toDouble(),
            );
          }
        }
      }
    } catch (_) {}

    return VoiceParsedResidence(detailedAddress: spokenText.trim());
  }
}
