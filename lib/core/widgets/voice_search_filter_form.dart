import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/app_colors.dart';
import '../../data/models/location_models.dart';
import '../../data/repositories/location_repository.dart';
import '../constants/property_enums.dart';
import '../localization/app_localizations.dart';
import 'area_autocomplete_field.dart';

/// Modular review-and-edit filter form inside VoiceInputSheet.
/// Provides 100% parity with SearchWizardScreen (cascading Bangladesh locations,
/// intent, min/max budget, bedrooms, bathrooms, and amenities).
class VoiceSearchFilterForm extends StatelessWidget {
  static const List<String> allAmenities = [
    'লিফট (Lift)',
    'জেনারেটর (Generator)',
    'গ্যাস লাইন (Gas)',
    'গাড়ি পার্কিং (Car Parking)',
    'সিসিটিভি ও সিকিউরিটি',
    'বারান্দা (Balcony)',
  ];

  final PropertyIntent? selectedIntent;
  final LocationDivision? selectedDivision;
  final LocationDistrict? selectedDistrict;
  final LocationUpazilaThana? selectedUpazila;
  final LocationUnionWard? selectedUnionWard;
  final String? selectedCanonicalArea;
  final TextEditingController customAreaController;
  final TextEditingController minBudgetController;
  final TextEditingController maxBudgetController;
  final int? selectedBedrooms;
  final int? selectedBathrooms;
  final Set<String> selectedAmenities;

  final ValueChanged<PropertyIntent?> onIntentChanged;
  final ValueChanged<LocationDivision?> onDivisionChanged;
  final ValueChanged<LocationDistrict?> onDistrictChanged;
  final ValueChanged<LocationUpazilaThana?> onUpazilaChanged;
  final ValueChanged<LocationUnionWard?> onUnionWardChanged;
  final ValueChanged<String?> onCanonicalAreaChanged;
  final ValueChanged<int?> onBedroomsChanged;
  final ValueChanged<int?> onBathroomsChanged;
  final ValueChanged<String> onAmenityToggled;

  const VoiceSearchFilterForm({
    super.key,
    required this.selectedIntent,
    required this.selectedDivision,
    required this.selectedDistrict,
    required this.selectedUpazila,
    required this.selectedUnionWard,
    required this.selectedCanonicalArea,
    required this.customAreaController,
    required this.minBudgetController,
    required this.maxBudgetController,
    required this.selectedBedrooms,
    required this.selectedBathrooms,
    required this.selectedAmenities,
    required this.onIntentChanged,
    required this.onDivisionChanged,
    required this.onDistrictChanged,
    required this.onUpazilaChanged,
    required this.onUnionWardChanged,
    required this.onCanonicalAreaChanged,
    required this.onBedroomsChanged,
    required this.onBathroomsChanged,
    required this.onAmenityToggled,
  });

