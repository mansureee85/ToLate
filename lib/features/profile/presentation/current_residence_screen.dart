import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../core/constants/property_enums.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/ai_config_service.dart';
import '../../../core/services/contact_picker_helper.dart';
import '../../../core/services/location_auto_fill_service.dart';
import '../../../core/services/residence_reminder_service.dart';
import '../../../core/services/settings_preferences_service.dart';
import '../../../core/services/voice_learning_service.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_labeled_field.dart';
import '../../../core/widgets/precise_location_picker_sheet.dart';
import '../../../core/widgets/voice_input_sheet.dart';
import '../../../data/models/location_models.dart';
import '../../../data/models/tenant_residence_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/location_repository.dart';
import '../../../data/repositories/property_repository.dart';
import '../../../data/repositories/tenancy_repository.dart';
import '../../../data/repositories/tenant_residence_repository.dart';

/// Tenant Current Residence Editor with:
/// - Identical Manual + Voice (🎙️) + 1-Tap GPS / Google Maps Auto-Fill
/// - Full Bangladesh Division -> District -> Thana -> Area selection
/// - Facebook-style 3-level Privacy control (Public / Friends / Private)
/// - Automatic Owner Matching & Verification Notification
class CurrentResidenceScreen extends StatefulWidget {
  const CurrentResidenceScreen({super.key});

  @override
  State<CurrentResidenceScreen> createState() => _CurrentResidenceScreenState();
}

