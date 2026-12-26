import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../app/route_names.dart';
import '../../../core/constants/property_enums.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/ai_config_service.dart';
import '../../../core/speech/voice_location_resolver.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_labeled_field.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/area_autocomplete_field.dart';
import '../../../core/widgets/voice_input_sheet.dart';
import '../../../data/models/location_models.dart';
import '../../../data/repositories/location_repository.dart';
import '../../../data/repositories/property_repository.dart';
import '../../feed/presentation/widgets/landmark_quick_search_bar.dart';

class SearchWizardScreen extends StatefulWidget {
  const SearchWizardScreen({super.key});

  @override
  State<SearchWizardScreen> createState() => _SearchWizardScreenState();
}

class _SearchWizardScreenState extends State<SearchWizardScreen> {
  int _currentStep = 0; // 0: Intent, 1: Location, 2: Budget, 3: Specs & Amenities

  // Step 1: Intent
  PropertyIntent? _selectedIntent = PropertyIntent.flatRent;

  // Step 2: Location
  LocationDivision? _selectedDivision;
  LocationDistrict? _selectedDistrict;
  LocationUpazilaThana? _selectedUpazila;
  LocationUnionWard? _selectedUnionWard;
  String? _selectedAreaName;
  final TextEditingController _customAreaController = TextEditingController();

  // Step 3: Budget
  final TextEditingController _minBudgetController = TextEditingController();
  final TextEditingController _maxBudgetController = TextEditingController();

  // Step 4: Specs
  int? _selectedBedrooms;
  int? _selectedBathrooms;
  int? _selectedFloor;
  final Set<String> _selectedAmenities = {};

  final List<String> _amenities = [
    'লিফট (Lift)',
    'জেনারেটর (Generator)',
    'গ্যাস লাইন (Gas)',
    'গাড়ি পার্কিং (Car Parking)',
    'সিসিটিভি ও সিকিউরিটি',
    'বারান্দা (Balcony)',
  ];

  int _computeLiveMatches(PropertyRepository repo) {
    final filter = PropertySearchFilter(
      intent: _selectedIntent,
      division: _selectedDivision?.nameBn,
      district: _selectedDistrict?.nameBn,
      upazilaThana: _selectedUpazila?.nameBn,
      unionWard: _selectedUnionWard?.nameBn,
      area: _selectedAreaName ??
          (_customAreaController.text.trim().isNotEmpty
              ? _customAreaController.text.trim()
              : null),
      minPrice: double.tryParse(_minBudgetController.text.trim()),
      maxPrice: double.tryParse(_maxBudgetController.text.trim()),
      minBedrooms: _selectedBedrooms,
      minBathrooms: _selectedBathrooms,
      floorNumber: _selectedFloor,
      requiredAmenities: _selectedAmenities.isNotEmpty ? _selectedAmenities.toList() : null,
    );
    return repo.searchListings(filter).length;
  }

  void _finishSearch() {
    final area = _selectedAreaName ??
        (_customAreaController.text.trim().isNotEmpty
            ? _customAreaController.text.trim()
            : null);

    // Auto-save newly entered/spoken area immediately for future live suggestions
    if (area != null && area.isNotEmpty) {
      context.read<LocationRepository>().learnAndSaveArea(
        areaName: area,
        districtId: _selectedDistrict?.id,
        upazilaThanaId: _selectedUpazila?.id,
        unionWardId: _selectedUnionWard?.id,
      );
    }

    // If custom area was entered, optionally propose it to location repo
    if (area != null && _selectedDivision != null && _selectedDistrict != null && _selectedUpazila != null) {
      context.read<LocationRepository>().proposeNewArea(
        typedAreaName: area,
        division: _selectedDivision!.nameBn,
        district: _selectedDistrict!.nameBn,
        upazilaThana: _selectedUpazila!.nameBn,
        submittedByUserId: 'anonymous_searcher',
      );
    }

    final queryParams = <String, String>{};
    if (_selectedIntent != null) queryParams['intent'] = _selectedIntent!.name;
    if (_selectedDivision != null) queryParams['division'] = _selectedDivision!.nameBn;
    if (_selectedDistrict != null) queryParams['district'] = _selectedDistrict!.nameBn;
    if (_selectedUpazila != null) queryParams['upazila'] = _selectedUpazila!.nameBn;
    if (_selectedUnionWard != null) queryParams['unionWard'] = _selectedUnionWard!.nameBn;
    if (area != null) queryParams['area'] = area;
    if (_minBudgetController.text.isNotEmpty) queryParams['minPrice'] = _minBudgetController.text;
    if (_maxBudgetController.text.isNotEmpty) queryParams['maxPrice'] = _maxBudgetController.text;
    if (_selectedBedrooms != null) queryParams['bedrooms'] = _selectedBedrooms.toString();
    if (_selectedBathrooms != null) queryParams['bathrooms'] = _selectedBathrooms.toString();
    if (_selectedFloor != null) queryParams['floor'] = _selectedFloor.toString();
    if (_selectedAmenities.isNotEmpty) {
      queryParams['amenities'] = _selectedAmenities.join(',');
    }

    final uri = Uri(path: RouteNames.searchResults, queryParameters: queryParams);
    context.push(uri.toString());
  }

