import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../app/route_names.dart';
import '../../../core/constants/property_enums.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/media/app_image_helper.dart';
import '../../../core/media/media_picker.dart';
import '../../../core/services/ai_config_service.dart';
import '../../../core/services/listing_media_service.dart';
import '../../../core/services/maps_link_helper.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_labeled_field.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/area_autocomplete_field.dart';
import '../../../core/widgets/precise_location_picker_sheet.dart';
import '../../../core/widgets/voice_input_sheet.dart';
import '../../../data/models/location_models.dart';
import '../../../data/models/property_listing_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/location_repository.dart';
import '../../../data/repositories/property_repository.dart';
import 'widgets/quick_rent_from_building_sheet.dart';
import 'widgets/tolet_poster_sheet.dart';

/// Full interactive question-based listing wizard.
class PropertyWizardStartScreen extends StatefulWidget {
  const PropertyWizardStartScreen({super.key});

  @override
  State<PropertyWizardStartScreen> createState() => _PropertyWizardStartScreenState();
}

class _PropertyWizardStartScreenState extends State<PropertyWizardStartScreen> {
  int _step = 0; // 0: Category, 1: Owner/Agent, 2: Location, 3: Specs/Price, 4: Media, 5: Preview

  // Step 0: Category
  PropertyIntent _intent = PropertyIntent.flatRent;
  final TextEditingController _customCategoryController = TextEditingController();

  // Step 1: Role Declaration
  bool _isOwner = true; // true = Owner, false = Authorized Agent
  final TextEditingController _agentAgencyController = TextEditingController();

  // Step 2: Location
  LocationDivision? _division;
  LocationDistrict? _district;
  LocationUpazilaThana? _upazila;
  LocationUnionWard? _unionWard;
  String? _areaName;
  bool _gpsAutoFilled = false;
  final ScrollController _wizardScrollController = ScrollController();
  final TextEditingController _customAreaController = TextEditingController();
  final TextEditingController _addressDetailController = TextEditingController();
  final TextEditingController _googleMapsUrlController = TextEditingController();

  // Step 3: Specs & Price
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _advanceController = TextEditingController();
  final TextEditingController _serviceChargeController = TextEditingController();
  final TextEditingController _sizeController = TextEditingController();
  int _bedrooms = 2;
  int _bathrooms = 2;
  int _balconies = 1;
  int _floorNumber = 3;
  int _totalBuildingFloors = 6;
  bool _isNegotiable = false;
  String _tenantPreference = 'যেকোনো';
  String _availableFromMonth = 'তাৎক্ষণিক';
  String _gasType = 'লাইন গ্যাস';
  String _messResidentType = 'ছাত্র / পুরুষ মেস';
  String _messRoomType = '২ সিটের রুম';
  int _availableSeats = 1;
  String _mealSystem = 'মিল সিস্টেম আছে (খাবার বিল আলাদা)';
  String _utilityBilling = 'বিদ্যুৎ/WiFi/বুয়া বিল আলাদা';
  final Set<String> _messAmenities = {
    'হাই-স্পিড WiFi',
    'বিশুদ্ধ ফিল্টার পানি',
    'খাবার রান্নার বুয়া',
  };
  final TextEditingController _contactPhoneController = TextEditingController();
  final Set<String> _amenities = {'লিফট', 'জেনারেটর', 'গ্যাস লাইন'};

  // Step 4: Media (Real Camera/Gallery Photos & Walkthrough Video)
  final MediaPicker _mediaPicker = getPlatformMediaPicker();
  final List<String> _photoUrls = [];
  String? _videoUrl;
  bool _isUploadingMedia = false;