  InputDecoration _boxDecoration({
    required String label,
    String? hint,
    String? prefixText,
    Widget? prefixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixText: prefixText,
      prefixIcon: prefixIcon,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEn = context.isEnglish;
    final locRepo = context.watch<LocationRepository>();
    final divisions = locRepo.divisions;
    final districts = selectedDivision != null
        ? locRepo.getDistrictsForDivision(selectedDivision!.id)
        : <LocationDistrict>[];
    final upazilas = selectedDistrict != null
        ? locRepo.getUpazilasForDistrict(selectedDistrict!.id)
        : <LocationUpazilaThana>[];
    final unionWards = selectedUpazila != null
        ? locRepo.getUnionsAndWardsForUpazila(selectedUpazila!.id)
        : <LocationUnionWard>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.tune_rounded, size: 18, color: AppColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                context.tr(
                  'শনাক্তকৃত তথ্য (সার্চের আগে যাচাই ও এডিট করুন):',
                  'Detected Filters (Review & Edit before searching):',
                ),
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // 1. Property Type (Category)
        DropdownButtonFormField<PropertyIntent?>(
          isExpanded: true,
          value: selectedIntent,
          decoration: _boxDecoration(label: context.tr('প্রপার্টির ধরন', 'Property Category')),
          items: [
            DropdownMenuItem<PropertyIntent?>(
              value: null,
              child: Text(context.tr('যেকোনো ধরন', 'All Categories')),
            ),
            ...PropertyIntent.values.map(
              (intent) => DropdownMenuItem<PropertyIntent?>(
                value: intent,
                child: Text(intent.displayName(isEn), overflow: TextOverflow.ellipsis),
              ),
            ),
          ],
          onChanged: onIntentChanged,
        ),
        const SizedBox(height: 12),

        // 2. Division Dropdown
        DropdownButtonFormField<LocationDivision?>(
          isExpanded: true,
          value: divisions.contains(selectedDivision) ? selectedDivision : null,
          decoration: _boxDecoration(
            label: context.tr('বিভাগ', 'Division'),
            prefixIcon: const Icon(Icons.map_outlined, size: 19),
          ),
          items: [
            DropdownMenuItem<LocationDivision?>(
              value: null,
              child: Text(context.tr('যেকোনো বিভাগ', 'Any Division')),
            ),
            ...divisions.map(
              (d) => DropdownMenuItem<LocationDivision?>(
                value: d,
                child: Text(isEn ? d.nameEn : '${d.nameBn} (${d.nameEn})', overflow: TextOverflow.ellipsis),
              ),
            ),
          ],
          onChanged: onDivisionChanged,
        ),
        const SizedBox(height: 12),

        // 3. District Dropdown (enabled once Division is selected)
        DropdownButtonFormField<LocationDistrict?>(
          isExpanded: true,
          value: districts.contains(selectedDistrict) ? selectedDistrict : null,
          decoration: _boxDecoration(
            label: context.tr('জেলা / মহানগর', 'District / City'),
            prefixIcon: const Icon(Icons.location_city_outlined, size: 19),
          ),
          items: [
            DropdownMenuItem<LocationDistrict?>(
              value: null,
              child: Text(
                selectedDivision == null
                    ? context.tr('আগে বিভাগ নির্বাচন করুন', 'Select Division first')
                    : context.tr('যেকোনো জেলা', 'Any District'),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            ...districts.map(
              (dist) => DropdownMenuItem<LocationDistrict?>(
                value: dist,
                child: Text(
                  isEn ? dist.nameEn : '${dist.nameBn} (${dist.nameEn})',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
          onChanged: selectedDivision == null ? null : onDistrictChanged,
        ),
        const SizedBox(height: 12),

        // 4. Upazila / Thana Dropdown
        DropdownButtonFormField<LocationUpazilaThana?>(
          isExpanded: true,
          value: upazilas.contains(selectedUpazila) ? selectedUpazila : null,
          decoration: _boxDecoration(
            label: context.tr('উপজেলা / থানা', 'Upazila / Thana'),
            prefixIcon: const Icon(Icons.account_balance_outlined, size: 19),
          ),
          items: [
            DropdownMenuItem<LocationUpazilaThana?>(
              value: null,
              child: Text(
                selectedDistrict == null
                    ? context.tr('আগে জেলা নির্বাচন করুন', 'Select District first')
                    : context.tr('যেকোনো উপজেলা / থানা', 'Any Upazila / Thana'),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            ...upazilas.map(
              (u) => DropdownMenuItem<LocationUpazilaThana?>(
                value: u,
                child: Text(isEn ? u.nameEn : '${u.nameBn} (${u.nameEn})', overflow: TextOverflow.ellipsis),
              ),
            ),
          ],
          onChanged: selectedDistrict == null ? null : onUpazilaChanged,
        ),
        const SizedBox(height: 12),

        // 5. Union / Ward Dropdown (shown when Upazila is selected)
        if (selectedUpazila != null) ...[
          DropdownButtonFormField<LocationUnionWard?>(
            isExpanded: true,
            value: unionWards.contains(selectedUnionWard) ? selectedUnionWard : null,
            decoration: _boxDecoration(
              label: context.tr('ইউনিয়ন / ওয়ার্ড', 'Union / Ward'),
              prefixIcon: const Icon(Icons.holiday_village_outlined, size: 19),
            ),
            items: [
              DropdownMenuItem<LocationUnionWard?>(
                value: null,
                child: Text(context.tr('যেকোনো ইউনিয়ন / ওয়ার্ড', 'Any Union / Ward')),
              ),
              ...unionWards.map(
                (uw) => DropdownMenuItem<LocationUnionWard?>(
                  value: uw,
                  child: Text(
                    isEn
                        ? '${uw.nameEn} (${uw.type == LocalityType.union ? "Union" : "Ward"})'
                        : '${uw.nameBn} (${uw.type == LocalityType.union ? "ইউনিয়ন" : "ওয়ার্ড"})',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
            onChanged: onUnionWardChanged,
          ),
          const SizedBox(height: 12),
        ],

        // 6. Real-Time Live Autocomplete Area / Locality / Moholla Input
        AreaAutocompleteField(
          controller: customAreaController,
          label: context.tr('এলাকা / মহল্লা / রাস্তার নাম (সাজেশনসহ)', 'Area / Neighborhood / Road'),
          hint: context.tr(
            'এক অক্ষর লিখুন বা তালিকা থেকে বেছে নিন (যেমন: কোর্ট স্টেশন, সাহেব বাজার)',
            'Type a letter or pick from suggestions',
          ),
          districtId: selectedDistrict?.id,
          upazilaId: selectedUpazila?.id,
          unionWardId: selectedUnionWard?.id,
          onAreaSelected: (areaName) {
            onCanonicalAreaChanged(areaName);
          },
        ),
        const SizedBox(height: 12),

        // 8. Budget Row (Min & Max BDT)
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: minBudgetController,
                keyboardType: TextInputType.number,
                decoration: _boxDecoration(
                  label: context.tr('সর্বনিম্ন ভাড়া (৳)', 'Min Budget (৳)'),
                  prefixText: '৳ ',
                  hint: '5000',
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextFormField(
                controller: maxBudgetController,
                keyboardType: TextInputType.number,
                decoration: _boxDecoration(
                  label: context.tr('সর্বোচ্চ ভাড়া (৳)', 'Max Budget (৳)'),
                  prefixText: '৳ ',
                  hint: '20000',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // 9. Bedrooms & Bathrooms Dropdowns
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<int?>(
                isExpanded: true,
                value: selectedBedrooms,
                decoration: _boxDecoration(label: 'বেডরুম (Rooms)'),
                items: const [
                  DropdownMenuItem<int?>(value: null, child: Text('যেকোনো')),
                  DropdownMenuItem<int?>(value: 1, child: Text('১+ টি')),
                  DropdownMenuItem<int?>(value: 2, child: Text('২+ টি')),
                  DropdownMenuItem<int?>(value: 3, child: Text('৩+ টি')),
                  DropdownMenuItem<int?>(value: 4, child: Text('৪+ টি')),
                  DropdownMenuItem<int?>(value: 5, child: Text('৫+ টি')),
                ],
                onChanged: onBedroomsChanged,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<int?>(
                isExpanded: true,
                value: selectedBathrooms,
                decoration: _boxDecoration(label: 'বাথরুম (Baths)'),
                items: const [
                  DropdownMenuItem<int?>(value: null, child: Text('যেকোনো')),
                  DropdownMenuItem<int?>(value: 1, child: Text('১+ টি')),
                  DropdownMenuItem<int?>(value: 2, child: Text('২+ টি')),
                  DropdownMenuItem<int?>(value: 3, child: Text('৩+ টি')),
                  DropdownMenuItem<int?>(value: 4, child: Text('৪+ টি')),
                ],
                onChanged: onBathroomsChanged,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // 10. Amenities Multi-Select Chips
        const Text(
          'সুযোগ-সুবিধা (Amenities):',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: allAmenities.map((amenity) {
            final isSelected = selectedAmenities.contains(amenity);
            return FilterChip(
              label: Text(amenity, style: const TextStyle(fontSize: 11.5)),
              selected: isSelected,
              selectedColor: AppColors.primaryLight,
              checkmarkColor: AppColors.primary,
              onSelected: (_) => onAmenityToggled(amenity),
            );
          }).toList(),
        ),
      ],
    );
  }
}
