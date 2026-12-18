import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tolate/core/constants/property_enums.dart';
import 'package:tolate/core/errors/app_error.dart';
import 'package:tolate/core/media/media_asset.dart';
import 'package:tolate/core/media/media_picker.dart';
import 'package:tolate/core/media/media_validation.dart';
import 'package:tolate/core/services/ai_config_service.dart';
import 'package:tolate/core/services/gemini_voice_service.dart';
import 'package:tolate/core/speech/voice_location_resolver.dart';
import 'package:tolate/core/speech/wav_encoder_helper.dart';
import 'package:tolate/core/validation/money_validator.dart';
import 'package:tolate/core/validation/phone_validator.dart';
import 'package:tolate/data/models/location_models.dart';
import 'package:tolate/data/models/user_model.dart';
import 'package:tolate/data/repositories/admin_repository.dart';
import 'package:tolate/data/repositories/auth_repository.dart';
import 'package:tolate/data/repositories/location_repository.dart';
import 'package:tolate/data/repositories/property_repository.dart';

void main() {
  group('Bangladesh Phone Validation & Normalization', () {
    test('Validates authentic Bangladesh phone numbers correctly', () {
      expect(PhoneValidator.isValidBdPhone('01712345678'), isTrue);
      expect(PhoneValidator.isValidBdPhone('+8801812345678'), isTrue);
      expect(PhoneValidator.isValidBdPhone('8801912345678'), isTrue);
      expect(PhoneValidator.isValidBdPhone('1312345678'), isTrue);
    });

    test('Rejects invalid phone numbers', () {
      expect(PhoneValidator.isValidBdPhone('01212345678'), isFalse); // invalid operator 012
      expect(PhoneValidator.isValidBdPhone('12345'), isFalse);
      expect(PhoneValidator.isValidBdPhone('abcdefghijk'), isFalse);
      expect(PhoneValidator.isValidBdPhone(''), isFalse);
    });

    test('Normalizes numbers to E.164 +880 format', () {
      expect(PhoneValidator.normalizeBdPhone('01712345678'), '+8801712345678');
      expect(PhoneValidator.normalizeBdPhone('01812-345678'), '+8801812345678');
    });
  });

  group('BDT Currency & Money Formatter', () {
    test('Formats BDT currency with correct South Asian grouping', () {
      expect(MoneyValidator.formatBdt(25000), '৳ 25,000');
      expect(MoneyValidator.formatBdt(150000), '৳ 1,50,000');
      expect(MoneyValidator.formatBdt(15000000), '৳ 1,50,00,000');
    });

    test('Converts English numerals to Bangla numerals', () {
      expect(MoneyValidator.toBanglaDigits('25000'), '২৫০০০');
      expect(MoneyValidator.toBanglaDigits('01712'), '০১৭১২');
    });
  });

  group('Media Upload Rules & Review Video Rejection Policy', () {
    test('Property listings allow photos and video within limits', () {
      expect(
        () => MediaValidation.validatePropertyMedia(
          type: MediaType.image,
          fileName: 'flat_living_room.jpg',
          fileSizeBytes: 1024 * 1024 * 2, // 2MB
        ),
        returnsNormally,
      );

      expect(
        () => MediaValidation.validatePropertyMedia(
          type: MediaType.video,
          fileName: 'walkthrough.mp4',
          fileSizeBytes: 1024 * 1024 * 20, // 20MB
          durationSeconds: 60,
        ),
        returnsNormally,
      );
    });

    test('Tenant Reviews STRICTLY reject video uploads', () {
      expect(
        () => MediaValidation.validateReviewMedia(
          type: MediaType.video,
          fileName: 'review_video.mp4',
          fileSizeBytes: 1024 * 1024,
        ),
        throwsA(isA<MediaUploadError>()),
      );

      // Photos in review are permitted
      expect(
        () => MediaValidation.validateReviewMedia(
          type: MediaType.image,
          fileName: 'room_condition.jpg',
          fileSizeBytes: 1024 * 500,
        ),
        returnsNormally,
      );
    });
  });

  group('Building & Property Unit Independence', () {
    test('Modifying status of one unit does not affect sibling units in same building', () async {
      final repo = PropertyRepository();

      final building = await repo.createBuilding(
        ownerUserId: 'owner_1',
        buildingName: 'Rose Valley Complex',
        division: 'ঢাকা',
        district: 'ঢাকা',
        upazilaThana: 'মিরপুর',
        area: 'মিরপুর ২',
        addressText: 'রোড ৪, বাড়ি ১২',
        totalFloors: 6,
      );

      // Unit 1: Flat 2A
      final unit1 = await repo.createUnit(
        buildingId: building.id,
        unitNumber: '2A',
        floorNumber: 2,
        propertyIntent: PropertyIntent.flatRent,
        areaSqFt: 1200,
        rentOrSalePrice: 22000,
        availableFromDate: DateTime.now(),
        createdByUserId: 'owner_1',
      );

      // Unit 2: Flat 3B
      final unit2 = await repo.createUnit(
        buildingId: building.id,
        unitNumber: '3B',
        floorNumber: 3,
        propertyIntent: PropertyIntent.flatRent,
        areaSqFt: 1400,
        rentOrSalePrice: 26000,
        availableFromDate: DateTime.now(),
        createdByUserId: 'owner_1',
      );

      // Initially both are available
      expect(unit1.availabilityStatus, UnitAvailabilityStatus.available);
      expect(unit2.availabilityStatus, UnitAvailabilityStatus.available);

      // Rent out Unit 1
      await repo.updateUnitStatus(
        unitId: unit1.id,
        newStatus: UnitAvailabilityStatus.rented,
      );

      // Verify Unit 1 is rented, but Unit 2 remains available
      final units = repo.getUnitsForBuilding(building.id);
      final updatedUnit1 = units.firstWhere((u) => u.id == unit1.id);
      final updatedUnit2 = units.firstWhere((u) => u.id == unit2.id);

      expect(updatedUnit1.availabilityStatus, UnitAvailabilityStatus.rented);
      expect(updatedUnit2.availabilityStatus, UnitAvailabilityStatus.available);
    });
  });

  group('Security & Zero Dummy Data Policy', () {
    test('Published listings collection is empty on clean start (no mock data seeded)', () {
      final repo = PropertyRepository();
      expect(repo.publishedListings, isEmpty);
    });

    test('Non-admin users cannot perform administrative actions', () async {
      final propertyRepo = PropertyRepository();
      final adminRepo = AdminRepository(propertyRepo);

      final normalUser = UserModel(
        id: 'user_regular_1',
        displayName: 'কামাল হোসেন',
        phoneNumber: '+8801712345678',
        isPhoneVerified: true,
        roles: const [UserRole.tenant],
        adminRole: null, // Not admin
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      expect(
        () => adminRepo.approveListing(
          admin: normalUser,
          listingId: 'listing_1',
          reason: 'Test approve',
        ),
        throwsA(isA<PermissionDeniedError>()),
      );
    });
  });

  group('Bangladesh Location Hierarchy & Administrative Structure', () {
    test('All 8 divisions and 64 authentic districts are present', () {
      final locRepo = LocationRepository();
      expect(locRepo.divisions.length, 8);
      expect(locRepo.districts.length, 64);

      // Verify all divisions return districts
      for (final div in locRepo.divisions) {
        final dists = locRepo.getDistrictsForDivision(div.id);
        expect(dists.isNotEmpty, isTrue, reason: 'Division ${div.nameEn} must have districts');
      }

      // Check specific divisions
      expect(locRepo.getDistrictsForDivision('div_barishal').length, 6);
      expect(locRepo.getDistrictsForDivision('div_rangpur').length, 8);
      expect(locRepo.getDistrictsForDivision('div_mymensingh').length, 4);
      expect(locRepo.getDistrictsForDivision('div_dhaka').length, 13);
      expect(locRepo.getDistrictsForDivision('div_chattogram').length, 11);
      expect(locRepo.getDistrictsForDivision('div_rajshahi').length, 8);
      expect(locRepo.getDistrictsForDivision('div_khulna').length, 10);
      expect(locRepo.getDistrictsForDivision('div_sylhet').length, 4);
    });

    test('Upazilas and Unions/Wards are available for selection', () {
      final locRepo = LocationRepository();
      
      // Dhaka Upazilas
      final dhakaUpazilas = locRepo.getUpazilasForDistrict('dist_dhaka');
      expect(dhakaUpazilas.isNotEmpty, isTrue);

      // Unions and Wards for Dhanmondi
      final dhanmondiWards = locRepo.getUnionsAndWardsForUpazila('thana_dhanmondi');
      expect(dhanmondiWards.isNotEmpty, isTrue);

      // Unions and Wards for Savar (both union and ward)
      final savarWards = locRepo.getUnionsAndWardsForUpazila('thana_savar');
      expect(savarWards.any((w) => w.type == LocalityType.union), isTrue);

      // Any upazila has available default wards
      final generalWards = locRepo.getUnionsAndWardsForUpazila('thana_bhaluka');
      expect(generalWards.isNotEmpty, isTrue);

      // Verify equality and caching consistency to prevent Dropdown assertion errors
      final generalWardsSecondCall = locRepo.getUnionsAndWardsForUpazila('thana_bhaluka');
      expect(generalWards[0], equals(generalWardsSecondCall[0]));
      expect(identical(generalWards[0], generalWardsSecondCall[0]), isTrue);
    });
  });

  group('MediaPicker & Platform Media Representation', () {
    test('PickedMediaFile calculates size and enforces 5MB limit', () {
      final validFile = PickedMediaFile(
        path: '/temp/profile.jpg',
        name: 'profile.jpg',
        bytes: Uint8List(1024 * 1024 * 2), // 2 MB
        sizeBytes: 1024 * 1024 * 2,
        mimeType: 'image/jpeg',
      );
      expect(validFile.isUnder5MB, isTrue);

      final oversizedFile = PickedMediaFile(
        path: '/temp/huge.jpg',
        name: 'huge.jpg',
        bytes: Uint8List(1024 * 1024 * 6), // 6 MB
        sizeBytes: 1024 * 1024 * 6,
        mimeType: 'image/jpeg',
      );
      expect(oversizedFile.isUnder5MB, isFalse);
    });
  });

  group('Firebase Phone Auth & Zero Test Bypass', () {
    test('Verifying OTP without an active session throws AuthError', () async {
      final authRepo = AuthRepository();
      // Verifying without requestOtp must reject and have no 123456 bypass
      expect(
        () => authRepo.verifyOtp('123456'),
        throwsA(isA<AuthError>()),
      );
    });

    test('Rejects OTP with invalid length', () async {
      final authRepo = AuthRepository();
      expect(
        () => authRepo.verifyOtp('123'),
        throwsA(isA<AuthError>()),
      );
    });
  });

  group('Google Auth & Modular Architecture', () {
    test('UserModel supports email and authProvider serialization', () {
      final user = UserModel(
        id: 'google_uid_123',
        displayName: 'কামরুল ইসলাম',
        email: 'kamrul@gmail.com',
        authProvider: 'google',
        profilePhotoUrl: 'https://lh3.googleusercontent.com/photo.jpg',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final json = user.toJson();
      expect(json['email'], 'kamrul@gmail.com');
      expect(json['authProvider'], 'google');
      expect(json['displayName'], 'কামরুল ইসলাম');

      final fromJson = UserModel.fromJson(json);
      expect(fromJson.email, 'kamrul@gmail.com');
      expect(fromJson.authProvider, 'google');
      expect(fromJson.id, 'google_uid_123');
    });

    test('UserModel defaults authProvider to phone when unspecified in json', () {
      final json = {
        'id': 'user_phone_456',
        'displayName': 'রহিম উদ্দিন',
        'phoneNumber': '+8801712345678',
        'createdAt': DateTime.now().toIso8601String(),
        'updatedAt': DateTime.now().toIso8601String(),
      };

      final user = UserModel.fromJson(json);
      expect(user.authProvider, 'phone');
      expect(user.phoneNumber, '+8801712345678');
      expect(user.email, isNull);
    });
  });

  group('Gemini AI Config, WAV Encoding & Voice Search Parsing', () {
    test('WavEncoderHelper wraps raw PCM16 bytes with valid 44-byte RIFF/WAVE header', () {
      final pcm = Uint8List.fromList(List<int>.filled(320, 42));
      final wav = WavEncoderHelper.wrapPcm16AsWav(pcm, sampleRate: 16000, numChannels: 1);

      expect(wav.length, 44 + 320);
      expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
      expect(String.fromCharCodes(wav.sublist(12, 16)), 'fmt ');
      expect(String.fromCharCodes(wav.sublist(36, 40)), 'data');
    });

    test('AiConfigService stores, masks, and reloads Gemini API key securely', () async {
      SharedPreferences.setMockInitialValues({});
      final service = AiConfigService();
      await service.initialize();

      expect(service.hasApiKey, isFalse);
      expect(service.isReadyForVoice, isFalse);

      await service.updateSettings(
        apiKey: 'AIzaSyTestSecretKey987654321',
        model: 'gemini-3.5-flash-lite',
        isVoiceEnabled: true,
        updatedBy: 'admin_sys_001',
      );

      expect(service.hasApiKey, isTrue);
      expect(service.isReadyForVoice, isTrue);
      expect(service.maskedApiKey, 'AIzaSy••••••••4321');
      expect(service.maskedApiKey.contains('SecretKey'), isFalse);

      // Verify persistence in a fresh instance
      final reloaded = AiConfigService();
      await reloaded.initialize();
      expect(reloaded.apiKey, 'AIzaSyTestSecretKey987654321');
      expect(reloaded.selectedModel, 'gemini-3.5-flash-lite');
    });

    test('GeminiVoiceService parses smart Bangla property search JSON accurately', () {
      const geminiOutput = '''
```json
{
  "transcript": "মিরপুরে ১৮ হাজার টাকার মধ্যে ২ রুমের ফ্ল্যাট",
  "intent": "flatRent",
  "district": "ঢাকা",
  "area": "মিরপুর",
  "maxPrice": 18000,
  "minBedrooms": 2
}
```
''';
      final parsed = GeminiVoiceService.parseSearchExtractionJson(geminiOutput);
      expect(parsed.transcript, 'মিরপুরে ১৮ হাজার টাকার মধ্যে ২ রুমের ফ্ল্যাট');
      expect(parsed.intent, PropertyIntent.flatRent);
      expect(parsed.district, 'ঢাকা');
      expect(parsed.area, 'মিরপুর');
      expect(parsed.maxPrice, 18000);
      expect(parsed.minBedrooms, 2);
    });

    test('VoiceLocationResolver auto-resolves parent Division from District and Upazila', () {
      final locRepo = LocationRepository();

      // Case 1: Only district "রাজশাহী" + locality "কোর্ট স্টেশন" spoken -> Division auto-resolves to রাজশাহী
      final rajshahi = VoiceLocationResolver.resolve(
        repo: locRepo,
        districtText: 'রাজশাহী',
        areaText: 'কোর্ট স্টেশন',
      );
      expect(rajshahi.division?.nameEn, 'Rajshahi');
      expect(rajshahi.district?.nameEn, 'Rajshahi');
      expect(rajshahi.customAreaText, 'কোর্ট স্টেশন');

      // Case 2: Only upazila/area "ধানমন্ডি" spoken -> District & Division auto-resolve to ঢাকা
      final dhanmondi = VoiceLocationResolver.resolve(
        repo: locRepo,
        areaText: 'ধানমন্ডি',
      );
      expect(dhanmondi.division?.nameEn, 'Dhaka');
      expect(dhanmondi.district?.nameEn, 'Dhaka');
      expect(dhanmondi.upazila?.nameEn, 'Dhanmondi');
    });

    test('LocationRepository provides real-time city area suggestions and auto-saves new localities', () async {
      SharedPreferences.setMockInitialValues({});
      final locRepo = LocationRepository();
      await locRepo.loadSavedAreas();

      // 1. Rajshahi popular areas appear immediately after selecting Rajshahi district
      final rajshahiAll = locRepo.getAreaSuggestions(districtId: 'dist_rajshahi');
      expect(rajshahiAll.length, greaterThanOrEqualTo(20));
      expect(rajshahiAll.any((a) => a.nameBn == 'সাহেব বাজার'), isTrue);
      expect(rajshahiAll.any((a) => a.nameBn == 'কোর্ট স্টেশন'), isTrue);

      // 2. Typing a single Bangla character 'ক' filters live in real time
      final filteredKo = locRepo.getAreaSuggestions(
        query: 'ক',
        districtId: 'dist_rajshahi',
      );
      expect(filteredKo.any((a) => a.nameBn == 'কোর্ট স্টেশন'), isTrue);
      expect(filteredKo.any((a) => a.nameBn == 'কাজলা'), isTrue);

      // 3. Auto-save a brand-new locality and verify persistence across reloads
      await locRepo.learnAndSaveArea(
        areaName: 'নতুনপাড়া মোড়',
        districtId: 'dist_rajshahi',
      );
      final reloadedRepo = LocationRepository();
      await reloadedRepo.loadSavedAreas();

      final savedSuggestions = reloadedRepo.getAreaSuggestions(
        query: 'নতু',
        districtId: 'dist_rajshahi',
      );
      expect(savedSuggestions.isNotEmpty, isTrue);
      expect(savedSuggestions.first.nameBn, 'নতুনপাড়া মোড়');
      expect(savedSuggestions.first.isUserSaved, isTrue);
    });

    test('Public user session never inherits stale auth_admin_role on restore', () async {
      SharedPreferences.setMockInitialValues({
        'auth_user_id': 'google_user_demo_01',
        'auth_display_name': 'গুগল ব্যবহারকারী',
        'auth_admin_role': 'superAdmin',
      });

      final authRepo = AuthRepository();
      await authRepo.restoreSession();

      expect(authRepo.currentUser, isNotNull);
      expect(authRepo.currentUser!.isAdmin, isFalse);
      expect(authRepo.currentUser!.adminRole, isNull);
    });
  });
}

