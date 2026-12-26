import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/ai_config_service.dart';
import '../../../core/services/gemini_voice_service.dart';
import '../../../core/services/maps_link_helper.dart';
import '../../../core/speech/voice_location_resolver.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/precise_location_picker_sheet.dart';
import '../../../core/widgets/voice_input_sheet.dart';
import '../../../data/models/building_model.dart';
import '../../../data/models/location_models.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/location_repository.dart';
import '../../../data/repositories/property_repository.dart';

/// Full-screen Building / House / Mess / Hostel Setup Screen.
/// Supports:
/// - 7 distinct building types (Flat, House, Boys Mess, Girls Mess, Boys Hostel, Girls Hostel, Commercial)
/// - 1-tap Gemini Voice Setup filling building info + every floor's flats/rooms automatically
/// - Floor-by-floor & Flat/Room-by-Room unit builder (bedrooms, washrooms, balconies, seats, rent)
/// - "Copy floor units to next floor" 1-tap shortcut for multi-story buildings
class BuildingSetupScreen extends StatefulWidget {
  const BuildingSetupScreen({super.key});

  /// Generates multiple identical units in one shot:
  /// - For Flats/Houses: multiplies comma-separated unit codes (e.g. "A, B")
  ///   across all selected floors (e.g. [2, 3, 4, 5] -> ফ্ল্যাট 2-A, 2-B, 3-A, ...).
  /// - For Mess/Hostel: supports comma-separated room numbers (e.g. "101, 102, 203, 301"),
  ///   automatically inferring floor from 3-digit room numbers when multiple floors aren't picked,
  ///   or multiplying across selected floors!
  static List<BuildingUnitTemplate> generateBatchUnits({
    required bool isMessOrHostel,
    required List<int> selectedFloors,
    required String rawLabelsInput,
    required int bedrooms,
    required int bathrooms,
    required int balconies,
    required double areaSqFt,
    int? seatCount,
    double? defaultRent,
  }) {
    final floors = selectedFloors.isEmpty ? [1] : (List<int>.from(selectedFloors)..sort());
    final tokens = rawLabelsInput
        .split(RegExp(r'[,،\n]+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final result = <BuildingUnitTemplate>[];

    if (isMessOrHostel) {
      if (tokens.isEmpty) {
        for (final fl in floors) {
          result.add(
            BuildingUnitTemplate(
              id: const Uuid().v4(),
              floorNumber: fl,
              unitLabel: 'রুম ${fl}01',
              bedrooms: 0,
              bathrooms: bathrooms,
              balconies: balconies,
              areaSqFt: 0,
              seatCount: seatCount ?? 2,
              defaultRent: defaultRent,
            ),
          );
        }
        return result;
      }

      // If user typed explicit room numbers like "101, 102, 203, 301"
      if (tokens.length > 1 && floors.length == 1) {
        for (final rawRoom in tokens) {
          final asciiDigits = _normalizeBnDigits(rawRoom);
          int inferredFloor = floors.first;
          if (asciiDigits.length == 3) {
            inferredFloor = int.tryParse(asciiDigits[0]) ?? floors.first;
          }
          final label = rawRoom.contains('রুম') ? rawRoom : 'রুম $rawRoom';
          result.add(
            BuildingUnitTemplate(
              id: const Uuid().v4(),
              floorNumber: inferredFloor,
              unitLabel: label,
              bedrooms: 0,
              bathrooms: bathrooms,
              balconies: balconies,
              areaSqFt: 0,
              seatCount: seatCount ?? 2,
              defaultRent: defaultRent,
            ),
          );
        }
        return result;
      }

      for (final fl in floors) {
        for (final token in tokens) {
          final label = token.contains('রুম') ? token : 'রুম $token';
          result.add(
            BuildingUnitTemplate(
              id: const Uuid().v4(),
              floorNumber: fl,
              unitLabel: label,
              bedrooms: 0,
              bathrooms: bathrooms,
              balconies: balconies,
              areaSqFt: 0,
              seatCount: seatCount ?? 2,
              defaultRent: defaultRent,
            ),
          );
        }
      }
      return result;
    }

    // Flat / House mode
    final unitCodes = tokens.isEmpty ? ['A'] : tokens;
    for (final fl in floors) {
      for (final code in unitCodes) {
        final alreadyPrefixed = code.contains('ফ্ল্যাট') || code.contains('ইউনিট');
        final label = alreadyPrefixed
            ? code
            : (floors.length > 1
                ? 'ফ্ল্যাট ${fl == 0 ? "G" : fl}-$code'
                : 'ফ্ল্যাট ${fl == 0 ? "G" : fl}-$code');
        result.add(
          BuildingUnitTemplate(
            id: const Uuid().v4(),
            floorNumber: fl,
            unitLabel: label,
            bedrooms: bedrooms,
            bathrooms: bathrooms,
            balconies: balconies,
            areaSqFt: areaSqFt,
            seatCount: null,
            defaultRent: defaultRent,
          ),
        );
      }
    }
    return result;
  }

  static String _normalizeBnDigits(String input) {
    const bn = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
    var out = input;
    for (var i = 0; i < bn.length; i++) {
      out = out.replaceAll(bn[i], i.toString());
    }
    return out.replaceAll(RegExp(r'[^0-9]'), '');
  }

  @override
  State<BuildingSetupScreen> createState() => _BuildingSetupScreenState();
}

class _BuildingSetupScreenState extends State<BuildingSetupScreen> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _areaCtrl = TextEditingController();
  final TextEditingController _addressCtrl = TextEditingController();
  final TextEditingController _mapsCtrl = TextEditingController();
  final TextEditingController _phoneCtrl = TextEditingController();

  String _buildingType = BuildingModel.buildingTypesBn.first;
  LocationDivision? _division;
  LocationDistrict? _district;
  LocationUpazilaThana? _upazila;
  int _totalFloors = 5;
  String _gasType = 'লাইন গ্যাস';
  final Set<String> _selectedAmenities = {'লিফট', 'গ্যাস লাইন', 'সিসিটিভি ও নিরাপত্তা'};
  final List<BuildingUnitTemplate> _units = [];

  bool _isVoiceExtracting = false;
  bool _isSaving = false;

  static const List<String> _allAmenities = [
    'লিফট',
    'জেনারেটর',
    'গ্যাস লাইন',
    'সিসিটিভি ও নিরাপত্তা',
    'গাড়ি/বাইক পার্কিং',
    'হাই-স্পিড WiFi',
    'বিশুদ্ধ ফিল্টার পানি',
    'খাবার রান্নার বুয়া',
  ];

  bool get _isMessOrHostel =>
      _buildingType.contains('মেস') || _buildingType.contains('হোস্টেল');

  @override
  void initState() {
    super.initState();
    final phone = context.read<AuthRepository>().currentUser?.phoneNumber;
    if (phone != null && phone.isNotEmpty) {
      _phoneCtrl.text = phone;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _areaCtrl.dispose();
    _addressCtrl.dispose();
    _mapsCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleVoiceFullBuildingSetup() async {
    final spoken = await VoiceInputSheet.dictateText(
      context,
      title: 'মুখে বলে পুরো ভবন ও ফ্ল্যাট সেটআপ করুন',
      exampleHint:
          'ভবনের নাম, ধরন, এলাকা, মোট তলা, কোন তলায় কয়টা ফ্ল্যাট (কয় রুম, কয় ওয়াশরুম, কয় বারান্দা), সুবিধা ও ফোন নম্বর বলুন',
      fieldHint: 'Full Bangladesh building, house, mess or hostel description with floors and flat specs',
      samplePhrases: const [
        'স্বপ্ননীড় ভবন, রাজশাহী সাহেব বাজারে ৬ তলা ফ্ল্যাট ভবন, ২য় তলায় ফ্ল্যাট ২-এ ৩ রুম ২ ওয়াশরুম ২ বারান্দা ১৫ হাজার টাকা, ফ্ল্যাট ২-বি ২ রুম ১ ওয়াশরুম ১ বারান্দা ১০ হাজার টাকা, লিফট ও লাইন গ্যাস আছে, নম্বর ০১৭১২৩৪৫৬৭৮',
        'আল-মদিনা ছাত্র মেস, রাজশাহী কাজলায় ৪ তলা ছাত্র মেস, ২য় তলায় রুম ২০১ ২ সিট ১ ওয়াশরুম ১ বারান্দা ৩৫০০ টাকা, ওয়াইফাই ও ফিল্টার পানি আছে, নম্বর ০১৮১১১২২২৩৩',
      ],
    );
    if (spoken == null || spoken.trim().isEmpty || !mounted) return;

    final aiConfig = context.read<AiConfigService>();
    final locRepo = context.read<LocationRepository>();

    setState(() => _isVoiceExtracting = true);
    try {
      final extracted = await GeminiVoiceService().extractBuildingSetupFromText(
        text: spoken,
        config: aiConfig,
      );
      if (!mounted) return;

      final resolvedLoc = VoiceLocationResolver.resolve(
        repo: locRepo,
        divisionText: extracted.division,
        districtText: extracted.district,
        upazilaText: extracted.upazilaThana,
        areaText: extracted.area,
      );

      setState(() {
        if (extracted.buildingName != null) _nameCtrl.text = extracted.buildingName!;
        if (extracted.buildingType != null &&
            BuildingModel.buildingTypesBn.contains(extracted.buildingType)) {
          _buildingType = extracted.buildingType!;
        }
        if (resolvedLoc.division != null) _division = resolvedLoc.division;
        if (resolvedLoc.district != null) _district = resolvedLoc.district;
        if (resolvedLoc.upazila != null) _upazila = resolvedLoc.upazila;
        if (extracted.area != null) _areaCtrl.text = extracted.area!;
        if (extracted.addressText != null) _addressCtrl.text = extracted.addressText!;
        if (extracted.totalFloors != null &&
            extracted.totalFloors! >= 1 &&
            extracted.totalFloors! <= 25) {
          _totalFloors = extracted.totalFloors!;
        }
        if (extracted.gasType != null &&
            const ['লাইন গ্যাস', 'সিলিন্ডার গ্যাস', 'নেই'].contains(extracted.gasType)) {
          _gasType = extracted.gasType!;
        }
        if (extracted.contactPhone != null) _phoneCtrl.text = extracted.contactPhone!;
        if (extracted.amenities.isNotEmpty) {
          _selectedAmenities.addAll(
            extracted.amenities.where((a) => _allAmenities.contains(a)),
          );
        }
        if (extracted.units.isNotEmpty) {
          _units.addAll(extracted.units);
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            extracted.units.isNotEmpty
                ? 'ভয়েস থেকে ভবনের তথ্য ও ${extracted.units.length}টি ফ্ল্যাট/রুম অটো পূরণ হয়েছে!'
                : 'ভয়েস থেকে ভবনের তথ্য অটো পূরণ হয়েছে! নিচে ফ্ল্যাট/রুম যাচাই করে সেভ করুন।',
          ),
          backgroundColor: AppColors.primary,
        ),
      );
    } finally {
      if (mounted) setState(() => _isVoiceExtracting = false);
    }
  }

  Widget _labeledField(String label, Widget field) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: AppColors.primaryDark,
            letterSpacing: 0.15,
          ),
        ),
        const SizedBox(height: 6),
        field,
      ],
    );
  }

  InputDecoration _cleanBoxDecoration({String? hint}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13.5),
      filled: true,
      fillColor: const Color(0xFFF1F5F9),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: Color(0xFFCBD5E1), width: 1.1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: Color(0xFFCBD5E1), width: 1.1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.8),
      ),
    );
  }

  void _openAddUnitDialog() {
    final selectedFloors = <int>{_totalFloors >= 2 ? 2 : 0};
    int bedrooms = _isMessOrHostel ? 1 : 2;
    int bathrooms = 1;
    int balconies = 1;
    int seatCount = 2;
    final labelCtrl = TextEditingController(
      text: _isMessOrHostel ? '201, 202, 203' : 'A, B',
    );
    final sqftCtrl = TextEditingController();
    final rentCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const Icon(Icons.meeting_room_outlined, color: AppColors.primary, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _isMessOrHostel
                      ? ctx.tr('মেস / হোস্টেলের একই রকম রুম যুক্ত করুন', 'Add Identical Mess / Hostel Rooms')
                      : ctx.tr('একই রকম ফ্ল্যাট / ইউনিট যুক্ত করুন', 'Add Identical Flats / Units'),
                  style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Multi-floor selector chips (e.g. pick 2, 3, 4, 5 at once!)
                _labeledField(
                  ctx.tr('কোন কোন তলায় একই রকম? (একাধিক সিলেক্ট করুন)', 'Which Floors Are Identical? (Select multiple)'),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      ...List.generate(_totalFloors + 1, (f) {
                        final isSel = selectedFloors.contains(f);
                        return FilterChip(
                          visualDensity: VisualDensity.compact,
                          selected: isSel,
                          selectedColor: AppColors.primary,
                          checkmarkColor: Colors.white,
                          label: Text(
                            f == 0
                                ? ctx.tr('নিচতলা', 'Ground')
                                : ctx.tr('$f তলা', 'Floor $f'),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: isSel ? Colors.white : AppColors.textPrimary,
                            ),
                          ),
                          onSelected: (v) => setDialogState(() {
                            if (v) {
                              selectedFloors.add(f);
                            } else if (selectedFloors.length > 1) {
                              selectedFloors.remove(f);
                            }
                          }),
                        );
                      }),
                      if (_totalFloors >= 3)
                        ActionChip(
                          visualDensity: VisualDensity.compact,
                          backgroundColor: AppColors.accentLight,
                          label: Text(
                            ctx.tr('মাঝের সব তলা', 'All Middle Floors'),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.accent,
                            ),
                          ),
                          onPressed: () => setDialogState(() {
                            selectedFloors
                              ..clear()
                              ..addAll(List.generate(_totalFloors - 1, (i) => i + 1));
                          }),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _labeledField(
                  _isMessOrHostel
                      ? ctx.tr('একই রকম রুম নম্বরগুলো (কমা দিয়ে একাধিক লিখুন)', 'Identical Room Numbers (comma-separated)')
                      : ctx.tr('ফ্ল্যাট কোড / নাম (কমা দিয়ে একাধিক, যেমন: A, B)', 'Flat Codes / Names (comma-separated, e.g. A, B)'),
                  TextField(
                    controller: labelCtrl,
                    decoration: _cleanBoxDecoration(
                      hint: _isMessOrHostel
                          ? ctx.tr('যেমন: 101, 102, 203, 301', 'e.g. 101, 102, 203, 301')
                          : ctx.tr('যেমন: A, B অথবা পূর্ব, পশ্চিম', 'e.g. A, B or East, West'),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (_isMessOrHostel)
                  _labeledField(
                    ctx.tr('কয় সিটের রুম', 'Seats per Room'),
                    DropdownButtonFormField<int>(
                      isExpanded: true,
                      value: seatCount,
                      decoration: _cleanBoxDecoration(),
                      items: [1, 2, 3, 4, 5, 6]
                          .map((s) => DropdownMenuItem(
                                value: s,
                                child: Text(ctx.tr('$s সিটের রুম', '$s-Seat Room')),
                              ))
                          .toList(),
                      onChanged: (v) => setDialogState(() => seatCount = v ?? 2),
                    ),
                  )
                else
                  _labeledField(
                    ctx.tr('বেডরুম (কয় রুম)', 'Bedrooms'),
                    DropdownButtonFormField<int>(
                      isExpanded: true,
                      value: bedrooms,
                      decoration: _cleanBoxDecoration(),
                      items: [1, 2, 3, 4, 5, 6]
                          .map((b) => DropdownMenuItem(
                                value: b,
                                child: Text(ctx.tr('$b বেডরুম', '$b Bedrooms')),
                              ))
                          .toList(),
                      onChanged: (v) => setDialogState(() => bedrooms = v ?? 2),
                    ),
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _labeledField(
                        ctx.tr('ওয়াশরুম', 'Washrooms'),
                        DropdownButtonFormField<int>(
                          isExpanded: true,
                          value: bathrooms,
                          decoration: _cleanBoxDecoration(),
                          items: [1, 2, 3, 4, 5]
                              .map((b) => DropdownMenuItem(
                                    value: b,
                                    child: Text(ctx.tr('$b টি', '$b')),
                                  ))
                              .toList(),
                          onChanged: (v) => setDialogState(() => bathrooms = v ?? 1),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _labeledField(
                        ctx.tr('বারান্দা', 'Balconies'),
                        DropdownButtonFormField<int>(
                          isExpanded: true,
                          value: balconies,
                          decoration: _cleanBoxDecoration(),
                          items: [0, 1, 2, 3, 4]
                              .map((b) => DropdownMenuItem(
                                    value: b,
                                    child: Text(ctx.tr('$b টি', '$b')),
                                  ))
                              .toList(),
                          onChanged: (v) => setDialogState(() => balconies = v ?? 1),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (!_isMessOrHostel) ...[
                  _labeledField(
                    ctx.tr('আয়তন বর্গফুট (ঐচ্ছিক)', 'Size in sq.ft (Optional)'),
                    TextField(
                      controller: sqftCtrl,
                      keyboardType: TextInputType.number,
                      decoration: _cleanBoxDecoration(hint: ctx.tr('যেমন: 1100', 'e.g. 1100')),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                _labeledField(
                  _isMessOrHostel
                      ? ctx.tr('প্রতি সিটের মাসিক ভাড়া (টাকা)', 'Monthly Rent per Seat (BDT)')
                      : ctx.tr('সম্ভাব্য মাসিক ভাড়া (টাকা)', 'Expected Monthly Rent (BDT)'),
                  TextField(
                    controller: rentCtrl,
                    keyboardType: TextInputType.number,
                    decoration: _cleanBoxDecoration(
                      hint: _isMessOrHostel
                          ? ctx.tr('যেমন: 3500', 'e.g. 3500')
                          : ctx.tr('যেমন: 14000', 'e.g. 14000'),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(ctx.tr('বাতিল', 'Cancel')),
            ),
            ElevatedButton(
              onPressed: () {
                final created = BuildingSetupScreen.generateBatchUnits(
                  isMessOrHostel: _isMessOrHostel,
                  selectedFloors: selectedFloors.toList(),
                  rawLabelsInput: labelCtrl.text,
                  bedrooms: bedrooms,
                  bathrooms: bathrooms,
                  balconies: balconies,
                  areaSqFt: double.tryParse(sqftCtrl.text.trim()) ?? 0,
                  seatCount: _isMessOrHostel ? seatCount : null,
                  defaultRent: double.tryParse(rentCtrl.text.trim()),
                );
                setState(() => _units.addAll(created));
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      context.trRead(
                        'এক ক্লিকেই ${created.length}টি ${_isMessOrHostel ? "রুম" : "ফ্ল্যাট"} যুক্ত হয়েছে!',
                        'Added ${created.length} ${_isMessOrHostel ? "rooms" : "flats"} in 1 click!',
                      ),
                    ),
                    backgroundColor: AppColors.primary,
                  ),
                );
              },
              child: Text(ctx.tr('সবগুলো যুক্ত করুন', 'Add All')),
            ),
          ],
        ),
      ),
    );
  }

  /// 1-tap shortcut: Copies all units from the highest populated floor to the next floor.
  void _copyLastFloorToNext() {
    if (_units.isEmpty) return;
    final maxFloor = _units.map((u) => u.floorNumber).reduce((a, b) => a > b ? a : b);
    final nextFloor = maxFloor + 1;
    if (nextFloor > _totalFloors) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('সর্বোচ্চ $_totalFloors তলা পর্যন্ত পূর্ণ হয়ে গেছে।')),
      );
      return;
    }
    final sourceUnits = _units.where((u) => u.floorNumber == maxFloor).toList();
    setState(() {
      for (var i = 0; i < sourceUnits.length; i++) {
        final s = sourceUnits[i];
        final suffix = String.fromCharCode(65 + i); // A, B, C...
        _units.add(
          BuildingUnitTemplate(
            id: const Uuid().v4(),
            floorNumber: nextFloor,
            unitLabel: _isMessOrHostel ? 'রুম ${nextFloor}0${i + 1}' : 'ফ্ল্যাট $nextFloor-$suffix',
            bedrooms: s.bedrooms,
            bathrooms: s.bathrooms,
            balconies: s.balconies,
            areaSqFt: s.areaSqFt,
            seatCount: s.seatCount,
            defaultRent: s.defaultRent,
          ),
        );
      }
    });
  }

  Future<void> _saveBuilding() async {
    if (_nameCtrl.text.trim().isEmpty || _areaCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('অনুগ্রহ করে ভবনের নাম ও এলাকা লিখুন।')),
      );
      return;
    }

    final user = context.read<AuthRepository>().currentUser;
    if (user == null) return;

    setState(() => _isSaving = true);
    try {
      final parsed = MapsLinkHelper.parseLatLng(_mapsCtrl.text.trim());
      await context.read<PropertyRepository>().createBuilding(
            ownerUserId: user.id,
            buildingName: _nameCtrl.text.trim(),
            division: _division?.nameBn ?? 'ঢাকা',
            district: _district?.nameBn ?? 'ঢাকা',
            upazilaThana: _upazila?.nameBn ?? 'সদর',
            area: _areaCtrl.text.trim(),
            addressText: _addressCtrl.text.trim(),
            latitude: parsed?.latitude,
            longitude: parsed?.longitude,
            googleMapsUrl: _mapsCtrl.text.trim().isNotEmpty ? _mapsCtrl.text.trim() : null,
            contactPhone: _phoneCtrl.text.trim().isNotEmpty ? _phoneCtrl.text.trim() : null,
            gasType: _gasType,
            totalFloors: _totalFloors,
            buildingType: _buildingType,
            commonAmenities: _selectedAmenities.toList(),
            unitTemplates: _units,
          );
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('ভবন ও ফ্ল্যাট/রুমের সব বিবরণ সংরক্ষিত হয়েছে! এখন ১-ক্লিকে ভাড়া দিন।'),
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
    final aiConfig = context.watch<AiConfigService>();
    final districts = _division != null
        ? locRepo.getDistrictsForDivision(_division!.id)
        : <LocationDistrict>[];
    final upazilas = _district != null
        ? locRepo.getUpazilasForDistrict(_district!.id)
        : <LocationUpazilaThana>[];

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('ভবন / মেস সম্পূর্ণ সেটআপ', 'Full Building / Mess Setup'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. Voice Full Building Setup Banner
          if (aiConfig.isVoiceEnabled)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.accentLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.accent.withValues(alpha: 0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.mic_rounded, color: AppColors.accent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          context.tr(
                            'মুখে বলে পুরো ভবন ও প্রতিটি ফ্ল্যাট সেটআপ করুন',
                            'Set Up Full Building & Units by Voice',
                          ),
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.tr(
                      'উদাহরণ: "স্বপ্ননীড় ভবন, রাজশাহী সাহেব বাজারে ৬ তলা ফ্ল্যাট ভবন, ২য় তলায় ফ্ল্যাট ২-এ ৩ রুম ২ ওয়াশরুম ২ বারান্দা ১৫ হাজার টাকা, লিফট ও গ্যাস আছে, নম্বর ০১৭..."',
                      'Example: "Swapnoneer Building, 6-story flat building in Shaheb Bazar Rajshahi, 2nd floor Flat 2A has 3 beds 2 baths 15000 BDT, lift & gas, phone 017..."',
                    ),
                    style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.mic_none_rounded, size: 18),
                      label: Text(
                        _isVoiceExtracting
                            ? context.tr('AI তথ্য সাজাচ্ছে...', 'AI organizing details...')
                            : context.tr('ভয়েসে পুরো বিবরণ বলুন', 'Speak Full Building Details'),
                      ),
                      onPressed: _isVoiceExtracting ? null : _handleVoiceFullBuildingSetup,
                    ),
                  ),
                ],
              ),
            ),

          // 2. Basic Building Details (Clean external labels above every box)
          Text(context.tr('১. ভবন / মেসের মূল তথ্য', '1. Building / Mess Basic Details'), style: AppTextStyles.headingSmall),
          const SizedBox(height: 12),
          _labeledField(
            context.tr('ভবন / বাড়ি / মেস / হোস্টেলের নাম', 'Building / House / Mess / Hostel Name'),
            TextField(
              controller: _nameCtrl,
              decoration: _cleanBoxDecoration(
                hint: context.tr('যেমন: স্বপ্ননীড় ভবন বা আল-মদিনা ছাত্র মেস', 'e.g. Swapnoneer Building or Al-Madina Boys Mess'),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _labeledField(
            context.tr('ভবনের ধরন', 'Building Type'),
            DropdownButtonFormField<String>(
              isExpanded: true,
              value: _buildingType,
              decoration: _cleanBoxDecoration(),
              items: BuildingModel.buildingTypesBn
                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: (v) => setState(() => _buildingType = v ?? _buildingType),
            ),
          ),
          const SizedBox(height: 12),
          _labeledField(
            context.tr('বিভাগ', 'Division'),
            DropdownButtonFormField<LocationDivision>(
              isExpanded: true,
              value: _division,
              decoration: _cleanBoxDecoration(hint: context.tr('বিভাগ নির্বাচন করুন', 'Select Division')),
              items: locRepo.divisions
                  .map((d) => DropdownMenuItem(value: d, child: Text(context.isEnglish ? d.nameEn : d.nameBn)))
                  .toList(),
              onChanged: (d) => setState(() {
                _division = d;
                _district = null;
                _upazila = null;
              }),
            ),
          ),
          if (_division != null) ...[
            const SizedBox(height: 12),
            _labeledField(
              context.tr('জেলা / মহানগর (সিটি)', 'District / City'),
              DropdownButtonFormField<LocationDistrict>(
                isExpanded: true,
                value: districts.contains(_district) ? _district : null,
                decoration: _cleanBoxDecoration(hint: context.tr('জেলা / মহানগর নির্বাচন করুন', 'Select District / City')),
                items: districts
                    .map((d) => DropdownMenuItem(value: d, child: Text(context.isEnglish ? d.nameEn : d.nameBn)))
                    .toList(),
                onChanged: (d) => setState(() {
                  _district = d;
                  _upazila = null;
                }),
              ),
            ),
          ],
          if (_district != null) ...[
            const SizedBox(height: 12),
            _labeledField(
              context.tr('থানা / উপজেলা', 'Thana / Upazila'),
              DropdownButtonFormField<LocationUpazilaThana>(
                isExpanded: true,
                value: upazilas.contains(_upazila) ? _upazila : null,
                decoration: _cleanBoxDecoration(hint: context.tr('থানা / উপজেলা নির্বাচন করুন', 'Select Thana / Upazila')),
                items: upazilas
                    .map((u) => DropdownMenuItem(value: u, child: Text(context.isEnglish ? u.nameEn : u.nameBn)))
                    .toList(),
                onChanged: (u) => setState(() => _upazila = u),
              ),
            ),
          ],
          const SizedBox(height: 12),
          _labeledField(
            context.tr('এলাকা / মহল্লা', 'Area / Neighborhood'),
            TextField(
              controller: _areaCtrl,
              decoration: _cleanBoxDecoration(hint: context.tr('যেমন: সাহেব বাজার / মিরপুর ১০', 'e.g. Shaheb Bazar / Mirpur 10')),
            ),
          ),
          const SizedBox(height: 12),
          _labeledField(
            context.tr('বাড়ি / হোল্ডিং নম্বর', 'House / Holding Number'),
            TextField(
              controller: _addressCtrl,
              decoration: _cleanBoxDecoration(hint: context.tr('যেমন: বাড়ি ১২, রোড ৪', 'e.g. House 12, Road 4')),
            ),
          ),
          const SizedBox(height: 12),
          _labeledField(
            context.tr('গুগল ম্যাপ লোকেশন লিংক (ঐচ্ছিক)', 'Google Maps Link (Optional)'),
            TextField(
              controller: _mapsCtrl,
              decoration: _cleanBoxDecoration(hint: 'https://maps.app.goo.gl/...'),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 11),
              ),
              icon: const Icon(Icons.my_location_rounded, size: 18),
              label: Text(
                context.tr(
                  'প্রিসাইজ GPS ও ম্যাপ পিন (অটো ঠিকানা)',
                  'Precise GPS & Map Pin (Auto-Fill)',
                ),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              onPressed: () async {
                final locRepo = context.read<LocationRepository>();
                final resolved = await PreciseLocationPickerSheet.pick(
                  context,
                  title: context.trRead(
                    'ভবন / মেসের প্রিসাইজ লোকেশন পিন করুন',
                    'Pin Precise Building Location',
                  ),
                );
                if (resolved == null || !mounted) return;
                setState(() {
                  if (resolved.divisionId != null) {
                    for (final d in locRepo.divisions) {
                      if (d.id == resolved.divisionId) {
                        _division = d;
                        break;
                      }
                    }
                  }
                  if (_division != null && resolved.districtId != null) {
                    for (final dist in locRepo.getDistrictsForDivision(_division!.id)) {
                      if (dist.id == resolved.districtId) {
                        _district = dist;
                        break;
                      }
                    }
                  }
                  if (_district != null && resolved.upazilaId != null) {
                    for (final u in locRepo.getUpazilasForDistrict(_district!.id)) {
                      if (u.id == resolved.upazilaId) {
                        _upazila = u;
                        break;
                      }
                    }
                  }
                  if (resolved.area.isNotEmpty) _areaCtrl.text = resolved.area;
                  if (resolved.detailedAddress.isNotEmpty &&
                      _addressCtrl.text.trim().isEmpty) {
                    _addressCtrl.text = resolved.detailedAddress;
                  }
                  _mapsCtrl.text = resolved.googleMapsUrl;
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(context.trRead(
                      'প্রিসাইজ GPS ও ম্যাপ পিন থেকে ভবনের ঠিকানা অটো-ফিল হয়েছে!',
                      'Building address auto-filled from precise GPS & map pin!',
                    )),
                    backgroundColor: AppColors.success,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _labeledField(
                  context.tr('মোট কত তলা', 'Total Floors'),
                  DropdownButtonFormField<int>(
                    isExpanded: true,
                    value: _totalFloors,
                    decoration: _cleanBoxDecoration(),
                    items: List.generate(25, (i) => i + 1)
                        .map((f) => DropdownMenuItem(value: f, child: Text(context.tr('$f তলা', '$f Floors'))))
                        .toList(),
                    onChanged: (v) => setState(() => _totalFloors = v ?? 5),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _labeledField(
                  context.tr('গ্যাস ব্যবস্থা', 'Gas Supply'),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    value: _gasType,
                    decoration: _cleanBoxDecoration(),
                    items: const ['লাইন গ্যাস', 'সিলিন্ডার গ্যাস', 'নেই']
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) => setState(() => _gasType = v ?? 'লাইন গ্যাস'),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _labeledField(
            context.tr('যোগাযোগের কল / WhatsApp নম্বর', 'Contact Call / WhatsApp Number'),
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: _cleanBoxDecoration(hint: '017XXXXXXXX'),
            ),
          ),
          const SizedBox(height: 12),
          Text(context.tr('কমন সুবিধাসমূহ:', 'Common Amenities:'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _allAmenities.map((a) {
              final sel = _selectedAmenities.contains(a);
              return FilterChip(
                selected: sel,
                selectedColor: AppColors.primaryLight,
                label: Text(a, style: const TextStyle(fontSize: 11.5)),
                onSelected: (v) => setState(() {
                  if (v) {
                    _selectedAmenities.add(a);
                  } else {
                    _selectedAmenities.remove(a);
                  }
                }),
              );
            }).toList(),
          ),
          const Divider(height: 28),

          // 3. Floor-by-Floor & Flat/Room Blueprint Section
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr(
                    '২. প্রতিটি ফ্লোর ও ফ্ল্যাট / রুমের বিবরণ (${_units.length})',
                    '2. Floor-by-Floor Flat / Room Details (${_units.length})',
                  ),
                  style: AppTextStyles.headingSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            context.tr(
              'কোন তলায় কয়টা ফ্ল্যাট বা রুম, কয় বেডরুম/সিট, কয়টা ওয়াশরুম ও বারান্দা আছে তা এখানে যুক্ত করুন:',
              'Add flats or rooms per floor with bedrooms/seats, washrooms, balconies & rent:',
            ),
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ElevatedButton.icon(
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(_isMessOrHostel
                    ? context.tr('রুম যুক্ত করুন', 'Add Rooms')
                    : context.tr('ফ্ল্যাট / ইউনিট যুক্ত করুন', 'Add Flats / Units')),
                onPressed: _openAddUnitDialog,
              ),
              if (_units.isNotEmpty)
                OutlinedButton.icon(
                  icon: const Icon(Icons.copy_all_rounded, size: 17),
                  label: Text(context.tr('পরের তলায় কপি করুন', 'Copy to Next Floor')),
                  onPressed: _copyLastFloorToNext,
                ),
            ],
          ),
          const SizedBox(height: 12),

          if (_units.isEmpty)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                context.tr(
                  'এখনো কোনো ফ্ল্যাট বা রুম যুক্ত করা হয়নি। উপরের বাটন চেপে অথবা ভয়েসে প্রতিটি তলার ফ্ল্যাট/রুম যুক্ত করুন।',
                  'No flats or rooms added yet. Tap the button above or use voice to add floor-by-floor units.',
                ),
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            )
          else
            ..._units.asMap().entries.map((entry) {
              final idx = entry.key;
              final u = entry.value;
              final isEn = context.isEnglish;
              final specLine = u.seatCount != null
                  ? (isEn
                      ? '${u.seatCount} Seats • ${u.bathrooms} Bath • ${u.balconies} Balcony'
                      : '${u.seatCount} সিট • ${u.bathrooms} ওয়াশরুম • ${u.balconies} বারান্দা')
                  : (isEn
                      ? '${u.bedrooms} Bed • ${u.bathrooms} Bath • ${u.balconies} Balcony${u.areaSqFt > 0 ? " • ${u.areaSqFt.toInt()} sq.ft" : ""}'
                      : '${u.bedrooms} বেড • ${u.bathrooms} ওয়াশরুম • ${u.balconies} বারান্দা${u.areaSqFt > 0 ? " • ${u.areaSqFt.toInt()} বর্গফুট" : ""}');
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  dense: true,
                  leading: CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.primaryLight,
                    child: Text(
                      u.floorNumber == 0 ? (isEn ? 'G' : '০') : '${u.floorNumber}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  title: Text(
                    '${isEn ? (u.floorNumber == 0 ? "Ground Floor" : "Floor ${u.floorNumber}") : u.floorLabelBn} • ${u.unitLabel}',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                  subtitle: Text(
                    '$specLine${u.defaultRent != null ? " • ৳${u.defaultRent!.toInt()}" : ""}',
                    style: AppTextStyles.bodySmall,
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: AppColors.error, size: 20),
                    onPressed: () => setState(() => _units.removeAt(idx)),
                  ),
                ),
              );
            }),

          const SizedBox(height: 20),
          AppButton(
            label: context.tr('পুরো ভবন ও ফ্ল্যাট সংরক্ষণ করুন', 'Save Building & All Units'),
            isLoading: _isSaving,
            onPressed: _isSaving ? null : _saveBuilding,
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
