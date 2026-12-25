import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../../app/app_colors.dart';
import '../../../../app/app_text_styles.dart';
import '../../../../app/route_names.dart';
import '../../../../core/constants/property_enums.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/ai_config_service.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_labeled_field.dart';
import '../../../../core/widgets/voice_input_sheet.dart';
import '../../../../data/models/building_model.dart';
import '../../../../data/models/property_listing_model.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/property_repository.dart';

/// 5-second Quick Rent Sheet for a pre-saved Building / Mess.
/// Inherits full location, Google Maps pin, total floors, amenities, gas, and contact phone.
class QuickRentFromBuildingSheet extends StatefulWidget {
  final BuildingModel building;
  final BuildingUnitTemplate? preselectedUnit;

  const QuickRentFromBuildingSheet({
    super.key,
    required this.building,
    this.preselectedUnit,
  });

  static Future<void> show(
    BuildContext context,
    BuildingModel building, {
    BuildingUnitTemplate? preselectedUnit,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => QuickRentFromBuildingSheet(
        building: building,
        preselectedUnit: preselectedUnit,
      ),
    );
  }

  @override
  State<QuickRentFromBuildingSheet> createState() =>
      _QuickRentFromBuildingSheetState();
}

class _QuickRentFromBuildingSheetState
    extends State<QuickRentFromBuildingSheet> {
  PropertyIntent _intent = PropertyIntent.flatRent;
  late int _floorNumber;
  int _bedrooms = 2;
  int _bathrooms = 2;
  int _balconies = 1;
  int _availableSeats = 1;
  String _messRoomType = '২ সিটের রুম';
  String _tenantPreference = 'যেকোনো';
  String _availableMonth = 'তাৎক্ষণিক';
  bool _isNegotiable = false;
  bool _isSubmitting = false;

  final TextEditingController _unitLabelCtrl = TextEditingController();
  final TextEditingController _priceCtrl = TextEditingController();
  final TextEditingController _noteCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _floorNumber = widget.building.totalFloors >= 2 ? 2 : 0;
    if (widget.building.isMessOrHostel) {
      _intent = PropertyIntent.messSeat;
      _tenantPreference = widget.building.buildingType.contains('ছাত্রী')
          ? 'ছাত্রী / মহিলা হোস্টেল'
          : 'ছাত্র / পুরুষ মেস';
    }
    final u = widget.preselectedUnit;
    if (u != null) {
      _floorNumber = u.floorNumber.clamp(0, widget.building.totalFloors);
      _unitLabelCtrl.text = u.unitLabel;
      _bedrooms = (u.bedrooms > 0 ? u.bedrooms : 2).clamp(1, 6);
      _bathrooms = (u.bathrooms > 0 ? u.bathrooms : 1).clamp(1, 5);
      _balconies = u.balconies.clamp(0, 5);
      if (u.seatCount != null && u.seatCount! > 0) {
        _availableSeats = u.seatCount!.clamp(1, 6);
        _messRoomType = switch (u.seatCount!) {
          1 => 'সিঙ্গেল রুম (১ জন)',
          2 => '২ সিটের রুম',
          3 => '৩ সিটের রুম',
          _ => '৪+ সিটের রুম',
        };
      }
      if (u.defaultRent != null && u.defaultRent! > 0) {
        _priceCtrl.text = u.defaultRent!.toInt().toString();
      }
    }
  }

  @override
  void dispose() {
    _unitLabelCtrl.dispose();
    _priceCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _publishQuickListing() async {
    final price = double.tryParse(_priceCtrl.text.trim()) ?? 0;
    if (price <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.trRead('অনুগ্রহ করে মাসিক ভাড়া লিখুন।', 'Please enter monthly rent.')),
        ),
      );
      return;
    }

    final user = context.read<AuthRepository>().currentUser;
    if (user == null) return;

    setState(() => _isSubmitting = true);
    try {
      final b = widget.building;
      final propertyRepo = context.read<PropertyRepository>();
      final floorLabel = _floorNumber == 0 ? 'নিচতলা' : '$_floorNumber তলা';
      final unitLabel = _unitLabelCtrl.text.trim().isNotEmpty
          ? _unitLabelCtrl.text.trim()
          : (_intent.isMess ? 'মেস সিট ($floorLabel)' : 'ইউনিট ($floorLabel)');
      final bName = (b.buildingName != null && b.buildingName!.trim().isNotEmpty)
          ? b.buildingName!.trim()
          : b.area;

      final autoTitle = _intent.isMess
          ? '$bName — $floorLabel-এ $_messRoomType ($_availableSeats সিট খালি)'
          : '$bName — $floorLabel ($unitLabel) ${_intent.displayNameBn}';

      final autoDesc = _noteCtrl.text.trim().isNotEmpty
          ? _noteCtrl.text.trim()
          : '$bName (${b.totalFloors} তলা ভবন)-এর $floorLabel-এ $unitLabel ভাড়া দেওয়া হবে। লোকেশন: ${b.area}, ${b.upazilaThana}, ${b.district}।';

      final unit = await propertyRepo.createUnit(
        buildingId: b.id,
        unitNumber: unitLabel,
        floorNumber: _floorNumber,
        propertyIntent: _intent,
        bedrooms: _intent.isMess ? 0 : _bedrooms,
        bathrooms: _intent.isMess ? 0 : _bathrooms,
        areaSqFt: 0,
        rentOrSalePrice: price,
        unitAmenities: b.commonAmenities,
        availableFromDate: DateTime.now(),
        createdByUserId: user.id,
      );

      final listing = PropertyListingModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        buildingId: b.id,
        unitId: unit.id,
        ownerUserId: user.id,
        ownerDisplayName: user.displayName,
        ownerPhotoUrl: user.profilePhotoUrl,
        propertyIntent: _intent,
        title: autoTitle,
        description: autoDesc,
        division: b.division,
        district: b.district,
        upazilaThana: b.upazilaThana,
        unionWard: b.unionWard,
        area: b.area,
        addressText: b.addressText,
        latitude: b.latitude,
        longitude: b.longitude,
        googleMapsUrl: b.googleMapsUrl,
        price: price,
        isPriceNegotiable: _isNegotiable,
        bedrooms: _intent.isMess ? 0 : _bedrooms,
        bathrooms: _intent.isMess ? 0 : _bathrooms,
        balconies: _intent.isMess ? 0 : _balconies,
        floorNumber: _floorNumber,
        totalBuildingFloors: b.totalFloors,
        tenantPreference: _tenantPreference,
        availableFromMonth: _availableMonth,
        gasType: _intent.isMess ? null : b.gasType,
        contactPhone: b.contactPhone ?? user.phoneNumber,
        isDirectOwner: true,
        messRoomType: _intent.isMess ? _messRoomType : null,
        availableSeats: _intent.isMess ? _availableSeats : null,
        amenities: b.commonAmenities,
        status: ListingStatus.published,
        verificationBadges: const [VerificationBadgeType.phoneVerified],
        lastConfirmedAt: DateTime.now(),
        publishedAt: DateTime.now(),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await propertyRepo.createListing(listing);
      if (mounted) {
        final msg = context.trRead(
          '১-ক্লিকে বিজ্ঞাপনটি সফলভাবে প্রকাশিত হয়েছে!',
          'Listing published with 1-click successfully!',
        );
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            backgroundColor: AppColors.success,
          ),
        );
        context.go(RouteNames.home);
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEn = context.isEnglish;
    final b = widget.building;
    final floors = List.generate(b.totalFloors + 1, (i) => i);

    return Container(
      padding: EdgeInsets.fromLTRB(
        18,
        14,
        18,
        MediaQuery.of(context).viewInsets.bottom + 18,
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(Icons.flash_on_rounded, color: AppColors.accent),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    context.tr('দ্রুত ফ্লোর / রুম ভাড়া দিন', 'Quick Rent Floor / Room'),
                    style: AppTextStyles.headingSmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primaryLight.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                isEn
                    ? '🏢 ${b.buildingName ?? "My Building"} • ${b.totalFloors} Floors • ${b.area}, ${b.district}'
                    : '🏢 ${b.buildingName ?? "আমার ভবন"} • ${b.totalFloors} তলা • ${b.area}, ${b.district}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(height: 14),

            AppLabeledField(
              label: context.tr('কী ভাড়া দেবেন', 'What are you renting?'),
              child: DropdownButtonFormField<PropertyIntent>(
                isExpanded: true,
                value: _intent,
                decoration: AppLabeledField.decoration(),
                items: const [
                  PropertyIntent.flatRent,
                  PropertyIntent.houseRent,
                  PropertyIntent.messSeat,
                  PropertyIntent.sublet,
                  PropertyIntent.roomRent,
                ]
                    .map((e) => DropdownMenuItem(value: e, child: Text(e.displayName(isEn))))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _intent = v);
                },
              ),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: AppLabeledField(
                    label: context.tr('কোন তলা', 'Which Floor'),
                    child: DropdownButtonFormField<int>(
                      isExpanded: true,
                      value: floors.contains(_floorNumber) ? _floorNumber : 0,
                      decoration: AppLabeledField.decoration(),
                      items: floors
                          .map(
                            (f) => DropdownMenuItem(
                              value: f,
                              child: Text(
                                f == 0
                                    ? context.tr('নিচতলা', 'Ground Floor')
                                    : context.tr('$f তলা', 'Floor $f'),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => _floorNumber = v ?? 0),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppLabeledField(
                    label: _intent.isMess
                        ? context.tr('রুম নম্বর', 'Room Number')
                        : context.tr('ফ্ল্যাট / ইউনিট', 'Flat / Unit'),
                    child: TextField(
                      controller: _unitLabelCtrl,
                      decoration: AppLabeledField.decoration(
                        hint: _intent.isMess
                            ? context.tr('যেমন: রুম ৩০২', 'e.g. Room 302')
                            : context.tr('যেমন: ফ্ল্যাট ৪-বি', 'e.g. Flat 4B'),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            AppLabeledField(
              label: _intent.isMess
                  ? context.tr('প্রতি সিটের মাসিক ভাড়া (টাকা)', 'Monthly Rent per Seat (BDT)')
                  : context.tr('মাসিক ভাড়া (টাকা)', 'Monthly Rent (BDT)'),
              child: TextField(
                controller: _priceCtrl,
                keyboardType: TextInputType.number,
                decoration: AppLabeledField.decoration(
                  hint: _intent.isMess
                      ? context.tr('যেমন: 3500', 'e.g. 3500')
                      : context.tr('যেমন: 15000', 'e.g. 15000'),
                ),
              ),
            ),
            const SizedBox(height: 12),

            if (_intent.isMess) ...[
              Row(
                children: [
                  Expanded(
                    child: AppLabeledField(
                      label: context.tr('রুমের ধরন', 'Room Type'),
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        value: _messRoomType,
                        decoration: AppLabeledField.decoration(),
                        items: const ['সিঙ্গেল রুম (১ জন)', '২ সিটের রুম', '৩ সিটের রুম', '৪+ সিটের রুম']
                            .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                            .toList(),
                        onChanged: (v) => setState(() => _messRoomType = v ?? '২ সিটের রুম'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppLabeledField(
                      label: context.tr('খালি সিট', 'Available Seats'),
                      child: DropdownButtonFormField<int>(
                        isExpanded: true,
                        value: _availableSeats,
                        decoration: AppLabeledField.decoration(),
                        items: [1, 2, 3, 4, 5, 6]
                            .map((e) => DropdownMenuItem(
                                  value: e,
                                  child: Text(isEn ? '$e Seats' : '$e টি সিট'),
                                ))
                            .toList(),
                        onChanged: (v) => setState(() => _availableSeats = v ?? 1),
                      ),
                    ),
                  ),
                ],
              ),
            ] else ...[
              Row(
                children: [
                  Expanded(
                    child: AppLabeledField(
                      label: context.tr('বেডরুম', 'Bedrooms'),
                      child: DropdownButtonFormField<int>(
                        isExpanded: true,
                        value: _bedrooms,
                        decoration: AppLabeledField.decoration(),
                        items: [1, 2, 3, 4, 5, 6]
                            .map((e) => DropdownMenuItem(
                                  value: e,
                                  child: Text(isEn ? '$e Bed' : '$e বেড'),
                                ))
                            .toList(),
                        onChanged: (v) => setState(() => _bedrooms = v ?? 2),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppLabeledField(
                      label: context.tr('বাথরুম', 'Bathrooms'),
                      child: DropdownButtonFormField<int>(
                        isExpanded: true,
                        value: _bathrooms,
                        decoration: AppLabeledField.decoration(),
                        items: [1, 2, 3, 4, 5]
                            .map((e) => DropdownMenuItem(
                                  value: e,
                                  child: Text(isEn ? '$e Bath' : '$e বাথ'),
                                ))
                            .toList(),
                        onChanged: (v) => setState(() => _bathrooms = v ?? 2),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),

            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: AppLabeledField(
                    label: context.tr('কবে থেকে খালি', 'Available From'),
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: _availableMonth,
                      decoration: AppLabeledField.decoration(),
                      items: const ['তাৎক্ষণিক', 'জানুয়ারি', 'ফেব্রুয়ারি', 'মার্চ', 'এপ্রিল', 'মে', 'জুন', 'জুলাই', 'আগস্ট', 'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর']
                          .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                          .toList(),
                      onChanged: (v) => setState(() => _availableMonth = v ?? 'তাৎক্ষণিক'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    value: _isNegotiable,
                    activeColor: AppColors.primary,
                    title: Text(context.tr('আলোচনা সাপেক্ষ', 'Negotiable'), style: const TextStyle(fontSize: 12)),
                    onChanged: (v) => setState(() => _isNegotiable = v ?? false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            AppLabeledField(
              label: context.tr('অতিরিক্ত নোট (ঐচ্ছিক)', 'Extra Note (Optional)'),
              child: TextField(
                controller: _noteCtrl,
                maxLines: 2,
                decoration: AppLabeledField.decoration(
                  hint: context.tr('যেমন: দক্ষিণমুখী, পর্যাপ্ত আলো-বাতাস আছে', 'e.g. South-facing with plenty of sunlight'),
                ).copyWith(
                  suffixIcon: context.watch<AiConfigService>().isVoiceEnabled
                      ? IconButton(
                          icon: const Icon(Icons.mic_rounded, color: AppColors.accent, size: 20),
                          onPressed: () async {
                            final text = await VoiceInputSheet.dictateText(
                              context,
                              title: context.trRead('অতিরিক্ত বিবরণ বলুন', 'Speak Extra Note'),
                              exampleHint: context.trRead('বাসা বা রুমের সুবিধা বলুন', 'Describe unit highlights'),
                              fieldHint: 'Short note for rental unit listing',
                            );
                            if (text != null && text.isNotEmpty && mounted) {
                              setState(() {
                                _noteCtrl.text = _noteCtrl.text.trim().isEmpty
                                    ? text
                                    : '${_noteCtrl.text.trim()} $text';
                              });
                            }
                          },
                        )
                      : null,
                ),
              ),
            ),
            const SizedBox(height: 16),

            AppButton(
              label: context.tr('দ্রুত প্রকাশ করুন', 'Publish Instantly'),
              isLoading: _isSubmitting,
              onPressed: _isSubmitting ? null : _publishQuickListing,
            ),
          ],
        ),
      ),
    );
  }
}