  @override
  void dispose() {
    _customAreaController.dispose();
    _minBudgetController.dispose();
    _maxBudgetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locationRepo = context.watch<LocationRepository>();
    final propertyRepo = context.watch<PropertyRepository>();
    final matchCount = _computeLiveMatches(propertyRepo);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('স্মার্ট সার্চ উইজার্ড', 'Smart Search Wizard')),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(
          children: [
            // Step Progress Indicator
            LinearProgressIndicator(
              value: (_currentStep + 1) / 4,
              backgroundColor: AppColors.border,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
              child: Row(
                children: [
                  Text(
                    context.tr('ধাপ ${_currentStep + 1} / ৪', 'Step ${_currentStep + 1} / 4'),
                    style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                      if (context.watch<AiConfigService>().isVoiceEnabled) ...[
                        ActionChip(
                          avatar: const Icon(Icons.mic_rounded, size: 15, color: AppColors.accent),
                          label: Text(
                            context.tr('ভয়েস সার্চ', 'Voice Search'),
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                          backgroundColor: AppColors.accentLight,
                          side: BorderSide.none,
                          onPressed: () async {
                            final extracted = await VoiceInputSheet.dictateSearch(context);
                            if (extracted == null || !mounted) return;
                            final resolved = VoiceLocationResolver.resolve(
                              repo: locationRepo,
                              divisionText: extracted.division,
                              districtText: extracted.district,
                              upazilaText: extracted.upazilaThana,
                              unionWardText: extracted.unionWard,
                              areaText: extracted.area,
                            );
                            setState(() {
                              if (extracted.intent != null) _selectedIntent = extracted.intent;
                              _selectedDivision = resolved.division;
                              _selectedDistrict = resolved.district;
                              _selectedUpazila = resolved.upazila;
                              _selectedUnionWard = resolved.unionWard;
                              _selectedAreaName = resolved.canonicalAreaName;
                              _customAreaController.text = resolved.customAreaText ?? '';
                              if (extracted.minPrice != null) {
                                _minBudgetController.text = extracted.minPrice!.toInt().toString();
                              }
                              if (extracted.maxPrice != null) {
                                _maxBudgetController.text = extracted.maxPrice!.toInt().toString();
                              }
                              _selectedBedrooms = extracted.minBedrooms;
                              _selectedBathrooms = extracted.minBathrooms;
                              _selectedAmenities
                                ..clear()
                                ..addAll(extracted.amenities);
                            });
                            _finishSearch();
                          },
                        ),
                        const SizedBox(width: 8),
                      ],
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          context.tr(
                            'বর্তমান মিল: $matchCount টি প্রপার্টি',
                            'Matches: $matchCount properties',
                          ),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // Quick Popular Areas & Universities strip (moved here from Home)
            const Padding(
              padding: EdgeInsets.only(top: 8, bottom: 4),
              child: LandmarkQuickSearchBar(),
            ),
            const Divider(height: 1),

            // Step Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: _buildCurrentStepView(locationRepo),
              ),
            ),

            // Navigation Controls (hidden while keyboard is open so suggestions have full space)
            if (MediaQuery.of(context).viewInsets.bottom == 0)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.cardBg,
                  border: Border(top: BorderSide(color: context.borderCol)),
                ),
                child: Row(
                  children: [
                    if (_currentStep > 0) ...[
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: AppButton(
                            label: context.tr('পূর্ববর্তী', 'Back'),
                            isOutlined: true,
                            onPressed: () => setState(() => _currentStep--),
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
                          label: _currentStep == 3
                              ? context.tr('সার্চ ফলাফল দেখুন ($matchCount)', 'View Results ($matchCount)')
                              : context.tr('পরবর্তী ধাপ', 'Next Step'),
                          onPressed: () {
                            if (_currentStep < 3) {
                              setState(() => _currentStep++);
                            } else {
                              _finishSearch();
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
        ),
      ),
    );
  }

  Widget _buildCurrentStepView(LocationRepository locRepo) {
    switch (_currentStep) {
      case 0:
        return _buildIntentStep();
      case 1:
        return _buildLocationStep(locRepo);
      case 2:
        return _buildBudgetStep();
      case 3:
        return _buildSpecsStep();
      default:
        return const SizedBox.shrink();
    }
  }

  // STEP 1: What are you looking for?
  Widget _buildIntentStep() {
    final intents = [
      PropertyIntent.flatRent,
      PropertyIntent.houseRent,
      PropertyIntent.messSeat,
      PropertyIntent.sublet,
      PropertyIntent.roomRent,
      PropertyIntent.flatSale,
      PropertyIntent.houseSale,
      PropertyIntent.landSale,
      PropertyIntent.officeRent,
      PropertyIntent.shopRent,
    ];

    final isEn = context.isEnglish;
    return ListView(
      children: [
        Text(context.tr('আপনি কী খুঁজতে চাচ্ছেন?', 'What are you looking for?'), style: AppTextStyles.headingMedium),
        const SizedBox(height: 8),
        Text(context.tr('আপনার প্রয়োজনীয় প্রপার্টির ধরন নির্বাচন করুন:', 'Select the property type you need:'), style: AppTextStyles.bodyMedium),
        const SizedBox(height: 20),
        ...intents.map((intent) {
          final isSel = _selectedIntent == intent;
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: isSel ? Theme.of(context).colorScheme.primary : context.borderCol,
                  width: isSel ? 2 : 1,
                ),
              ),
              tileColor: isSel ? context.primaryTint : context.cardBg,
              leading: Icon(
                intent.isRental ? Icons.key_rounded : Icons.real_estate_agent_rounded,
                color: isSel ? Theme.of(context).colorScheme.primary : context.textSecondary,
              ),
              title: Text(
                intent.displayName(isEn),
                style: TextStyle(
                  fontWeight: isSel ? FontWeight.bold : FontWeight.w500,
                  color: isSel ? Theme.of(context).colorScheme.primary : context.textPrimary,
                ),
              ),
              subtitle: Text(
                intent.shortDefinition(isEn),
                style: AppTextStyles.bodySmall.copyWith(fontSize: 11.5),
              ),
              trailing: isSel
                  ? const Icon(Icons.check_circle_rounded, color: AppColors.primary)
                  : null,
              onTap: () => setState(() => _selectedIntent = intent),
            ),
          );
        }),
      ],
    );
  }

  // STEP 2: Administrative Location Hierarchy
  Widget _buildLocationStep(LocationRepository locRepo) {
    final districts = _selectedDivision != null
        ? locRepo.getDistrictsForDivision(_selectedDivision!.id)
        : <LocationDistrict>[];

    final upazilas = _selectedDistrict != null
        ? locRepo.getUpazilasForDistrict(_selectedDistrict!.id)
        : <LocationUpazilaThana>[];

    final unionWards = _selectedUpazila != null
        ? locRepo.getUnionsAndWardsForUpazila(_selectedUpazila!.id)
        : <LocationUnionWard>[];

    return ListView(
      children: [
        Text(context.tr('কোথায় বাসা বা প্রপার্টি খুঁজছেন?', 'Where are you looking?'), style: AppTextStyles.headingMedium),
        const SizedBox(height: 8),
        Text(
          context.tr(
            'বাংলাদেশ প্রশাসনিক তথ্য অনুযায়ী বিভাগ, জেলা এবং থানা সিলেক্ট করুন:',
            'Select division, district/city, and thana/upazila:',
          ),
          style: AppTextStyles.bodyMedium,
        ),
        const SizedBox(height: 20),

        // 1. Division
        AppLabeledField(
          label: context.tr('বিভাগ', 'Division'),
          child: DropdownButtonFormField<LocationDivision>(
            isExpanded: true,
            value: _selectedDivision,
            decoration: AppLabeledField.decoration(hint: context.tr('বিভাগ নির্বাচন করুন', 'Select Division')),
            items: locRepo.divisions.map((div) {
              return DropdownMenuItem(
                value: div,
                child: Text(context.isEnglish ? div.nameEn : '${div.nameBn} (${div.nameEn})'),
              );
            }).toList(),
            onChanged: (div) {
              setState(() {
                _selectedDivision = div;
                _selectedDistrict = null;
                _selectedUpazila = null;
                _selectedUnionWard = null;
                _selectedAreaName = null;
              });
            },
          ),
        ),
        const SizedBox(height: 16),

        // 2. District
        if (_selectedDivision != null) ...[
          AppLabeledField(
            label: context.tr('জেলা / মহানগর (সিটি)', 'District / City'),
            child: DropdownButtonFormField<LocationDistrict>(
              isExpanded: true,
              value: districts.contains(_selectedDistrict) ? _selectedDistrict : null,
              decoration: AppLabeledField.decoration(hint: context.tr('জেলা / মহানগর নির্বাচন করুন', 'Select District / City')),
              items: districts.map((dist) {
                return DropdownMenuItem(
                  value: dist,
                  child: Text(context.isEnglish ? dist.nameEn : '${dist.nameBn} (${dist.nameEn})'),
                );
              }).toList(),
              onChanged: (dist) {
                setState(() {
                  _selectedDistrict = dist;
                  _selectedUpazila = null;
                  _selectedUnionWard = null;
                  _selectedAreaName = null;
                });
              },
            ),
          ),
          const SizedBox(height: 16),
        ],

        // 3. Upazila / Thana
        if (_selectedDistrict != null) ...[
          AppLabeledField(
            label: context.tr('উপজেলা / থানা', 'Upazila / Thana'),
            child: DropdownButtonFormField<LocationUpazilaThana>(
              isExpanded: true,
              value: upazilas.contains(_selectedUpazila) ? _selectedUpazila : null,
              decoration: AppLabeledField.decoration(hint: context.tr('থানা / উপজেলা নির্বাচন করুন', 'Select Thana / Upazila')),
              items: upazilas.map((u) {
                return DropdownMenuItem(
                  value: u,
                  child: Text(context.isEnglish ? u.nameEn : '${u.nameBn} (${u.nameEn})'),
                );
              }).toList(),
              onChanged: (u) {
                setState(() {
                  _selectedUpazila = u;
                  _selectedUnionWard = null;
                  _selectedAreaName = null;
                });
              },
            ),
          ),
          const SizedBox(height: 16),
        ],

        // 4. Union / Ward
        if (_selectedUpazila != null) ...[
          AppLabeledField(
            label: context.tr('ইউনিয়ন / ওয়ার্ড', 'Union / Ward'),
            child: DropdownButtonFormField<LocationUnionWard>(
              isExpanded: true,
              value: unionWards.contains(_selectedUnionWard) ? _selectedUnionWard : null,
              decoration: AppLabeledField.decoration(hint: context.tr('ইউনিয়ন / ওয়ার্ড নির্বাচন করুন', 'Select Union / Ward')),
              items: unionWards.map((uw) {
                return DropdownMenuItem(
                  value: uw,
                  child: Text(
                    context.isEnglish
                        ? '${uw.nameEn} (${uw.type == LocalityType.union ? "Union" : "Ward"})'
                        : '${uw.nameBn} (${uw.type == LocalityType.union ? "ইউনিয়ন" : "ওয়ার্ড"})',
                  ),
                );
              }).toList(),
              onChanged: (uw) {
                setState(() {
                  _selectedUnionWard = uw;
                });
              },
            ),
          ),
          const SizedBox(height: 16),
        ],

        // 5. Real-Time Area / Locality Autocomplete (after Ward/Upazila)
        if (_selectedUpazila != null) ...[
          AreaAutocompleteField(
            controller: _customAreaController,
            label: context.tr('এলাকা / মহল্লা / রাস্তার নাম (সাজেশনসহ)', 'Area / Neighborhood / Road (with suggestions)'),
            hint: context.tr('এক অক্ষর লিখুন বা তালিকা থেকে বেছে নিন', 'Type a letter or choose from suggestions'),
            helperText: context.tr('নতুন এলাকা বললে বা লিখলে তা স্বয়ংক্রিয়ভাবে সংরক্ষিত হবে।', 'Newly typed or spoken areas are saved automatically.'),
            districtId: _selectedDistrict?.id,
            upazilaId: _selectedUpazila?.id,
            unionWardId: _selectedUnionWard?.id,
            onAreaSelected: (val) => setState(() => _selectedAreaName = val),
            onVoicePressed: context.watch<AiConfigService>().isVoiceEnabled
                ? () async {
                    final text = await VoiceInputSheet.dictateText(
                      context,
                      title: 'এলাকা বা রাস্তার নাম বলুন',
                      exampleHint: 'নির্দিষ্ট রাস্তা, সেক্টর, ব্লক বা মহল্লার নাম বলুন',
                      fieldHint: 'Area, road, or neighborhood name in Bangladesh',
                      samplePhrases: const [
                        'কোর্ট স্টেশন, রাজশাহী',
                        'রোড ১২, ধানমন্ডি',
                        'সেক্টর ৭, উত্তরা',
                      ],
                    );
                    if (text != null && text.isNotEmpty && mounted) {
                      setState(() {
                        _customAreaController.text = text;
                        _selectedAreaName = text;
                      });
                      context.read<LocationRepository>().learnAndSaveArea(
                        areaName: text,
                        districtId: _selectedDistrict?.id,
                        upazilaThanaId: _selectedUpazila?.id,
                        unionWardId: _selectedUnionWard?.id,
                      );
                    }
                  }
                : null,
          ),
        ],
      ],
    );
  }

  // STEP 3: Budget
  Widget _buildBudgetStep() {
    return ListView(
      children: [
        Text(context.tr('আপনার বাজেট কত?', 'What is your budget?'), style: AppTextStyles.headingMedium),
        const SizedBox(height: 8),
        Text(
          _selectedIntent?.isRental == true
              ? context.tr('প্রতি মাসের নূন্যতম ও সর্বোচ্চ ভাড়ার পরিমাণ (টাকায়):', 'Minimum and maximum monthly rent (BDT):')
              : context.tr('নূন্যতম ও সর্বোচ্চ মোট ক্রয় মূল্য (টাকায়):', 'Minimum and maximum purchase price (BDT):'),
          style: AppTextStyles.bodyMedium,
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: AppTextField(
                controller: _minBudgetController,
                label: context.tr('নূন্যতম বাজেট (৳)', 'Min Budget (৳)'),
                hint: context.tr('যেমন: ৮০০০', 'e.g. 8000'),
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: AppTextField(
                controller: _maxBudgetController,
                label: context.tr('সর্বোচ্চ বাজেট (৳)', 'Max Budget (৳)'),
                hint: context.tr('যেমন: ২৫০০০', 'e.g. 25000'),
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text(context.tr('জনপ্রিয় রেঞ্জ:', 'Popular Ranges:'), style: AppTextStyles.headingSmall),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _budgetPresetChip(context.tr('৳ ৫,০০০ - ৳ ১০,০০০', '৳ 5,000 - ৳ 10,000'), 5000, 10000),
            _budgetPresetChip(context.tr('৳ ১০,০০০ - ৳ ২০,০০০', '৳ 10,000 - ৳ 20,000'), 10000, 20000),
            _budgetPresetChip(context.tr('৳ ২০,০০০ - ৳ ৩৫,০০০', '৳ 20,000 - ৳ 35,000'), 20000, 35000),
            _budgetPresetChip(context.tr('৳ ৩৫,০০০ - ৳ ৬০,০০০', '৳ 35,000 - ৳ 60,000'), 35000, 60000),
          ],
        ),
      ],
    );
  }

  Widget _budgetPresetChip(String label, int min, int max) {
    return ActionChip(
      label: Text(label),
      onPressed: () {
        setState(() {
          _minBudgetController.text = min.toString();
          _maxBudgetController.text = max.toString();
        });
      },
    );
  }

  // STEP 4: Dynamic Specs (Bedrooms, Bathrooms, Amenities)
  Widget _buildSpecsStep() {
    return ListView(
      children: [
        Text(context.tr('প্রপার্টির বিবরণ ও সুযোগ-সুবিধা', 'Property Specs & Amenities'), style: AppTextStyles.headingMedium),
        const SizedBox(height: 8),
        Text(context.tr('আপনার প্রয়োজনীয় বেডরুম ও সুবিধা সিলেক্ট করুন:', 'Select preferred bedrooms, floor & amenities:'), style: AppTextStyles.bodyMedium),
        const SizedBox(height: 20),

        // Bedrooms
        Text(context.tr('বেডরুমের সংখ্যা:', 'Bedrooms:'), style: AppTextStyles.headingSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [1, 2, 3, 4, 5].map((b) {
            final isSel = _selectedBedrooms == b;
            return ChoiceChip(
              label: Text(context.tr('$b বেড', '$b Bed')),
              selected: isSel,
              selectedColor: AppColors.primary,
              labelStyle: TextStyle(
                color: isSel ? Colors.white : context.textPrimary,
                fontWeight: FontWeight.bold,
              ),
              onSelected: (sel) {
                setState(() => _selectedBedrooms = sel ? b : null);
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 20),

        // Bathrooms
        Text(context.tr('বাথরুমের সংখ্যা:', 'Bathrooms:'), style: AppTextStyles.headingSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [1, 2, 3, 4].map((b) {
            final isSel = _selectedBathrooms == b;
            return ChoiceChip(
              label: Text(context.tr('$b বাথ', '$b Bath')),
              selected: isSel,
              selectedColor: AppColors.primary,
              labelStyle: TextStyle(
                color: isSel ? Colors.white : context.textPrimary,
                fontWeight: FontWeight.bold,
              ),
              onSelected: (sel) {
                setState(() => _selectedBathrooms = sel ? b : null);
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 20),

        // Preferred Floor
        Text(context.tr('পছন্দের তলা:', 'Preferred Floor:'), style: AppTextStyles.headingSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10].map((fl) {
            final isSel = _selectedFloor == fl;
            return ChoiceChip(
              label: Text(fl == 0 ? context.tr('নিচতলা', 'Ground') : context.tr('$fl তলা', 'Floor $fl')),
              selected: isSel,
              selectedColor: AppColors.primary,
              labelStyle: TextStyle(
                color: isSel ? Colors.white : context.textPrimary,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
              onSelected: (sel) {
                setState(() => _selectedFloor = sel ? fl : null);
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 24),

        // Amenities
        Text(context.tr('প্রয়োজনীয় সুবিধাসমূহ:', 'Required Amenities:'), style: AppTextStyles.headingSmall),
        const SizedBox(height: 8),
        ..._amenities.map((amenity) {
          final isChecked = _selectedAmenities.contains(amenity);
          return CheckboxListTile(
            title: Text(amenity, style: AppTextStyles.bodyMedium),
            value: isChecked,
            activeColor: AppColors.primary,
            dense: true,
            contentPadding: EdgeInsets.zero,
            onChanged: (val) {
              setState(() {
                if (val == true) {
                  _selectedAmenities.add(amenity);
                } else {
                  _selectedAmenities.remove(amenity);
                }
              });
            },
          );
        }),
      ],
    );
  }
}