class _CurrentResidenceScreenState extends State<CurrentResidenceScreen>
    with WidgetsBindingObserver {
  final _houseNameCtrl = TextEditingController();
  final _houseNumberCtrl = TextEditingController();
  final _flatRoomCtrl = TextEditingController();
  final _areaCtrl = TextEditingController();
  final _detailAddrCtrl = TextEditingController();
  final _ownerNameCtrl = TextEditingController();
  final _ownerPhoneCtrl = TextEditingController();
  final _mapsLinkCtrl = TextEditingController();
  final _rentCtrl = TextEditingController();
  final _serviceChargeCtrl = TextEditingController();

  String _buildingType = 'ফ্ল্যাট / অ্যাপার্টমেন্ট';
  bool _isMessMode = false;
  String _messGender = 'boys'; // 'boys' | 'girls'
  int? _totalBuildingFloors;
  int? _floorNumber;
  int? _bedrooms; // In mess mode: seat count per room (1..6)
  int? _bathrooms;
  int? _balconies;
  final Set<String> _selectedAmenities = {};

  static const List<String> _tenantBuildingTypes = [
    'ফ্ল্যাট / অ্যাপার্টমেন্ট',
    'স্বতন্ত্র বাসা',
    'সাবলেট',
  ];

  static const List<String> _messBuildingTypes = [
    'ছেলেদের মেস / ছাত্র হোস্টেল',
    'মেয়েদের মেস / ছাত্রীনিবাস',
  ];

  static const List<String> _buildingTypes = [
    'ফ্ল্যাট / অ্যাপার্টমেন্ট',
    'স্বতন্ত্র বাসা',
    'ছেলেদের মেস / ছাত্র হোস্টেল',
    'মেয়েদের মেস / ছাত্রীনিবাস',
    'ছাত্র/ছাত্রী মেস',
    'সাবলেট',
  ];

  static const List<String> _tenantAmenityOptions = [
    'লিফট',
    'লাইন গ্যাস',
    'সিলিন্ডার গ্যাস',
    'জেনারেটর',
    'পার্কিং',
    'WiFi',
    'সিসিটিভি',
    'সার্বক্ষণিক পানি',
    'সিকিউরিটি গার্ড',
  ];

  static const List<String> _messAmenityOptions = [
    'মিল সিস্টেম',
    'বুয়া / রান্না',
    'WiFi',
    'অ্যাটাচ বাথ',
    'বারান্দা',
    'ফ্রিজ',
    'ফিল্টার পানি',
    'পড়ার টেবিল',
    'জেনারেটর',
    'সিসিটিভি',
    'সিকিউরিটি গার্ড',
    'সার্বক্ষণিক পানি',
  ];

  String? _selectedDivisionId;
  String? _selectedDistrictId;
  String? _selectedUpazilaId;
  double? _latitude;
  double? _longitude;
  ResidencePrivacy _privacy = ResidencePrivacy.friends;

  bool _isLocating = false;
  bool _isVoiceParsing = false;
  bool _isSaving = false;
  bool _retryGpsOnResume = false;
  String? _lastVoiceTranscript;
  Map<String, String?> _lastVoiceAiSnapshot = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadExisting());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _retryGpsOnResume) {
      _retryGpsOnResume = false;
      _autoFillFromGps();
    }
  }

  Future<void> _loadExisting() async {
    final user = context.read<AuthRepository>().currentUser;
    if (user == null) return;

    final prefs = await SharedPreferences.getInstance();
    final savedMessGender = prefs.getString('tolate_mess_gender_pref') ?? 'boys';
    final hasMessRole = user.roles.contains(UserRole.messBoarder);

    final existing = context.read<TenantResidenceRepository>().getResidenceForTenant(user.id);
    if (existing == null) {
      if (hasMessRole) {
        _isMessMode = true;
        _messGender = savedMessGender;
        _buildingType = _messGender == 'girls'
            ? 'মেয়েদের মেস / ছাত্রীনিবাস'
            : 'ছেলেদের মেস / ছাত্র হোস্টেল';
      } else {
        _isMessMode = false;
        _buildingType = 'ফ্ল্যাট / অ্যাপার্টমেন্ট';
      }
      if (mounted) setState(() {});
      return;
    }

    final existingIsMess = existing.buildingType.contains('মেস') ||
        existing.buildingType.contains('হোস্টেল') ||
        existing.buildingType.contains('ছাত্রীনিবাস');
    _isMessMode = hasMessRole || existingIsMess;
    _messGender = existing.buildingType.contains('মেয়েদের') || existing.buildingType.contains('ছাত্রী')
        ? 'girls'
        : savedMessGender;

    final locRepo = context.read<LocationRepository>();
    _houseNameCtrl.text = existing.houseName;
    _houseNumberCtrl.text = existing.houseNumber;
    _flatRoomCtrl.text = existing.flatOrRoomNumber;
    _areaCtrl.text = existing.area;
    _detailAddrCtrl.text = existing.detailedAddress;
    _ownerNameCtrl.text = existing.ownerName;
    _ownerPhoneCtrl.text = existing.ownerPhone ?? '';
    _mapsLinkCtrl.text = existing.googleMapsUrl ?? '';
    if (_isMessMode) {
      _buildingType = _messGender == 'girls'
          ? 'মেয়েদের মেস / ছাত্রীনিবাস'
          : 'ছেলেদের মেস / ছাত্র হোস্টেল';
    } else {
      _buildingType = _tenantBuildingTypes.contains(existing.buildingType)
          ? existing.buildingType
          : 'ফ্ল্যাট / অ্যাপার্টমেন্ট';
    }
    _totalBuildingFloors = existing.totalBuildingFloors?.clamp(1, 25);
    final maxFloorIdx = (_totalBuildingFloors ?? 25) - 1;
    _floorNumber = existing.floorNumber?.clamp(0, maxFloorIdx);
    _bedrooms = existing.bedrooms?.clamp(1, _isMessMode ? 6 : 8);
    _bathrooms = existing.bathrooms?.clamp(1, 6);
    _balconies = existing.balconies?.clamp(0, 5);
    _rentCtrl.text = existing.monthlyRent != null ? existing.monthlyRent!.toStringAsFixed(0) : '';
    _serviceChargeCtrl.text = existing.serviceCharge != null ? existing.serviceCharge!.toStringAsFixed(0) : '';
    _selectedAmenities
      ..clear()
      ..addAll(existing.amenities);
    _latitude = existing.latitude;
    _longitude = existing.longitude;
    _privacy = existing.privacy;

    _matchLocationDropdowns(
      locRepo,
      divisionText: existing.division,
      districtText: existing.district,
      upazilaText: existing.upazilaThana,
    );
    if (mounted) setState(() {});
  }

  void _matchLocationDropdowns(
    LocationRepository locRepo, {
    String? divisionText,
    String? districtText,
    String? upazilaText,
  }) {
    final divQ = (divisionText ?? '').trim().toLowerCase();
    final distQ = (districtText ?? '').trim().toLowerCase();
    final upaQ = (upazilaText ?? '').trim().toLowerCase();

    if (distQ.isNotEmpty) {
      for (final d in locRepo.districts) {
        if (d.nameBn.toLowerCase() == distQ ||
            d.nameEn.toLowerCase() == distQ ||
            d.nameBn.toLowerCase().contains(distQ) ||
            distQ.contains(d.nameBn.toLowerCase())) {
          _selectedDistrictId = d.id;
          _selectedDivisionId = d.divisionId;
          break;
        }
      }
    }
    if (_selectedDivisionId == null && divQ.isNotEmpty) {
      for (final div in locRepo.divisions) {
        if (div.nameBn.toLowerCase().contains(divQ) ||
            divQ.contains(div.nameBn.toLowerCase()) ||
            div.nameEn.toLowerCase().contains(divQ)) {
          _selectedDivisionId = div.id;
          break;
        }
      }
    }
    if (_selectedDistrictId != null && upaQ.isNotEmpty) {
      final list = locRepo.upazilas.where((u) => u.districtId == _selectedDistrictId);
      for (final u in list) {
        if (u.nameBn.toLowerCase().contains(upaQ) ||
            upaQ.contains(u.nameBn.toLowerCase()) ||
            u.nameEn.toLowerCase().contains(upaQ)) {
          _selectedUpazilaId = u.id;
          break;
        }
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _houseNameCtrl.dispose();
    _houseNumberCtrl.dispose();
    _flatRoomCtrl.dispose();
    _areaCtrl.dispose();
    _detailAddrCtrl.dispose();
    _ownerNameCtrl.dispose();
    _ownerPhoneCtrl.dispose();
    _mapsLinkCtrl.dispose();
    _rentCtrl.dispose();
    _serviceChargeCtrl.dispose();
    super.dispose();
  }

  Future<void> _autoFillFromGps() async {
    final resolved = await PreciseLocationPickerSheet.pick(
      context,
      initialLat: _latitude,
      initialLng: _longitude,
      title: context.trRead('বাসার প্রিসাইজ লোকেশন পিন করুন', 'Pin Precise Home Location'),
    );
    if (resolved == null || !mounted) return;
    _applyResolvedAddress(resolved);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.trRead(
          'প্রিসাইজ GPS ও ম্যাপ পিন থেকে বিভাগ, জেলা, থানা ও এলাকা অটো-ফিল হয়েছে!',
          'Address auto-filled from precise GPS & map pin!',
        )),
        backgroundColor: AppColors.success,
      ),
    );
  }

  Future<void> _autoFillFromMapsLink() async {
    final link = _mapsLinkCtrl.text.trim();
    if (link.isEmpty) return;
    setState(() => _isLocating = true);
    try {
      final locRepo = context.read<LocationRepository>();
      final aiConfig = context.read<AiConfigService>();
      final resolved = await LocationAutoFillService.resolveFromGoogleMapsLink(
        link,
        locRepo,
        aiConfig: aiConfig,
      );
      if (!mounted) return;
      if (resolved == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.trRead(
              'লিংকে কোঅর্ডিনেট পাওয়া যায়নি। Google Maps-এর সম্পূর্ণ লিংক দিন অথবা "বর্তমান GPS লোকেশন" চাপুন।',
              'Coordinates not found in link. Try tapping "Current GPS Location".',
            )),
            backgroundColor: AppColors.error,
          ),
        );
      } else {
        _applyResolvedAddress(resolved);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.trRead(
              'Google Maps লিংক থেকে ঠিকানা অটো-ফিল হয়েছে!',
              'Address auto-filled from Google Maps link!',
            )),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  void _applyResolvedAddress(ResolvedBangladeshAddress resolved) {
    setState(() {
      _latitude = resolved.latitude;
      _longitude = resolved.longitude;
      _mapsLinkCtrl.text = resolved.googleMapsUrl;
      if (resolved.divisionId != null) _selectedDivisionId = resolved.divisionId;
      if (resolved.districtId != null) _selectedDistrictId = resolved.districtId;
      if (resolved.upazilaId != null) _selectedUpazilaId = resolved.upazilaId;
      if (resolved.area.isNotEmpty) _areaCtrl.text = resolved.area;
      if (resolved.detailedAddress.isNotEmpty) _detailAddrCtrl.text = resolved.detailedAddress;
    });
  }

  Future<void> _autoFillFromVoice() async {
    final spoken = await VoiceInputSheet.dictateText(
      context,
      title: _isMessMode
          ? context.trRead('বর্তমান মেস / হোস্টেলের তথ্য মুখে বলুন', 'Speak Current Mess / Hostel Details')
          : context.trRead('বর্তমান বাসার তথ্য মুখে বলুন', 'Speak Current Residence Details'),
      exampleHint: _isMessMode
          ? context.trRead(
              'মেসের নাম, তলা, কয় সিটের রুম, ভাড়া, এলাকা ও মালিকের নাম বলুন',
              'Speak mess name, floor, seats per room, rent, area & owner name',
            )
          : context.trRead(
              'বাসার নাম, নম্বর, এলাকা, থানা, জেলা ও মালিকের নাম বলুন',
              'Speak house name, number, area, thana, district & owner name',
            ),
      fieldHint: _isMessMode
          ? 'Bangladesh student mess or hostel address, floor, seat count, rent, owner name'
          : 'Bangladesh tenant current house address, house name, number, owner name',
      samplePhrases: _isMessMode
          ? const [
              'আমি রাজশাহীর রাজপাড়া থানার লক্ষ্মীপুর এলাকার স্বপ্ননীড় ছাত্রাবাসের ৩ তলায় ২ সিটের রুমে থাকি, সিট ভাড়া ২৫০০ টাকা',
              'ঢাকার ফার্মগেট এলাকার গ্রীন ভিউ মেস, ৪ তলা, রুম ৪০২, ৩ সিটের রুম, ভাড়া ৩০০০ টাকা',
            ]
          : const [
              'আমি রাজশাহীর রাজপাড়া থানার লক্ষ্মীপুর এলাকার স্বপ্ননীড় ভবনের ৪২ নম্বর বাসার ৩ তলায় থাকি, মালিকের নাম আব্দুল করিম',
              'ঢাকার মিরপুর ১০ নম্বর, রোড ৪, বাড়ি নম্বর ১৫, ফ্ল্যাট ৩বি, মালিক রফিকুল ইসলাম',
            ],
    );
    if (spoken == null || spoken.trim().isEmpty || !mounted) return;

    setState(() => _isVoiceParsing = true);
    try {
      final aiConfig = context.read<AiConfigService>();
      final locRepo = context.read<LocationRepository>();
      final parsed = await LocationAutoFillService.parseVoiceResidence(
        aiConfig: aiConfig,
        spokenText: spoken,
      );
      if (!mounted) return;
      final aiPredicted = <String, String?>{
        'division': parsed.division,
        'district': parsed.district,
        'upazila': parsed.upazilaThana,
        'area': parsed.area,
        'houseName': parsed.houseName,
        'ownerName': parsed.ownerName,
        'buildingType': _buildingType,
      };
      final learned = VoiceLearningService.instance.findLearnedOverrides(
        domain: 'residence',
        spokenTranscript: spoken,
        aiPredicted: aiPredicted,
      );
      final effDiv = learned['division'] ?? parsed.division;
      final effDist = learned['district'] ?? parsed.district;
      final effUpa = learned['upazila'] ?? parsed.upazilaThana;
      final effArea = learned['area'] ?? parsed.area;
      final effHouse = learned['houseName'] ?? parsed.houseName;
      final effOwner = learned['ownerName'] ?? parsed.ownerName;
      final effType = learned['buildingType'];

      setState(() {
        _lastVoiceTranscript = spoken;
        _lastVoiceAiSnapshot = {
          'division': effDiv,
          'district': effDist,
          'upazila': effUpa,
          'area': effArea,
          'houseName': effHouse,
          'ownerName': effOwner,
          'buildingType': (effType != null && _buildingTypes.contains(effType))
              ? effType
              : _buildingType,
        };
        if (effHouse.isNotEmpty) _houseNameCtrl.text = effHouse;
        if (parsed.houseNumber.isNotEmpty) _houseNumberCtrl.text = parsed.houseNumber;
        if (parsed.flatOrRoomNumber.isNotEmpty) _flatRoomCtrl.text = parsed.flatOrRoomNumber;
        if (effArea.isNotEmpty) _areaCtrl.text = effArea;
        if (parsed.detailedAddress.isNotEmpty) _detailAddrCtrl.text = parsed.detailedAddress;
        if (effOwner.isNotEmpty) _ownerNameCtrl.text = effOwner;
        if (parsed.ownerPhone.isNotEmpty) _ownerPhoneCtrl.text = parsed.ownerPhone;
        if (effType != null && _buildingTypes.contains(effType)) {
          _buildingType = effType;
        }
        if (parsed.totalBuildingFloors != null) {
          _totalBuildingFloors = parsed.totalBuildingFloors!.clamp(1, 25);
        }
        if (parsed.floorNumber != null) {
          final maxFloorIdx = (_totalBuildingFloors ?? 25) - 1;
          _floorNumber = parsed.floorNumber!.clamp(0, maxFloorIdx);
        }
        if (parsed.bedrooms != null) _bedrooms = parsed.bedrooms!.clamp(1, 8);
        if (parsed.bathrooms != null) _bathrooms = parsed.bathrooms!.clamp(1, 6);
        if (parsed.balconies != null) _balconies = parsed.balconies!.clamp(0, 5);
        if (parsed.monthlyRent != null) _rentCtrl.text = parsed.monthlyRent!.toStringAsFixed(0);
        if (parsed.serviceCharge != null) _serviceChargeCtrl.text = parsed.serviceCharge!.toStringAsFixed(0);
        _matchLocationDropdowns(
          locRepo,
          divisionText: effDiv,
          districtText: effDist,
          upazilaText: effUpa,
        );
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            learned.isNotEmpty
                ? context.trRead(
                    'আপনার শেখানো নিয়ম অনুযায়ী ভয়েস থেকে তথ্য পূরণ হয়েছে!',
                    'Auto-filled using your learned voice preferences!',
                  )
                : context.trRead(
                    'ভয়েস থেকে বাসার তথ্য ফর্মে পূরণ হয়েছে! ভুল থাকলে ঠিক করে সেভ করুন—এআই শিখে নেবে।',
                    'Voice details filled! Edit any mistake before saving so AI learns it.',
                  ),
          ),
          backgroundColor: AppColors.primary,
        ),
      );
    } finally {
      if (mounted) setState(() => _isVoiceParsing = false);
    }
  }

  Future<void> _handleSave() async {
    final user = context.read<AuthRepository>().currentUser;
    if (user == null) return;

    if (!_isMessMode &&
        _houseNameCtrl.text.trim().isEmpty &&
        _houseNumberCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.trRead(
            'অন্তত বাসার নাম অথবা বাসার নম্বর লিখুন।',
            'Please enter at least the house name or house number.',
          )),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (_isMessMode) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('tolate_mess_gender_pref', _messGender);
    }

    final locRepo = context.read<LocationRepository>();
    String divName = '';
    String distName = '';
    String upaName = '';
    for (final d in locRepo.divisions) {
      if (d.id == _selectedDivisionId) divName = d.nameBn;
    }
    for (final d in locRepo.districts) {
      if (d.id == _selectedDistrictId) distName = d.nameBn;
    }
    for (final u in locRepo.upazilas) {
      if (u.id == _selectedUpazilaId) upaName = u.nameBn;
    }

    setState(() => _isSaving = true);
    try {
      final matched = await context.read<TenantResidenceRepository>().saveResidence(
            tenantUserId: user.id,
            tenantName: user.displayName ?? 'ভাড়াটিয়া',
            tenantPhotoUrl: user.profilePhotoUrl,
            houseName: _houseNameCtrl.text,
            houseNumber: _houseNumberCtrl.text,
            flatOrRoomNumber: _flatRoomCtrl.text,
            buildingType: _buildingType,
            totalBuildingFloors: _totalBuildingFloors,
            floorNumber: _floorNumber,
            bedrooms: _bedrooms,
            bathrooms: _bathrooms,
            balconies: _balconies,
            monthlyRent: double.tryParse(_rentCtrl.text.trim()),
            serviceCharge: double.tryParse(_serviceChargeCtrl.text.trim()),
            amenities: _selectedAmenities.toList(),
            division: divName,
            district: distName,
            upazilaThana: upaName,
            area: _areaCtrl.text,
            detailedAddress: _detailAddrCtrl.text,
            ownerName: _ownerNameCtrl.text,
            ownerPhone: _ownerPhoneCtrl.text,
            latitude: _latitude,
            longitude: _longitude,
            googleMapsUrl: _mapsLinkCtrl.text,
            privacy: _privacy,
            propertyRepo: context.read<PropertyRepository>(),
            tenancyRepo: context.read<TenancyRepository>(),
          );
      try {
        await ResidenceReminderService.cancelAll().timeout(const Duration(seconds: 2));
      } catch (_) {}

      int learnedCount = 0;
      if (_lastVoiceTranscript != null && _lastVoiceTranscript!.isNotEmpty) {
        learnedCount = await VoiceLearningService.instance.recordCorrections(
          domain: 'residence',
          spokenTranscript: _lastVoiceTranscript!,
          aiPredicted: _lastVoiceAiSnapshot,
          userFinal: {
            'division': divName,
            'district': distName,
            'upazila': upaName,
            'area': _areaCtrl.text.trim(),
            'houseName': _houseNameCtrl.text.trim(),
            'ownerName': _ownerNameCtrl.text.trim(),
            'buildingType': _buildingType,
          },
        );
      }

      if (mounted) {
        Navigator.of(context).pop();
        final learnedSuffix = learnedCount > 0
            ? context.trRead(
                ' (এআই আপনার $learnedCountটি সংশোধন শিখে নিয়েছে!)',
                ' (AI learned $learnedCount correction(s)!)',
              )
            : '';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              (matched
                      ? context.trRead(
                          'বাসার তথ্য সেভ হয়েছে ও বাড়ির মালিকের কাছে অটো-যাচাই নোটিফিকেশন পাঠানো হয়েছে!',
                          'Residence saved & auto-verification sent to the landlord!',
                        )
                      : context.trRead(
                          'বর্তমান বাসার তথ্য সেভ হয়েছে! মালিক অ্যাপে যুক্ত হলেই অটো-ম্যাচ নোটিফিকেশন চলে যাবে।',
                          'Residence saved! Auto-match notification will be sent when the owner joins.',
                        )) +
                  learnedSuffix,
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locRepo = context.watch<LocationRepository>();
    final divisions = locRepo.divisions;
    final districts = _selectedDivisionId != null
        ? locRepo.getDistrictsForDivision(_selectedDivisionId!)
        : <LocationDistrict>[];
    final upazilas = _selectedDistrictId != null
        ? locRepo.upazilas.where((u) => u.districtId == _selectedDistrictId).toList()
        : <LocationUpazilaThana>[];

    final safeDiv = divisions.any((d) => d.id == _selectedDivisionId) ? _selectedDivisionId : null;
    final safeDist = districts.any((d) => d.id == _selectedDistrictId) ? _selectedDistrictId : null;
    final safeUpa = upazilas.any((u) => u.id == _selectedUpazilaId) ? _selectedUpazilaId : null;

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        title: Text(
          _isMessMode
              ? context.tr('আমার বর্তমান মেস / হোস্টেল', 'My Current Mess / Hostel')
              : context.tr('আমার বর্তমান বাসা', 'My Current Residence'),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Builder(
                builder: (ctx) {
                  final isEn = ctx.isEnglish;
                  return Container(
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          onTap: () => ctx
                              .read<SettingsPreferencesService>()
                              .setLanguage('bn'),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3.5),
                            decoration: BoxDecoration(
                              color: !isEn
                                  ? AppColors.primary
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              'B',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color:
                                    !isEn ? Colors.white : AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: () => ctx
                              .read<SettingsPreferencesService>()
                              .setLanguage('en'),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3.5),
                            decoration: BoxDecoration(
                              color: isEn
                                  ? AppColors.primary
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              'E',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: isEn ? Colors.white : AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Smart Auto-Fill Bar (Voice + 1-Tap GPS Location)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFECFDF5), Color(0xFFF0F9FF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('স্মার্ট অটো-ফিল (ভয়েস বা GPS লোকেশন)', 'Smart Auto-Fill (Voice or GPS)'),
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.tr(
                      'GPS লোকেশন দিলে বিভাগ, জেলা, থানা ও এলাকা অটো পূরণ হবে; আর ভয়েসে বললে সব তথ্য একসাথে বসবে।',
                      'Tap GPS to auto-fill Division, District, Thana & Area, or use Voice for all fields.',
                    ),
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                          icon: _isLocating
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.my_location_rounded, size: 17),
                          label: Text(
                            context.tr('GPS লোকেশন', 'Use GPS'),
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                          ),
                          onPressed: _isLocating ? null : _autoFillFromGps,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppColors.accent,
                            side: const BorderSide(color: AppColors.accent),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                          icon: _isVoiceParsing
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.mic_rounded, size: 17),
                          label: Text(
                            context.tr('ভয়েসে বলুন', 'Voice Fill'),
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                          ),
                          onPressed: _isVoiceParsing ? null : _autoFillFromVoice,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Card 1: Mess / House & Owner Identity
            _FormCard(
              title: _isMessMode
                  ? context.tr('মেস ও মেস মালিকের তথ্য (ঐচ্ছিক)', 'Mess & Manager Details (Optional)')
                  : context.tr('বাসা ও মালিকের তথ্য', 'House & Owner Details'),
              children: [
                AppLabeledField(
                  label: _isMessMode
                      ? context.tr('মেস / হোস্টেলের নাম (ঐচ্ছিক)', 'Mess / Hostel Name (Optional)')
                      : context.tr('বাসা / ভবনের নাম', 'House / Building Name'),
                  child: TextField(
                    controller: _houseNameCtrl,
                    decoration: AppLabeledField.decoration(
                      hint: _isMessMode
                          ? context.tr('যেমন: স্বপ্ননীড় ছাত্রাবাস / গ্রীন ভিউ মেস', 'e.g. Swapnoneer Hostel / Green Mess')
                          : context.tr('যেমন: স্বপ্ননীড় ভবন', 'e.g. Swapnoneer Villa'),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                AppLabeledField(
                  label: _isMessMode
                      ? context.tr('মেসের বাসা নম্বর / হোল্ডিং নম্বর (ঐচ্ছিক)', 'Mess House / Holding No. (Optional)')
                      : context.tr('বাসার নম্বর / হোল্ডিং নম্বর', 'House / Holding Number'),
                  child: TextField(
                    controller: _houseNumberCtrl,
                    decoration: AppLabeledField.decoration(hint: 'যেমন: ৪২/ক'),
                  ),
                ),
                const SizedBox(height: 12),
                AppLabeledField(
                  label: _isMessMode
                      ? context.tr('মেস মালিক / ম্যানেজারের নাম (ঐচ্ছিক)', 'Mess Owner / Manager Name (Optional)')
                      : context.tr('বাসার মালিকের নাম', 'Landlord / Owner Name'),
                  child: TextField(
                    controller: _ownerNameCtrl,
                    decoration: AppLabeledField.decoration(
                      hint: context.tr('যেমন: মোঃ আব্দুল করিম', 'e.g. Md. Abdul Karim'),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                AppLabeledField(
                  label: _isMessMode
                      ? context.tr('মেস মালিকের মোবাইল নম্বর (ঐচ্ছিক)', 'Mess Owner Mobile (Optional)')
                      : context.tr('মালিকের মোবাইল নম্বর (ঐচ্ছিক — দ্রুত ম্যাচের জন্য)', 'Owner Phone (Optional — faster match)'),
                  child: TextField(
                    controller: _ownerPhoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: AppLabeledField.decoration(
                      hint: '017XXXXXXXX',
                      suffixIcon: ContactPickerHelper.buildPickerButton(
                        context: context,
                        phoneController: _ownerPhoneCtrl,
                        nameController: _ownerNameCtrl,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Card 1.5: Mess Room Details vs Family Flat Details
            _FormCard(
              title: _isMessMode
                  ? context.tr('মেস ও রুমের বিস্তারিত', 'Mess & Room Details')
                  : context.tr('ফ্ল্যাট ও বাসার বিস্তারিত (ঐচ্ছিক)', 'Flat & Unit Details (Optional)'),
              children: [
                Text(
                  _isMessMode
                      ? context.tr('মেস / হোস্টেলের ধরন', 'Mess / Hostel Type')
                      : context.tr('ভবনের ধরন', 'Building / Home Type'),
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textPrimary),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: (_isMessMode ? _messBuildingTypes : _tenantBuildingTypes).map((type) {
                    final selected = _buildingType == type;
                    return ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      selected: selected,
                      selectedColor: AppColors.primaryLight,
                      label: Text(type, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      onSelected: (_) => setState(() {
                        _buildingType = type;
                        if (_isMessMode) {
                          _messGender = type.contains('মেয়েদের') ? 'girls' : 'boys';
                        }
                      }),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: AppLabeledField(
                        label: context.tr('মোট কয় তলা ভবন', 'Total Floors'),
                        child: DropdownButtonFormField<int>(
                          value: _totalBuildingFloors,
                          isExpanded: true,
                          decoration: AppLabeledField.decoration(hint: context.tr('সিলেক্ট', 'Select')),
                          items: List.generate(
                            25,
                            (i) => DropdownMenuItem(value: i + 1, child: Text('${i + 1} তলা')),
                          ),
                          onChanged: (v) => setState(() {
                            _totalBuildingFloors = v;
                            if (_floorNumber != null && v != null && _floorNumber! >= v) {
                              _floorNumber = null;
                            }
                          }),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AppLabeledField(
                        label: _isMessMode
                            ? context.tr('মেস কত তলায়?', 'Mess Floor')
                            : context.tr('কোন তলায় থাকেন', 'Your Floor'),
                        child: DropdownButtonFormField<int>(
                          value: _floorNumber,
                          isExpanded: true,
                          decoration: AppLabeledField.decoration(hint: context.tr('সিলেক্ট', 'Select')),
                          items: List.generate(
                            _totalBuildingFloors ?? 25,
                            (i) => DropdownMenuItem(
                              value: i,
                              child: Text(i == 0 ? 'নিচতলা' : '${i + 1} তলা'),
                            ),
                          ),
                          onChanged: (v) => setState(() => _floorNumber = v),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_isMessMode) ...[
                  Row(
                    children: [
                      Expanded(
                        child: AppLabeledField(
                          label: context.tr('কয় সিটের রুম?', 'Seats in Room'),
                          child: DropdownButtonFormField<int>(
                            value: _bedrooms != null && _bedrooms! <= 6 ? _bedrooms : null,
                            isExpanded: true,
                            decoration: AppLabeledField.decoration(hint: context.tr('সিট সংখ্যা', 'Seats')),
                            items: List.generate(
                              6,
                              (i) => DropdownMenuItem(
                                value: i + 1,
                                child: Text(i == 0 ? '১ সিট (সিঙ্গেল)' : '${i + 1} সিটের রুম'),
                              ),
                            ),
                            onChanged: (v) => setState(() => _bedrooms = v),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AppLabeledField(
                          label: context.tr('রুম নম্বর (ঐচ্ছিক)', 'Room No. (Optional)'),
                          child: TextField(
                            controller: _flatRoomCtrl,
                            decoration: AppLabeledField.decoration(hint: 'যেমন: রুম ৩০২'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  AppLabeledField(
                    label: context.tr('ফ্ল্যাট / ইউনিট নম্বর (ঐচ্ছিক)', 'Flat / Unit No. (Optional)'),
                    child: TextField(
                      controller: _flatRoomCtrl,
                      decoration: AppLabeledField.decoration(hint: 'যেমন: ফ্ল্যাট ৩বি'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: AppLabeledField(
                          label: context.tr('বেডরুম', 'Rooms'),
                          child: DropdownButtonFormField<int>(
                            value: _bedrooms,
                            isExpanded: true,
                            decoration: AppLabeledField.decoration(hint: 'রুম'),
                            items: List.generate(
                              8,
                              (i) => DropdownMenuItem(value: i + 1, child: Text('${i + 1}টি')),
                            ),
                            onChanged: (v) => setState(() => _bedrooms = v),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: AppLabeledField(
                          label: context.tr('ওয়াশরুম', 'Baths'),
                          child: DropdownButtonFormField<int>(
                            value: _bathrooms,
                            isExpanded: true,
                            decoration: AppLabeledField.decoration(hint: 'বাথ'),
                            items: List.generate(
                              6,
                              (i) => DropdownMenuItem(value: i + 1, child: Text('${i + 1}টি')),
                            ),
                            onChanged: (v) => setState(() => _bathrooms = v),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: AppLabeledField(
                          label: context.tr('বারান্দা', 'Balcony'),
                          child: DropdownButtonFormField<int>(
                            value: _balconies,
                            isExpanded: true,
                            decoration: AppLabeledField.decoration(hint: 'বারান্দা'),
                            items: List.generate(
                              6,
                              (i) => DropdownMenuItem(value: i, child: Text(i == 0 ? 'নেই' : '$iটি')),
                            ),
                            onChanged: (v) => setState(() => _balconies = v),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: AppLabeledField(
                        label: _isMessMode
                            ? context.tr('মাসিক সিট / রুম ভাড়া (৳)', 'Monthly Seat / Room Rent (৳)')
                            : context.tr('মাসিক ভাড়া (৳)', 'Monthly Rent (৳)'),
                        child: TextField(
                          controller: _rentCtrl,
                          keyboardType: TextInputType.number,
                          decoration: AppLabeledField.decoration(
                            hint: _isMessMode ? 'যেমন: 2500' : 'যেমন: 12000',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AppLabeledField(
                        label: _isMessMode
                            ? context.tr('মিল / ইউটিলিটি (৳)', 'Meal / Utility (৳)')
                            : context.tr('সার্ভিস চার্জ (৳)', 'Service Charge'),
                        child: TextField(
                          controller: _serviceChargeCtrl,
                          keyboardType: TextInputType.number,
                          decoration: AppLabeledField.decoration(
                            hint: _isMessMode ? 'যেমন: 3000' : 'যেমন: 1500',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  _isMessMode
                      ? context.tr('মেসের সুবিধাসমূহ (ঐচ্ছিক)', 'Mess Facilities (Optional)')
                      : context.tr('সুবিধাসমূহ (ঐচ্ছিক)', 'Amenities (Optional)'),
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textPrimary),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: (_isMessMode ? _messAmenityOptions : _tenantAmenityOptions).map((a) {
                    final selected = _selectedAmenities.contains(a);
                    return FilterChip(
                      visualDensity: VisualDensity.compact,
                      selected: selected,
                      selectedColor: AppColors.primaryLight,
                      checkmarkColor: AppColors.primary,
                      label: Text(a, style: const TextStyle(fontSize: 11.5)),
                      onSelected: (val) => setState(() {
                        if (val) {
                          _selectedAmenities.add(a);
                        } else {
                          _selectedAmenities.remove(a);
                        }
                      }),
                    );
                  }).toList(),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Card 2: Full Bangladesh Address (Auto-filled by GPS/Maps or Manual)
            _FormCard(
              title: context.tr('ঠিকানা (বিভাগ, জেলা, থানা, এলাকা)', 'Address Details'),
              children: [
                AppLabeledField(
                  label: context.tr('বিভাগ (Division)', 'Division'),
                  child: DropdownButtonFormField<String>(
                    value: safeDiv,
                    isExpanded: true,
                    decoration: AppLabeledField.decoration(hint: context.tr('বিভাগ নির্বাচন করুন', 'Select Division')),
                    items: divisions
                        .map((d) => DropdownMenuItem(value: d.id, child: Text(context.isEnglish ? d.nameEn : d.nameBn)))
                        .toList(),
                    onChanged: (v) => setState(() {
                      _selectedDivisionId = v;
                      _selectedDistrictId = null;
                      _selectedUpazilaId = null;
                    }),
                  ),
                ),
                const SizedBox(height: 12),
                AppLabeledField(
                  label: context.tr('জেলা (District)', 'District'),
                  child: DropdownButtonFormField<String>(
                    value: safeDist,
                    isExpanded: true,
                    decoration: AppLabeledField.decoration(hint: context.tr('জেলা নির্বাচন করুন', 'Select District')),
                    items: districts
                        .map((d) => DropdownMenuItem(value: d.id, child: Text(context.isEnglish ? d.nameEn : d.nameBn)))
                        .toList(),
                    onChanged: (v) => setState(() {
                      _selectedDistrictId = v;
                      _selectedUpazilaId = null;
                    }),
                  ),
                ),
                const SizedBox(height: 12),
                AppLabeledField(
                  label: context.tr('থানা / উপজেলা (Thana / Upazila)', 'Thana / Upazila'),
                  child: DropdownButtonFormField<String>(
                    value: safeUpa,
                    isExpanded: true,
                    decoration: AppLabeledField.decoration(hint: context.tr('থানা / উপজেলা নির্বাচন করুন', 'Select Thana / Upazila')),
                    items: upazilas
                        .map((u) => DropdownMenuItem(value: u.id, child: Text(context.isEnglish ? u.nameEn : u.nameBn)))
                        .toList(),
                    onChanged: (v) => setState(() => _selectedUpazilaId = v),
                  ),
                ),
                const SizedBox(height: 12),
                AppLabeledField(
                  label: context.tr('এলাকা / মহল্লা / পাড়া', 'Area / Neighborhood'),
                  child: TextField(
                    controller: _areaCtrl,
                    decoration: AppLabeledField.decoration(hint: context.tr('যেমন: লক্ষ্মীপুর / মিরপুর ১০', 'e.g. Laxmipur / Mirpur 10')),
                  ),
                ),
                const SizedBox(height: 12),
                AppLabeledField(
                  label: context.tr('বিস্তারিত ঠিকানা (রোড / লেন)', 'Detailed Address (Road / Lane)'),
                  child: TextField(
                    controller: _detailAddrCtrl,
                    maxLines: 2,
                    decoration: AppLabeledField.decoration(hint: context.tr('রোড নম্বর বা পরিচিত ল্যান্ডমার্ক', 'Road number or nearby landmark')),
                  ),
                ),
                const SizedBox(height: 12),
                AppLabeledField(
                  label: context.tr('Google Maps লিংক (ঐচ্ছিক — পেস্ট করে অটো-ফিল)', 'Google Maps Link (Optional)'),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _mapsLinkCtrl,
                          decoration: AppLabeledField.decoration(hint: 'https://maps.google.com/...'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        tooltip: context.tr('লিংক থেকে ঠিকানা নিন', 'Resolve link'),
                        icon: const Icon(Icons.auto_fix_high_rounded, color: AppColors.primary),
                        onPressed: _isLocating ? null : _autoFillFromMapsLink,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Card 3: Facebook-style 3-Level Privacy Control
            _FormCard(
              title: context.tr('প্রাইভেসি (কারা দেখতে পারবে?)', 'Privacy (Who can see this?)'),
              children: [
                _PrivacyRadioOption(
                  icon: Icons.public_rounded,
                  title: ResidencePrivacy.public.labelBn,
                  subtitle: context.tr('যেকোনো ইউজার আপনার প্রোফাইলে বর্তমান বাসার তথ্য দেখতে পারবে', 'Anyone viewing your profile can see it'),
                  selected: _privacy == ResidencePrivacy.public,
                  onTap: () => setState(() => _privacy = ResidencePrivacy.public),
                ),
                const Divider(height: 1),
                _PrivacyRadioOption(
                  icon: Icons.people_outline_rounded,
                  title: ResidencePrivacy.friends.labelBn,
                  subtitle: context.tr('শুধু আপনার পরিচিত/সংযুক্ত বন্ধু ও ভাড়াটিয়ারা দেখতে পারবে', 'Only your connected friends can see it'),
                  selected: _privacy == ResidencePrivacy.friends,
                  onTap: () => setState(() => _privacy = ResidencePrivacy.friends),
                ),
                const Divider(height: 1),
                _PrivacyRadioOption(
                  icon: Icons.lock_outline_rounded,
                  title: ResidencePrivacy.private.labelBn,
                  subtitle: context.tr('প্রোফাইলে লুকানো থাকবে — শুধু আপনি ও যাচাইয়ের জন্য মালিক দেখতে পারবেন', 'Hidden on profile — only you & matched owner'),
                  selected: _privacy == ResidencePrivacy.private,
                  onTap: () => setState(() => _privacy = ResidencePrivacy.private),
                ),
              ],
            ),
            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              child: AppButton(
                label: _isMessMode
                    ? context.tr('মেসের তথ্য সংরক্ষণ করুন', 'Save Mess / Hostel Info')
                    : context.tr('বাসার তথ্য সংরক্ষণ করুন', 'Save Current Residence'),
                isLoading: _isSaving,
                onPressed: _isSaving ? null : _handleSave,
              ),
            ),
            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }
}

class _FormCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _FormCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderCol),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: context.textPrimary),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _PrivacyRadioOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _PrivacyRadioOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: onTap,
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: selected ? AppColors.primaryLight : const Color(0xFFF1F5F9),
        child: Icon(icon, size: 19, color: selected ? AppColors.primary : AppColors.textSecondary),
      ),
      title: Text(title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
      trailing: Icon(
        selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
        color: selected ? AppColors.primary : AppColors.textMuted,
      ),
    );
  }
}