  // Step 5: Description with voice input
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
  }

  Future<void> _dictateIntoController(
    TextEditingController controller, {
    required String title,
    required String fieldHint,
    String exampleHint = 'বাংলা বা ইংরেজিতে স্পষ্টভাবে বলুন...',
    List<String> samplePhrases = const [],
    bool appendWithSpace = true,
  }) async {
    final text = await VoiceInputSheet.dictateText(
      context,
      title: title,
      exampleHint: exampleHint,
      fieldHint: fieldHint,
      samplePhrases: samplePhrases,
    );
    if (text == null || text.isEmpty || !mounted) return;
    setState(() {
      if (appendWithSpace && controller.text.trim().isNotEmpty) {
        controller.text = '${controller.text.trim()} $text';
      } else {
        controller.text = text;
      }
      controller.selection = TextSelection.fromPosition(
        TextPosition(offset: controller.text.length),
      );
    });
  }

  bool get _skipOwnershipStep =>
      _intent == PropertyIntent.houseWanted || _intent == PropertyIntent.sublet;

  void _generateDefaultTitleAndDescription() {
    final area = _areaName ?? _customAreaController.text.trim();
    final ward = _unionWard?.nameBn;
    final thana = _upazila?.nameBn ?? '';
    final intentName = _intent.displayNameBn;
    final locationText = [if (area.isNotEmpty) area, ?ward, if (thana.isNotEmpty) thana].join(', ');

    if (_intent == PropertyIntent.houseWanted) {
      final budget = _priceController.text.trim().isNotEmpty ? '৳${_priceController.text.trim()}' : 'আলোচনা সাপেক্ষ';
      _titleController.text = '$locationText - $_bedrooms বেডরুমের বাসা চাই';
      _descriptionController.text =
          'পছন্দের এলাকা: $locationText। $_bedrooms বেডরুম, $_bathrooms বাথরুম ও $_balconies টি বারান্দাসহ বাসা/ফ্ল্যাট খুঁজছি। মাসিক বাজেট: $budget। প্রয়োজনীয় সুবিধা: ${_amenities.join(", ")}। আগ্রহী মালিকরা যোগাযোগ করুন।';
      return;
    }

    _titleController.text = '$locationText - $_bedrooms বেডরুমে মনোরম $intentName';
    _descriptionController.text =
        'লোকেশন: $locationText। $_bedrooms বেডরুম, $_bathrooms বাথরুম ও $_balconies টি বারান্দা সহ সম্পূর্ণ টাইলসকৃত ফ্ল্যাট ভাড়া দেওয়া হবে। মোট আয়তন ${_sizeController.text.isNotEmpty ? _sizeController.text : "১২০০"} স্কয়ার ফিট, ভবনের $_floorNumber তলায় অবস্থিত। সুযোগ-সুবিধা: ${_amenities.join(", ")}।';
  }

  Future<void> _submitListing() async {
    final authRepo = context.read<AuthRepository>();
    if (!authRepo.isAuthenticated) {
      context.push(RouteNames.loginPhone);
      return;
    }

    if (_priceController.text.trim().isEmpty) {
      setState(() => _errorMessage = 'ভাড়া বা মূল্যের পরিমাণ দিন।');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final propertyRepo = context.read<PropertyRepository>();
      final locationRepo = context.read<LocationRepository>();
      final user = authRepo.currentUser!;

      final effectiveArea = _areaName ??
          (_customAreaController.text.trim().isNotEmpty
              ? _customAreaController.text.trim()
              : 'সংশ্লিষ্ট এলাকা');

      // If user typed a new area, register as ProposedArea
      if (_areaName == null && _customAreaController.text.trim().isNotEmpty) {
        await locationRepo.proposeNewArea(
          typedAreaName: effectiveArea,
          division: _division?.nameBn ?? 'ঢাকা',
          district: _district?.nameBn ?? 'ঢাকা',
          upazilaThana: _upazila?.nameBn ?? 'মিরপুর',
          submittedByUserId: user.id,
        );
      }

      String? buildingId;
      String? unitId;
      final mapsInput = _googleMapsUrlController.text.trim();
      final parsedCoords = MapsLinkHelper.parseLatLng(mapsInput);
      final divName = _division?.nameBn ?? 'ঢাকা';
      final distName = _district?.nameBn ?? 'ঢাকা';
      final upaName = _upazila?.nameBn ?? 'মিরপুর';
      final wardName = _unionWard?.nameBn;

      // For real property posts (not House Wanted), save Building + Unit blueprint too
      if (_intent != PropertyIntent.houseWanted) {
        final building = await propertyRepo.createBuilding(
          ownerUserId: user.id,
          buildingName: _titleController.text.trim().isNotEmpty
              ? _titleController.text.trim()
              : 'রেসিডেন্সিয়াল ভবন',
          division: divName,
          district: distName,
          upazilaThana: upaName,
          unionWard: wardName,
          area: effectiveArea,
          addressText: _addressDetailController.text.trim(),
          latitude: parsedCoords?.latitude,
          longitude: parsedCoords?.longitude,
          googleMapsUrl: mapsInput.isNotEmpty ? mapsInput : null,
          contactPhone: _contactPhoneController.text.trim().isNotEmpty
              ? _contactPhoneController.text.trim()
              : user.phoneNumber,
          gasType: _intent.isMess ? null : _gasType,
          totalFloors: _totalBuildingFloors,
          buildingType: _intent.isMess ? 'ছাত্র / ছাত্রী মেস / হোস্টেল' : 'ফ্ল্যাট / আবাসিক ভবন',
          commonAmenities: _intent.isMess ? _messAmenities.toList() : _amenities.toList(),
          photoUrls: _photoUrls,
        );
        buildingId = building.id;

        final unit = await propertyRepo.createUnit(
          buildingId: building.id,
          unitNumber: 'ফ্ল্যাট $_floorNumber/A',
          floorNumber: _floorNumber,
          propertyIntent: _intent,
          bedrooms: _bedrooms,
          bathrooms: _bathrooms,
          balconies: _balconies,
          areaSqFt: double.tryParse(_sizeController.text.trim()) ?? 1000.0,
          rentOrSalePrice: double.tryParse(_priceController.text.trim()) ?? 0.0,
          advanceDepositAmount: double.tryParse(_advanceController.text.trim()),
          serviceCharge: double.tryParse(_serviceChargeController.text.trim()),
          unitAmenities: _amenities.toList(),
          photoUrls: _photoUrls,
          videoUrl: _videoUrl,
          availableFromDate: DateTime.now().add(const Duration(days: 7)),
          createdByUserId: user.id,
        );
        unitId = unit.id;
      }

      // 3. Create Listing record
      final listing = PropertyListingModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        buildingId: buildingId,
        unitId: unitId,
        ownerUserId: user.id,
        ownerDisplayName: user.displayName,
        ownerPhotoUrl: user.profilePhotoUrl,
        propertyIntent: _intent,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        division: divName,
        district: distName,
        upazilaThana: upaName,
        unionWard: wardName,
        area: effectiveArea,
        addressText: _addressDetailController.text.trim(),
        latitude: parsedCoords?.latitude,
        longitude: parsedCoords?.longitude,
        googleMapsUrl: mapsInput.isNotEmpty ? mapsInput : null,
        price: double.tryParse(_priceController.text.trim()) ?? 0.0,
        advanceDeposit: double.tryParse(_advanceController.text.trim()),
        serviceCharge: double.tryParse(_serviceChargeController.text.trim()),
        isPriceNegotiable: _isNegotiable,
        bedrooms: _intent.isMess ? 0 : _bedrooms,
        bathrooms: _intent.isMess ? 0 : _bathrooms,
        balconies: _intent.isMess ? 0 : _balconies,
        areaSqFt: _intent.isMess ? 0.0 : (double.tryParse(_sizeController.text.trim()) ?? 1000.0),
        floorNumber: _floorNumber,
        totalBuildingFloors: _totalBuildingFloors,
        tenantPreference: _intent.isMess
            ? _messResidentType
            : (_intent.isRental ? _tenantPreference : null),
        availableFromMonth: _intent.isRental ? _availableFromMonth : null,
        gasType: _intent.isMess ? null : (_intent.isRental ? _gasType : null),
        contactPhone: _contactPhoneController.text.trim().isNotEmpty
            ? _contactPhoneController.text.trim()
            : user.phoneNumber,
        isDirectOwner: _isOwner,
        messRoomType: _intent.isMess ? _messRoomType : null,
        availableSeats: _intent.isMess ? _availableSeats : null,
        mealSystem: _intent.isMess ? _mealSystem : null,
        utilityBilling: _intent.isMess ? _utilityBilling : null,
        amenities: _intent.isMess ? _messAmenities.toList() : _amenities.toList(),
        photoUrls: _photoUrls,
        videoUrl: _videoUrl,
        status: ListingStatus.published, // Published in database
        verificationBadges: const [VerificationBadgeType.phoneVerified],
        lastConfirmedAt: DateTime.now(),
        publishedAt: DateTime.now(),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await propertyRepo.createListing(listing);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('আপনার বিজ্ঞাপনটি সফলভাবে প্রকাশিত হয়েছে!'),
            backgroundColor: AppColors.success,
          ),
        );
        context.go(RouteNames.home);
      }
    } catch (e) {
      setState(() => _errorMessage = ErrorMapper.mapToMessage(e));
    } finally {
      setState(() => _isSubmitting = false);
    }
  }

  @override
  void dispose() {
    _wizardScrollController.dispose();
    _customCategoryController.dispose();
    _agentAgencyController.dispose();
    _customAreaController.dispose();
    _addressDetailController.dispose();
    _googleMapsUrlController.dispose();
    _priceController.dispose();
    _advanceController.dispose();
    _serviceChargeController.dispose();
    _sizeController.dispose();
    _contactPhoneController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locationRepo = context.watch<LocationRepository>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('বিজ্ঞাপন পোস্ট উইজার্ড (Post Property)'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            LinearProgressIndicator(
              value: (_step + 1) / 6,
              backgroundColor: AppColors.border,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('ধাপ ${_step + 1} / ৬', style: AppTextStyles.bodySmall),
                  Text(_getStepTitle(), style: AppTextStyles.headingSmall.copyWith(fontSize: 14)),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: SingleChildScrollView(
                controller: _wizardScrollController,
                padding: const EdgeInsets.all(20),
                child: _buildCurrentStep(locationRepo),
              ),
            ),
            if (_errorMessage != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                child: Text(_errorMessage!, style: const TextStyle(color: AppColors.error, fontSize: 13)),
              ),
            if (MediaQuery.of(context).viewInsets.bottom == 0)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.cardBg,
                  border: Border(top: BorderSide(color: context.borderCol)),
                ),
                child: Row(
                  children: [
                    if (_step > 0) ...[
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: AppButton(
                            label: 'পূর্ববর্তী',
                            isOutlined: true,
                            onPressed: () => setState(() {
                              if (_step == 2 && _skipOwnershipStep) {
                                _step = 0;
                              } else if (_step == 5 && _intent == PropertyIntent.houseWanted) {
                                _step = 3;
                              } else {
                                _step--;
                              }
                            }),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: 48,
                        child: AppButton(
                          label: _step == 5 ? 'বিজ্ঞাপন প্রকাশ করুন' : 'পরবর্তী ধাপ',
                          isLoading: _isSubmitting,
                          onPressed: () {
                            if (_step < 5) {
                              if (_step == 4 ||
                                  (_step == 3 && _intent == PropertyIntent.houseWanted)) {
                                _generateDefaultTitleAndDescription();
                              }
                              setState(() {
                                if (_step == 0 && _skipOwnershipStep) {
                                  _step = 2;
                                } else if (_step == 3 && _intent == PropertyIntent.houseWanted) {
                                  _step = 5;
                                } else {
                                  _step++;
                                }
                              });
                            } else {
                              _submitListing();
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _getStepTitle() {
    switch (_step) {
      case 0:
        return 'বিজ্ঞাপনের ধরন';
      case 1:
        return 'মালিকানা তথ্য';
      case 2:
        return 'লোকেশন ও ঠিকানা';
      case 3:
        return 'ভাড়া ও সুযোগ-সুবিধা';
      case 4:
        return 'ছবি ও ভিডিও';
      case 5:
        return 'বিজ্ঞাপনের বিবরণ ও প্রিভিউ';
      default:
        return '';
    }
  }

  Widget _buildCurrentStep(LocationRepository locRepo) {
    switch (_step) {
      case 0:
        return _step0Category();
      case 1:
        return _step1Ownership();
      case 2:
        return _step2Location(locRepo);
      case 3:
        return _step3SpecsAndPrice();
      case 4:
        return _step4Media();
      case 5:
        return _step5Preview();
      default:
        return const SizedBox.shrink();
    }
  }

  // STEP 0: Category (role-aware: tenant-only users can post House Wanted & Sublet/Roommate)
  Widget _step0Category() {
    final user = context.watch<AuthRepository>().currentUser;
    final canPostOwnerListings = user == null ||
        user.roles.contains(UserRole.owner) ||
        user.roles.contains(UserRole.landlord) ||
        user.roles.contains(UserRole.seller) ||
        user.roles.contains(UserRole.agent);

    final myBuildings = user != null && canPostOwnerListings
        ? context.watch<PropertyRepository>().getBuildingsForOwner(user.id)
        : const [];

    final intents = canPostOwnerListings
        ? [
            PropertyIntent.flatRent,
            PropertyIntent.houseRent,
            PropertyIntent.messSeat,
            PropertyIntent.sublet,
            PropertyIntent.houseWanted,
            PropertyIntent.roomRent,
            PropertyIntent.flatSale,
            PropertyIntent.houseSale,
            PropertyIntent.landSale,
            PropertyIntent.officeRent,
            PropertyIntent.shopRent,
          ]
        : [
            PropertyIntent.houseWanted,
            PropertyIntent.sublet,
          ];

    if (!intents.contains(_intent)) {
      _intent = intents.first;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!canPostOwnerListings)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.info_outline_rounded, color: AppColors.primary, size: 18),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        context.tr(
                          'ভাড়াটিয়া অ্যাকাউন্ট — সাবলেট ও বাসা চাই পোস্ট',
                          'Tenant Account — Sublet & House Wanted Posts',
                        ),
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  context.tr(
                    'ভাড়াটিয়া হিসেবে আপনি "বাসা চাই" ও "সাবলেট / রুমমেট" পোস্ট দিতে পারবেন। পুরো বাসা ভাড়া বা জমি-ফ্ল্যাট বিক্রি পোস্ট করতে সেটিংস থেকে মালিক/বিক্রেতা রোল চালু করুন।',
                    'As a tenant, you can post House Wanted & Sublet/Roommate listings. To post full rentals or sales, enable Owner/Seller role in Settings.',
                  ),
                  style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                  ),
                  icon: const Icon(Icons.badge_outlined, size: 15),
                  label: Text(
                    context.tr('সেটিংসে রোল পরিবর্তন করুন', 'Change Role in Settings'),
                    style: const TextStyle(fontSize: 12),
                  ),
                  onPressed: () => context.push(RouteNames.settings),
                ),
              ],
            ),
          )
        else
        // 1-Click Quick Rent Banner for Landlords / Mess Owners
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.primaryLight.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.flash_on_rounded, color: AppColors.accent, size: 20),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'ভবন / মেস একবার সেভ করে ৫ সেকেন্ডে ফ্লোর বা রুম ভাড়া দিন',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (myBuildings.isNotEmpty)
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ...myBuildings.take(3).map((b) => ActionChip(
                          avatar: const Icon(Icons.apartment_rounded, size: 15, color: AppColors.primary),
                          backgroundColor: Colors.white,
                          label: Text(
                            '${b.buildingName ?? b.area} (${b.totalFloors} তলা)',
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                          ),
                          onPressed: () => QuickRentFromBuildingSheet.show(context, b),
                        )),
                    ActionChip(
                      avatar: const Icon(Icons.settings_outlined, size: 15),
                      label: const Text('সব ভবন', style: TextStyle(fontSize: 11.5)),
                      onPressed: () => context.push(RouteNames.myBuildings),
                    ),
                  ],
                )
              else
                OutlinedButton.icon(
                  icon: const Icon(Icons.add_home_work_outlined, size: 17),
                  label: const Text('আমার ভবন / মেস একবারে সেটআপ করুন'),
                  onPressed: () => context.push(RouteNames.myBuildings),
                ),
            ],
          ),
        ),
        Text(
          context.tr('আপনি কী বিজ্ঞাপন দিতে চান?', 'What would you like to post?'),
          style: AppTextStyles.headingMedium,
        ),
        const SizedBox(height: 8),
        Text(
          context.tr('সঠিক ক্যাটাগরি বেছে নিন:', 'Select the right category:'),
          style: AppTextStyles.bodyMedium,
        ),
        const SizedBox(height: 16),
        ...intents.map((intent) {
          final isSel = _intent == intent;
          final isEn = context.isEnglish;
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(color: isSel ? AppColors.primary : AppColors.border),
              ),
              tileColor: isSel ? context.primaryTint : context.cardBg,
              title: Text(
                intent.displayName(isEn),
                style: TextStyle(
                  fontWeight: isSel ? FontWeight.bold : FontWeight.w600,
                  fontSize: 14.5,
                  color: context.textPrimary,
                ),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  intent.shortDefinition(isEn),
                  style: TextStyle(fontSize: 11.5, color: context.textSecondary),
                ),
              ),
              trailing: isSel ? const Icon(Icons.check_circle, color: AppColors.primary) : null,
              onTap: () => setState(() => _intent = intent),
            ),
          );
        }),
      ],
    );
  }

  // STEP 1: Ownership
  Widget _step1Ownership() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('আপনি কি প্রপার্টির প্রকৃত মালিক না এজেন্ট?', style: AppTextStyles.headingMedium),
        const SizedBox(height: 16),
        RadioListTile<bool>(
          title: const Text('আমি প্রপার্টির প্রকৃত মালিক (Owner / Landlord)'),
          subtitle: const Text('আমি আমার নিজস্ব প্রপার্টি ভাড়া বা বিক্রি করছি।'),
          value: true,
          groupValue: _isOwner,
          activeColor: AppColors.primary,
          onChanged: (val) => setState(() => _isOwner = val ?? true),
        ),
        RadioListTile<bool>(
          title: const Text('আমি অনুমোদিত প্রতিনিধি / এজেন্ট (Authorized Agent)'),
          subtitle: const Text('মালিকের লিখিত বা মৌখিক সম্মতিতে আমি বিজ্ঞাপন দিচ্ছি।'),
          value: false,
          groupValue: _isOwner,
          activeColor: AppColors.primary,
          onChanged: (val) => setState(() => _isOwner = val ?? false),
        ),
        if (!_isOwner) ...[
          const SizedBox(height: 16),
          AppTextField(
            controller: _agentAgencyController,
            label: 'এজেন্সি বা প্রতিষ্ঠানের নাম (ঐচ্ছিক)',
            hint: 'যেমন: ধানমন্ডি প্রপার্টি কেয়ার',
          ),
        ],
      ],
    );
  }

  Future<void> _pickPreciseLocationForListing(LocationRepository locRepo) async {
    final resolved = await PreciseLocationPickerSheet.pick(
      context,
      title: 'প্রপার্টি / জমির প্রিসাইজ লোকেশন পিন করুন',
    );
    if (resolved == null || !mounted) return;

    LocationDivision? matchedDiv;
    LocationDistrict? matchedDist;
    LocationUpazilaThana? matchedUpa;
    LocationUnionWard? matchedWard;

    // 1. Match Division (by ID or name)
    if (resolved.divisionId != null) {
      for (final d in locRepo.divisions) {
        if (d.id == resolved.divisionId) {
          matchedDiv = d;
          break;
        }
      }
    }
    if (matchedDiv == null && (resolved.divisionNameBn ?? '').isNotEmpty) {
      final q = resolved.divisionNameBn!.trim();
      for (final d in locRepo.divisions) {
        if (d.nameBn == q || d.nameBn.contains(q) || q.contains(d.nameBn)) {
          matchedDiv = d;
          break;
        }
      }
    }

    // 2. Match District (by ID or name; infer Division if needed)
    final candidateDists = matchedDiv != null
        ? locRepo.getDistrictsForDivision(matchedDiv.id)
        : locRepo.districts;
    if (resolved.districtId != null) {
      for (final dist in candidateDists) {
        if (dist.id == resolved.districtId) {
          matchedDist = dist;
          break;
        }
      }
    }
    if (matchedDist == null && (resolved.districtNameBn ?? '').isNotEmpty) {
      final q = resolved.districtNameBn!.trim();
      for (final dist in candidateDists) {
        if (dist.nameBn == q || dist.nameBn.contains(q) || q.contains(dist.nameBn)) {
          matchedDist = dist;
          break;
        }
      }
    }
    if (matchedDiv == null && matchedDist != null) {
      for (final d in locRepo.divisions) {
        if (d.id == matchedDist.divisionId) {
          matchedDiv = d;
          break;
        }
      }
    }

    // 3. Match Upazila / Thana (by ID or name)
    if (matchedDist != null) {
      final upas = locRepo.getUpazilasForDistrict(matchedDist.id);
      if (resolved.upazilaId != null) {
        for (final u in upas) {
          if (u.id == resolved.upazilaId) {
            matchedUpa = u;
            break;
          }
        }
      }
      if (matchedUpa == null && (resolved.upazilaNameBn ?? '').isNotEmpty) {
        final q = resolved.upazilaNameBn!.trim();
        for (final u in upas) {
          if (u.nameBn == q || u.nameBn.contains(q) || q.contains(u.nameBn)) {
            matchedUpa = u;
            break;
          }
        }
      }
    }

    // 4. Match Union / Ward if mentioned in resolved area/address
    if (matchedUpa != null) {
      final wards = locRepo.getUnionsAndWardsForUpazila(matchedUpa.id);
      final combined = '${resolved.area} ${resolved.detailedAddress}'.toLowerCase();
      for (final w in wards) {
        if (combined.contains(w.nameBn.toLowerCase()) ||
            combined.contains(w.nameEn.toLowerCase())) {
          matchedWard = w;
          break;
        }
      }
    }

    setState(() {
      _division = matchedDiv ?? _division;
      _district = matchedDist ?? (_division == matchedDiv ? _district : null);
      _upazila = matchedUpa ?? (_district == matchedDist ? _upazila : null);
      _unionWard = matchedWard;
      if (resolved.area.isNotEmpty) {
        _areaName = resolved.area;
        _customAreaController.text = resolved.area;
      }
      if (resolved.detailedAddress.isNotEmpty) {
        _addressDetailController.text = resolved.detailedAddress;
      }
      _googleMapsUrlController.text = resolved.googleMapsUrl;
      _gpsAutoFilled = true;
    });

    // Smoothly scroll so user immediately sees the filled Division -> District -> Thana -> Ward -> Area details
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_wizardScrollController.hasClients) {
        _wizardScrollController.animateTo(
          110,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOut,
        );
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('প্রিসাইজ GPS থেকে ফাইনাল ঠিকানা অটো-ফিল হয়েছে — নিচে দেখে প্রয়োজনে এডিট করুন বা এগিয়ে যান!'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  // STEP 2: Location (All dropdowns & fields always visible in one clean form like Current Residence)
  Widget _step2Location(LocationRepository locRepo) {
    final districts = _division != null ? locRepo.getDistrictsForDivision(_division!.id) : <LocationDistrict>[];
    final upazilas = _district != null ? locRepo.getUpazilasForDistrict(_district!.id) : <LocationUpazilaThana>[];
    final unionWards = _upazila != null ? locRepo.getUnionsAndWardsForUpazila(_upazila!.id) : <LocationUnionWard>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('প্রপার্টির সঠিক লোকেশন নির্ধারণ করুন', style: AppTextStyles.headingMedium),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            icon: const Icon(Icons.my_location_rounded, size: 19),
            label: const Text(
              'প্রিসাইজ GPS ও ম্যাপ পিন (অটো ঠিকানা)',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            onPressed: () => _pickPreciseLocationForListing(locRepo),
          ),
        ),
        if (_gpsAutoFilled) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.primaryTint,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.35),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'GPS থেকে ফাইনাল ঠিকানা প্রস্তুত হয়েছে',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                          color: context.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    if (_customAreaController.text.trim().isNotEmpty)
                      _customAreaController.text.trim(),
                    if (_unionWard != null) _unionWard!.nameBn,
                    if (_upazila != null) _upazila!.nameBn,
                    if (_district != null) _district!.nameBn,
                    if (_division != null) _division!.nameBn,
                  ].join(', '),
                  style: TextStyle(fontSize: 12.5, color: context.textSecondary),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                    label: const Text('ঠিকানা ঠিক আছে — পরবর্তী ধাপে যান'),
                    onPressed: () => setState(() => _step = 3),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: context.cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.borderCol),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppLabeledField(
                label: 'বিভাগ',
                child: DropdownButtonFormField<LocationDivision>(
                  isExpanded: true,
                  value: locRepo.divisions.contains(_division) ? _division : null,
                  decoration: AppLabeledField.decoration(hint: 'বিভাগ নির্বাচন করুন'),
                  items: locRepo.divisions
                      .map((d) => DropdownMenuItem(value: d, child: Text(d.nameBn)))
                      .toList(),
                  onChanged: (d) => setState(() {
                    _division = d;
                    _district = null;
                    _upazila = null;
                    _unionWard = null;
                    _areaName = null;
                  }),
                ),
              ),
              const SizedBox(height: 12),
              AppLabeledField(
                label: 'জেলা / মহানগর (সিটি)',
                child: DropdownButtonFormField<LocationDistrict>(
                  isExpanded: true,
                  value: districts.contains(_district) ? _district : null,
                  decoration: AppLabeledField.decoration(
                    hint: _division == null
                        ? 'আগে বিভাগ নির্বাচন করুন'
                        : 'জেলা / মহানগর নির্বাচন করুন',
                  ),
                  items: districts
                      .map((d) => DropdownMenuItem(value: d, child: Text(d.nameBn)))
                      .toList(),
                  onChanged: districts.isEmpty
                      ? null
                      : (d) => setState(() {
                            _district = d;
                            _upazila = null;
                            _unionWard = null;
                            _areaName = null;
                          }),
                ),
              ),
              const SizedBox(height: 12),
              AppLabeledField(
                label: 'থানা / উপজেলা',
                child: DropdownButtonFormField<LocationUpazilaThana>(
                  isExpanded: true,
                  value: upazilas.contains(_upazila) ? _upazila : null,
                  decoration: AppLabeledField.decoration(
                    hint: _district == null
                        ? 'আগে জেলা নির্বাচন করুন'
                        : 'থানা / উপজেলা নির্বাচন করুন',
                  ),
                  items: upazilas
                      .map((u) => DropdownMenuItem(value: u, child: Text(u.nameBn)))
                      .toList(),
                  onChanged: upazilas.isEmpty
                      ? null
                      : (u) => setState(() {
                            _upazila = u;
                            _unionWard = null;
                            _areaName = null;
                          }),
                ),
              ),
              const SizedBox(height: 12),
              AppLabeledField(
                label: 'ইউনিয়ন / ওয়ার্ড (ঐচ্ছিক)',
                child: DropdownButtonFormField<LocationUnionWard>(
                  isExpanded: true,
                  value: unionWards.contains(_unionWard) ? _unionWard : null,
                  decoration: AppLabeledField.decoration(
                    hint: _upazila == null
                        ? 'আগে থানা / উপজেলা নির্বাচন করুন'
                        : (unionWards.isEmpty
                            ? 'এই থানার ওয়ার্ড তালিকা নেই'
                            : 'ইউনিয়ন / ওয়ার্ড নির্বাচন করুন'),
                  ),
                  items: unionWards
                      .map(
                        (uw) => DropdownMenuItem(
                          value: uw,
                          child: Text(
                            '${uw.nameBn} (${uw.type == LocalityType.union ? "ইউনিয়ন" : "ওয়ার্ড"})',
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: unionWards.isEmpty
                      ? null
                      : (uw) => setState(() => _unionWard = uw),
                ),
              ),
              const SizedBox(height: 12),
              AreaAutocompleteField(
                controller: _customAreaController,
                label: 'এলাকা / মহল্লা / রাস্তার নাম (সাজেশনসহ)',
                hint: 'এক অক্ষর লিখুন বা তালিকা থেকে বেছে নিন (যেমন: কোর্ট স্টেশন, সাহেব বাজার)',
                districtId: _district?.id,
                upazilaId: _upazila?.id,
                unionWardId: _unionWard?.id,
                onAreaSelected: (val) => setState(() => _areaName = val),
                onVoicePressed: context.watch<AiConfigService>().isVoiceEnabled
                    ? () async {
                        await _dictateIntoController(
                          _customAreaController,
                          title: 'রাস্তা বা এলাকার নাম বলুন',
                          exampleHint: 'রাস্তা, সেক্টর, ব্লক বা মহল্লার নাম স্পষ্টভাবে বলুন',
                          fieldHint: 'Bangladesh street, road, sector or neighborhood name',
                          samplePhrases: const [
                            'কোর্ট স্টেশন, রাজশাহী',
                            'রোড ১০/এ, ধানমন্ডি',
                            'সেক্টর ৪, উত্তরা',
                          ],
                          appendWithSpace: false,
                        );
                        if (mounted && _customAreaController.text.trim().isNotEmpty) {
                          final spoken = _customAreaController.text.trim();
                          setState(() => _areaName = spoken);
                          context.read<LocationRepository>().learnAndSaveArea(
                            areaName: spoken,
                            districtId: _district?.id,
                            upazilaThanaId: _upazila?.id,
                            unionWardId: _unionWard?.id,
                          );
                        }
                      }
                    : null,
              ),
              if (_intent != PropertyIntent.houseWanted) ...[
                const SizedBox(height: 12),
                AppTextField(
                  controller: _addressDetailController,
                  label: 'বিস্তারিত ঠিকানা (বাড়ি/প্লট নম্বর)',
                  hint: 'বাড়ি # ১২, হোল্ডিং # ৩',
                  helperText: 'গোপনীয়তার স্বার্থে সঠিক ফ্ল্যাট ও বাড়ি নম্বর সর্বসাধারণের কাছে গোপন রাখা হবে।',
                  onVoicePressed: context.watch<AiConfigService>().isVoiceEnabled
                      ? () => _dictateIntoController(
                            _addressDetailController,
                            title: 'বিস্তারিত ঠিকানা বলুন',
                            exampleHint: 'বাড়ি, হোল্ডিং, প্লট বা ফ্ল্যাট নম্বর বলুন',
                            fieldHint: 'House or holding address in Bangladesh',
                            samplePhrases: const [
                              'বাড়ি ১২, রোড ৫, ফ্ল্যাট ৩বি',
                              'হোল্ডিং ২৪, পূর্ব কাজীপাড়া',
                            ],
                            appendWithSpace: false,
                          )
                      : null,
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: _googleMapsUrlController,
                  label: 'গুগল ম্যাপ লোকেশন শেয়ার লিংক (ঐচ্ছিক)',
                  hint: 'https://maps.app.goo.gl/... অথবা 24.3745, 88.6042',
                  helperText: 'Google Maps অ্যাপ থেকে লোকেশন Share → Copy link করে এখানে পেস্ট করুন।',
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.location_searching_rounded, size: 18),
                    label: const Text('গুগল ম্যাপ খুলুন (পিন দেখে লিংক কপি করুন)'),
                    onPressed: () {
                      final query = [
                        _customAreaController.text.trim(),
                        _upazila?.nameBn ?? '',
                        _district?.nameBn ?? '',
                        'Bangladesh',
                      ].where((s) => s.isNotEmpty).join(', ');
                      MapsLinkHelper.openGoogleMaps(
                        googleMapsUrl: _googleMapsUrlController.text.trim(),
                        fallbackQuery: query,
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // STEP 3: Specs & Price (Dedicated Mess/Hostel Form vs Standard Flat/House Form)
  Widget _step3SpecsAndPrice() {
    if (_intent.isMess) {
      return _step3MessHostelSpecs();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _intent == PropertyIntent.houseWanted
              ? 'পছন্দের বাজেট ও বাসার চাহিদা'
              : 'ভাড়া ও প্রপার্টির সাইজ',
          style: AppTextStyles.headingMedium,
        ),
        const SizedBox(height: 16),
        AppTextField(
          controller: _priceController,
          label: _intent == PropertyIntent.houseWanted
              ? 'মাসিক বাজেট (টাকা)'
              : 'মাসিক ভাড়া (টাকা)',
          hint: 'যেমন: ১৫০০০',
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: AppTextField(
                controller: _advanceController,
                label: 'অগ্রিম / জামানত (টাকা)',
                hint: 'যেমন: ৪০০০০',
                keyboardType: TextInputType.number,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppTextField(
                controller: _serviceChargeController,
                label: 'সার্ভিস চার্জ (টাকা)',
                hint: 'যেমন: ৩০০০',
                keyboardType: TextInputType.number,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Checkbox(
              value: _isNegotiable,
              activeColor: AppColors.primary,
              onChanged: (val) => setState(() => _isNegotiable = val ?? false),
            ),
            const Text('ভাড়া আলোচনা সাপেক্ষ (Negotiable)'),
          ],
        ),
        const SizedBox(height: 16),
        AppTextField(
          controller: _sizeController,
          label: 'মোট আয়তন (স্কয়ার ফিট)',
          hint: 'যেমন: ১২৫০',
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('বেডরুম:', style: TextStyle(fontWeight: FontWeight.bold)),
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: () {
                    if (_bedrooms > 1) setState(() => _bedrooms--);
                  },
                ),
                Text('$_bedrooms টি', style: const TextStyle(fontWeight: FontWeight.bold)),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () => setState(() => _bedrooms++),
                ),
              ],
            ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('বাথরুম:', style: TextStyle(fontWeight: FontWeight.bold)),
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: () {
                    if (_bathrooms > 1) setState(() => _bathrooms--);
                  },
                ),
                Text('$_bathrooms টি', style: const TextStyle(fontWeight: FontWeight.bold)),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () => setState(() => _bathrooms++),
                ),
              ],
            ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text('ভবনটি মোট কত তলা:', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: () {
                    if (_totalBuildingFloors > 1) {
                      setState(() {
                        _totalBuildingFloors--;
                        if (_floorNumber > _totalBuildingFloors) {
                          _floorNumber = _totalBuildingFloors;
                        }
                      });
                    }
                  },
                ),
                Text('$_totalBuildingFloors তলা', style: const TextStyle(fontWeight: FontWeight.bold)),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () {
                    if (_totalBuildingFloors < 25) {
                      setState(() => _totalBuildingFloors++);
                    }
                  },
                ),
              ],
            ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text('বাসা / ফ্ল্যাট কোন তলায়:', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: () {
                    if (_floorNumber > 0) setState(() => _floorNumber--);
                  },
                ),
                Text(
                  _floorNumber == 0 ? 'নিচতলা' : '$_floorNumber তলা',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () {
                    if (_floorNumber < _totalBuildingFloors) {
                      setState(() => _floorNumber++);
                    }
                  },
                ),
              ],
            ),
          ],
        ),
        if (_intent.isRental) ...[
          const SizedBox(height: 14),
          AppLabeledField(
            label: 'কাদের জন্য ভাড়া (ভাড়াটিয়ার ধরন)',
            child: DropdownButtonFormField<String>(
              isExpanded: true,
              value: _tenantPreference,
              decoration: AppLabeledField.decoration(),
              items: const ['যেকোনো', 'ফ্যামিলি', 'ব্যাচেলর', 'ছাত্রী / কর্মজীবী নারী', 'অফিস / কমার্শিয়াল']
                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: (v) => setState(() => _tenantPreference = v ?? 'যেকোনো'),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: AppLabeledField(
                  label: 'কোন মাস থেকে খালি',
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    value: _availableFromMonth,
                    decoration: AppLabeledField.decoration(),
                    items: const [
                      'তাৎক্ষণিক',
                      'জানুয়ারি',
                      'ফেব্রুয়ারি',
                      'মার্চ',
                      'এপ্রিল',
                      'মে',
                      'জুন',
                      'জুলাই',
                      'আগস্ট',
                      'সেপ্টেম্বর',
                      'অক্টোবর',
                      'নভেম্বর',
                      'ডিসেম্বর',
                    ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                    onChanged: (v) => setState(() => _availableFromMonth = v ?? 'তাৎক্ষণিক'),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppLabeledField(
                  label: 'গ্যাস ব্যবস্থা',
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    value: _gasType,
                    decoration: AppLabeledField.decoration(),
                    items: const ['লাইন গ্যাস', 'সিলিন্ডার গ্যাস', 'নেই']
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) => setState(() => _gasType = v ?? 'লাইন গ্যাস'),
                  ),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 14),
        AppTextField(
          controller: _contactPhoneController,
          label: 'সরাসরি কল / WhatsApp নম্বর (ঐচ্ছিক)',
          hint: 'যেমন: 017XXXXXXXX',
          keyboardType: TextInputType.phone,
          helperText: 'দিলে আগ্রহীরা সরাসরি ১-ক্লিকে কল বা WhatsApp করতে পারবেন।',
        ),
      ],
    );
  }

  // Dedicated Step 3 for Mess / Hostel Seat ads
  Widget _step3MessHostelSpecs() {
    const allMessAmenities = [
      'হাই-স্পিড WiFi',
      'খাবার রান্নার বুয়া',
      'বিশুদ্ধ ফিল্টার পানি',
      'খাট ও পড়ার টেবিল',
      'ফ্রিজ',
      'আইপিএস / জেনারেটর',
      'সিসিটিভি ও নিরাপত্তা',
      'বাইক/সাইকেল পার্কিং',
      'অ্যাটাচ বাথরুম',
      'বারান্দা',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('মেস / হোস্টেল সিটের বিবরণ ও ভাড়া', style: AppTextStyles.headingMedium),
        const SizedBox(height: 16),
        AppTextField(
          controller: _priceController,
          label: 'প্রতি সিটের মাসিক ভাড়া (টাকা)',
          hint: 'যেমন: ৩৫০০',
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 12),
        AppTextField(
          controller: _advanceController,
          label: 'সিকিউরিটি / অগ্রিম জামানত (ঐচ্ছিক)',
          hint: 'যেমন: ২০০০',
          keyboardType: TextInputType.number,
        ),
        Row(
          children: [
            Checkbox(
              value: _isNegotiable,
              activeColor: AppColors.primary,
              onChanged: (val) => setState(() => _isNegotiable = val ?? false),
            ),
            const Text('সিট ভাড়া আলোচনা সাপেক্ষ'),
          ],
        ),
        const SizedBox(height: 12),
        AppLabeledField(
          label: 'কাদের জন্য (মেস / হোস্টেলের ধরন)',
          child: DropdownButtonFormField<String>(
            isExpanded: true,
            value: _messResidentType,
            decoration: AppLabeledField.decoration(),
            items: const [
              'ছাত্র / পুরুষ মেস',
              'ছাত্রী / মহিলা হোস্টেল',
              'চাকরিজীবী পুরুষ',
              'চাকরিজীবী নারী',
            ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
            onChanged: (v) => setState(() => _messResidentType = v ?? 'ছাত্র / পুরুষ মেস'),
          ),
        ),
        const SizedBox(height: 12),
        AppLabeledField(
          label: 'রুমের ধরন',
          child: DropdownButtonFormField<String>(
            isExpanded: true,
            value: _messRoomType,
            decoration: AppLabeledField.decoration(),
            items: const [
              'সিঙ্গেল রুম (১ জন)',
              '২ সিটের রুম',
              '৩ সিটের রুম',
              '৪+ সিটের রুম / ডরমিটরি',
            ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
            onChanged: (v) => setState(() => _messRoomType = v ?? '২ সিটের রুম'),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('কতটি সিট খালি আছে:', style: TextStyle(fontWeight: FontWeight.bold)),
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: () {
                    if (_availableSeats > 1) setState(() => _availableSeats--);
                  },
                ),
                Text('$_availableSeats টি', style: const TextStyle(fontWeight: FontWeight.bold)),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () => setState(() => _availableSeats++),
                ),
              ],
            ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text('ভবনটি মোট কত তলা:', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: () {
                    if (_totalBuildingFloors > 1) {
                      setState(() {
                        _totalBuildingFloors--;
                        if (_floorNumber > _totalBuildingFloors) {
                          _floorNumber = _totalBuildingFloors;
                        }
                      });
                    }
                  },
                ),
                Text('$_totalBuildingFloors তলা', style: const TextStyle(fontWeight: FontWeight.bold)),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () {
                    if (_totalBuildingFloors < 25) {
                      setState(() => _totalBuildingFloors++);
                    }
                  },
                ),
              ],
            ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text('মেস রুমটি কোন তলায়:', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: () {
                    if (_floorNumber > 0) setState(() => _floorNumber--);
                  },
                ),
                Text(
                  _floorNumber == 0 ? 'নিচতলা' : '$_floorNumber তলা',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () {
                    if (_floorNumber < _totalBuildingFloors) {
                      setState(() => _floorNumber++);
                    }
                  },
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        AppLabeledField(
          label: 'খাবার (মিল) ব্যবস্থা',
          child: DropdownButtonFormField<String>(
            isExpanded: true,
            value: _mealSystem,
            decoration: AppLabeledField.decoration(),
            items: const [
              'খাবার সহ (মিল ভাড়ার সাথে যুক্ত)',
              'মিল সিস্টেম আছে (খাবার বিল আলাদা)',
              'খাবার নেই (নিজস্ব ব্যবস্থা)',
            ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
            onChanged: (v) =>
                setState(() => _mealSystem = v ?? 'মিল সিস্টেম আছে (খাবার বিল আলাদা)'),
          ),
        ),
        const SizedBox(height: 12),
        AppLabeledField(
          label: 'অন্যান্য বিল (বিদ্যুৎ, গ্যাস, WiFi, বুয়া)',
          child: DropdownButtonFormField<String>(
            isExpanded: true,
            value: _utilityBilling,
            decoration: AppLabeledField.decoration(),
            items: const [
              'সব বিল ভাড়ার সাথে যুক্ত',
              'বিদ্যুৎ/WiFi/বুয়া বিল আলাদা',
            ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
            onChanged: (v) =>
                setState(() => _utilityBilling = v ?? 'বিদ্যুৎ/WiFi/বুয়া বিল আলাদা'),
          ),
        ),
        const SizedBox(height: 12),
        AppLabeledField(
          label: 'কোন মাস থেকে খালি',
          child: DropdownButtonFormField<String>(
            isExpanded: true,
            value: _availableFromMonth,
            decoration: AppLabeledField.decoration(),
            items: const [
              'তাৎক্ষণিক',
              'জানুয়ারি',
              'ফেব্রুয়ারি',
              'মার্চ',
              'এপ্রিল',
              'মে',
              'জুন',
              'জুলাই',
              'আগস্ট',
              'সেপ্টেম্বর',
              'অক্টোবর',
              'নভেম্বর',
              'ডিসেম্বর',
            ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
            onChanged: (v) => setState(() => _availableFromMonth = v ?? 'তাৎক্ষণিক'),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'মেস / হোস্টেলের বিশেষ সুবিধাসমূহ:',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: allMessAmenities.map((item) {
            final selected = _messAmenities.contains(item);
            return FilterChip(
              selected: selected,
              selectedColor: AppColors.primaryLight,
              label: Text(item, style: const TextStyle(fontSize: 12)),
              onSelected: (v) {
                setState(() {
                  if (v) {
                    _messAmenities.add(item);
                  } else {
                    _messAmenities.remove(item);
                  }
                });
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        AppTextField(
          controller: _contactPhoneController,
          label: 'সরাসরি কল / WhatsApp নম্বর (ঐচ্ছিক)',
          hint: 'যেমন: 017XXXXXXXX',
          keyboardType: TextInputType.phone,
          helperText: 'দিলে আগ্রহীরা সরাসরি ১-ক্লিকে কল বা WhatsApp করতে পারবেন।',
        ),
      ],
    );
  }

  Future<void> _pickAndUploadPhoto(MediaSourceType source) async {
    final user = context.read<AuthRepository>().currentUser;
    if (user == null) return;

    setState(() => _isUploadingMedia = true);
    try {
      final picked = await _mediaPicker.pickImage(
        source: source,
        maxWidth: 1280,
        maxHeight: 960,
        imageQuality: 78,
      );
      if (picked != null) {
        final uploadedUrl = await ListingMediaService.uploadListingPhoto(
          ownerUserId: user.id,
          bytes: picked.bytes,
          mimeType: picked.mimeType,
        );
        if (mounted) {
          setState(() => _photoUrls.add(uploadedUrl));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ErrorMapper.mapToMessage(e))),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingMedia = false);
    }
  }

  void _showAddPhotoSourceSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('ছবি যুক্ত করুন', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded, color: AppColors.primary),
              title: const Text('ক্যামেরা দিয়ে ছবি তুলুন'),
              onTap: () {
                Navigator.pop(ctx);
                _pickAndUploadPhoto(MediaSourceType.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded, color: AppColors.primary),
              title: const Text('গ্যালারি থেকে ছবি বাছুন'),
              onTap: () {
                Navigator.pop(ctx);
                _pickAndUploadPhoto(MediaSourceType.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAndUploadVideo() async {
    final user = context.read<AuthRepository>().currentUser;
    if (user == null) return;

    setState(() => _isUploadingMedia = true);
    try {
      final picked = await _mediaPicker.pickVideo(
        source: MediaSourceType.gallery,
        maxDuration: const Duration(minutes: 2),
      );
      if (picked != null) {
        final uploadedUrl = await ListingMediaService.uploadListingVideo(
          ownerUserId: user.id,
          bytes: picked.bytes,
          fallbackLocalPath: picked.path,
          mimeType: picked.mimeType,
        );
        if (mounted) {
          setState(() => _videoUrl = uploadedUrl);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ErrorMapper.mapToMessage(e))),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingMedia = false);
    }
  }

  // STEP 4: Media (Real Camera / Gallery Upload — Strictly Optional)
  Widget _step4Media() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('ছবি ও ভিডিও যুক্ত করুন (ঐচ্ছিক)', style: AppTextStyles.headingMedium),
        const SizedBox(height: 8),
        Text(
          'ক্যামেরা বা গ্যালারি থেকে আসল ছবি ও ভিডিও দিতে পারেন। না দিলেও ফেসবুক পোস্টের মতো সুন্দরভাবে প্রকাশিত হবে।',
          style: AppTextStyles.bodyMedium,
        ),
        const SizedBox(height: 16),
        if (_isUploadingMedia)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: LinearProgressIndicator(color: AppColors.primary),
          ),
        SizedBox(
          height: 124,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              ..._photoUrls.asMap().entries.map((entry) {
                final idx = entry.key;
                final url = entry.value;
                final provider = AppImageHelper.provider(url);
                return Stack(
                  children: [
                    Container(
                      width: 140,
                      margin: const EdgeInsets.only(right: 10),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(10),
                        image: provider != null
                            ? DecorationImage(image: provider, fit: BoxFit.cover)
                            : null,
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 14,
                      child: InkWell(
                        onTap: () => setState(() => _photoUrls.removeAt(idx)),
                        child: const CircleAvatar(
                          radius: 12,
                          backgroundColor: Colors.black54,
                          child: Icon(Icons.close, size: 14, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                );
              }),
              InkWell(
                onTap: _isUploadingMedia ? null : _showAddPhotoSourceSheet,
                child: Container(
                  width: 124,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add_a_photo_outlined, color: AppColors.primary),
                        SizedBox(height: 6),
                        Text('ছবি যোগ করুন', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: const BorderSide(color: AppColors.border),
          ),
          leading: const Icon(Icons.videocam_outlined, color: AppColors.primary),
          title: Text(_videoUrl != null ? 'ভিডিও যুক্ত করা হয়েছে' : 'প্রপার্টি ভিডিও যুক্ত করুন (ঐচ্ছিক)'),
          subtitle: const Text('সর্বোচ্চ ২ মিনিট, গ্যালারি থেকে MP4 বা MOV'),
          trailing: _videoUrl != null
              ? IconButton(
                  icon: const Icon(Icons.delete_outline, color: AppColors.error),
                  onPressed: () => setState(() => _videoUrl = null),
                )
              : OutlinedButton(
                  onPressed: _isUploadingMedia ? null : _pickAndUploadVideo,
                  child: const Text('ভিডিও দিন'),
                ),
        ),
      ],
    );
  }

  // STEP 5: Preview & Generated Ad
  Widget _step5Preview() {
    final user = context.watch<AuthRepository>().currentUser;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('বিজ্ঞাপনের প্রিভিউ ও শিরোনাম', style: AppTextStyles.headingMedium),
        const SizedBox(height: 8),
        Text('প্রদত্ত তথ্যের ভিত্তিতে স্বয়ংক্রিয়ভাবে তৈরি হয়েছে:', style: AppTextStyles.bodyMedium),
        const SizedBox(height: 12),
        // Optional Colorful Poster Generator right BEFORE publishing!
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: context.primaryTint,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.auto_awesome_rounded, color: AppColors.accent, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _intent == PropertyIntent.houseWanted
                          ? 'রঙিন "বাসা চাই" পোস্টার যোগ করুন'
                          : 'রঙিন টু-লেট / বিক্রয় পোস্টার যোগ করুন',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: context.textPrimary,
                      ),
                    ),
                    Text(
                      _photoUrls.isNotEmpty
                          ? '${_photoUrls.length}টি ছবি/পোস্টার যুক্ত আছে'
                          : '৮টি কালার থেকে বেছে পোস্টার ছবি পোস্টে বসাতে পারেন',
                      style: TextStyle(fontSize: 11.5, color: context.textSecondary),
                    ),
                  ],
                ),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                onPressed: () {
                  final draft = PropertyListingModel(
                    id: 'draft_preview',
                    ownerUserId: user?.id ?? 'draft',
                    ownerDisplayName: user?.displayName,
                    propertyIntent: _intent,
                    title: _titleController.text.trim().isNotEmpty
                        ? _titleController.text.trim()
                        : _intent.displayNameBn,
                    description: _descriptionController.text.trim(),
                    division: _division?.nameBn ?? 'ঢাকা',
                    district: _district?.nameBn ?? 'ঢাকা',
                    upazilaThana: _upazila?.nameBn ?? '',
                    unionWard: _unionWard?.nameBn,
                    area: _areaName ?? _customAreaController.text.trim(),
                    addressText: _addressDetailController.text.trim(),
                    price: double.tryParse(_priceController.text.trim()) ?? 0,
                    isPriceNegotiable: _isNegotiable,
                    bedrooms: _intent.isMess ? 0 : _bedrooms,
                    bathrooms: _intent.isMess ? 0 : _bathrooms,
                    balconies: _intent.isMess ? 0 : _balconies,
                    areaSqFt: double.tryParse(_sizeController.text.trim()) ?? 0,
                    floorNumber: _floorNumber,
                    totalBuildingFloors: _totalBuildingFloors,
                    contactPhone: _contactPhoneController.text.trim().isNotEmpty
                        ? _contactPhoneController.text.trim()
                        : user?.phoneNumber,
                    lastConfirmedAt: DateTime.now(),
                    createdAt: DateTime.now(),
                    updatedAt: DateTime.now(),
                  );
                  ToLetPosterSheet.show(
                    context,
                    draft,
                    onPosterAttached: (url) {
                      if (mounted) {
                        setState(() => _photoUrls.insert(0, url));
                      }
                    },
                  );
                },
                child: const Text('পোস্টার বানান', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AppTextField(
          controller: _titleController,
          label: 'বিজ্ঞাপনের শিরোনাম (Title)',
          maxLines: 2,
          onVoicePressed: context.watch<AiConfigService>().isVoiceEnabled
              ? () => _dictateIntoController(
                    _titleController,
                    title: 'বিজ্ঞাপনের শিরোনাম বলুন',
                    exampleHint: 'সংক্ষিপ্ত ও আকর্ষণীয় শিরোনাম মুখে বলুন',
                    fieldHint: 'Property rental or sale listing title in Bangladesh',
                    samplePhrases: const [
                      'উত্তরায় ৩ বেডরুমের আধুনিক ফ্ল্যাট ভাড়া',
                      'মিরপুরে ফ্যামিলি বাসা ভাড়া হবে',
                    ],
                    appendWithSpace: false,
                  )
              : null,
        ),
        const SizedBox(height: 16),
        AppTextField(
          controller: _descriptionController,
          label: 'বিস্তারিত বিবরণ (Description)',
          maxLines: 5,
          onVoicePressed: context.watch<AiConfigService>().isVoiceEnabled
              ? () => _dictateIntoController(
                    _descriptionController,
                    title: 'প্রপার্টির বিবরণ মুখে বলুন',
                    exampleHint: 'রুম, সুযোগ-সুবিধা, গ্যাস, লিফট ও শর্তাবলী বলুন',
                    fieldHint: 'Detailed property rental description in Bangladesh',
                    samplePhrases: const [
                      '৩ বেডরুম, ২ বাথরুম, লিফট ও লাইনের গ্যাস আছে',
                      'দক্ষিণমুখী খোলামেলা বাসা, ২৪ ঘণ্টা পানি ও নিরাপত্তা',
                    ],
                  )
              : null,
        ),
      ],
    );
  }
}

