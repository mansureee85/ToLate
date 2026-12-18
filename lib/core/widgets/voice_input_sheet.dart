import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../app/app_colors.dart';
import '../../app/route_names.dart';
import '../../data/models/location_models.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/location_repository.dart';
import '../constants/property_enums.dart';
import '../localization/app_localizations.dart';
import '../services/gemini_voice_service.dart';
import '../speech/speech_input_service.dart';
import '../speech/voice_location_resolver.dart';
import 'app_button.dart';
import 'voice_search_filter_form.dart';

/// Interactive Voice-to-Text & Smart Search sheet with:
/// - Tap-to-Speak / Tap-to-Stop glowing center mic
/// - Editable "Recognized or Typed Text" box with inline analyze (→) & clear (×)
/// - Full manual-search-parity review & edit form (Division -> District -> Upazila -> Union/Ward -> Area, Budget, Rooms, Amenities)
class VoiceInputSheet extends StatefulWidget {
  final String title;
  final String exampleHint;
  final String? fieldHint;
  final bool isSmartSearch;
  final List<String> samplePhrases;

  const VoiceInputSheet({
    super.key,
    required this.title,
    required this.exampleHint,
    this.fieldHint,
    this.isSmartSearch = false,
    this.samplePhrases = const [],
  });

  /// Opens voice dictation sheet and returns confirmed text (or null if cancelled).
  static Future<String?> dictateText(
    BuildContext context, {
    String title = 'কণ্ঠস্বর দিয়ে লিখুন',
    String exampleHint = 'বাংলা বা ইংরেজিতে স্পষ্টভাবে বলুন...',
    String? fieldHint,
    List<String> samplePhrases = const [],
  }) async {
    final res = await showModalBottomSheet<Object?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => VoiceInputSheet(
        title: title,
        exampleHint: exampleHint,
        fieldHint: fieldHint,
        isSmartSearch: false,
        samplePhrases: samplePhrases,
      ),
    );
    return res is String ? res : null;
  }

  /// Opens smart voice search sheet and returns reviewed/edited search filters.
  static Future<VoiceSearchExtraction?> dictateSearch(
    BuildContext context, {
    String title = 'ভয়েস দিয়ে বাসা খুঁজুন',
    String exampleHint = 'এলাকা, প্রপার্টির ধরন, বাজেট ও রুম সংখ্যা মুখে বলুন:',
    List<String> samplePhrases = const [
      'ধানমন্ডিতে ২০ হাজার টাকার মধ্যে ২ রুমের ফ্ল্যাট',
      'রাজশাহী কোর্ট স্টেশন এলাকায় ১০ হাজার টাকায় ৩ রুমের ফ্ল্যাট',
      'উত্তরায় ব্যাচেলর সিট ৫ হাজার টাকার মধ্যে',
    ],
  }) async {
    final res = await showModalBottomSheet<Object?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => VoiceInputSheet(
        title: title,
        exampleHint: exampleHint,
        isSmartSearch: true,
        samplePhrases: samplePhrases,
      ),
    );
    return res is VoiceSearchExtraction ? res : null;
  }

  @override
  State<VoiceInputSheet> createState() => _VoiceInputSheetState();
}

class _VoiceInputSheetState extends State<VoiceInputSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  Timer? _timer;
  int _elapsedSeconds = 0;

  final TextEditingController _textController = TextEditingController();
  final TextEditingController _customAreaController = TextEditingController();
  final TextEditingController _minBudgetController = TextEditingController();
  final TextEditingController _maxBudgetController = TextEditingController();

  PropertyIntent? _selectedIntent;
  LocationDivision? _selectedDivision;
  LocationDistrict? _selectedDistrict;
  LocationUpazilaThana? _selectedUpazila;
  LocationUnionWard? _selectedUnionWard;
  String? _selectedCanonicalArea;
  int? _selectedBedrooms;
  int? _selectedBathrooms;
  final Set<String> _selectedAmenities = {};

  bool _hasRecognizedOnce = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1050),
    )..repeat(reverse: true);
  }

  Future<void> _toggleMic() async {
    final speech = context.read<SpeechInputService>();
    if (speech.isProcessing) return;

    if (speech.isListening) {
      await _stopAndProcess();
    } else {
      await _startRecording();
    }
  }

  Future<void> _startRecording() async {
    final speech = context.read<SpeechInputService>();
    setState(() => _elapsedSeconds = 0);
    final started = await speech.beginCapture();
    if (started && mounted) {
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _elapsedSeconds++);
      });
    }
  }

  Future<void> _stopAndProcess() async {
    _timer?.cancel();
    final speech = context.read<SpeechInputService>();

    if (widget.isSmartSearch) {
      final result = await speech.finishAndExtractSearch();
      if (result != null && mounted) {
        _applyExtractionToFields(result);
      }
    } else {
      final text = await speech.finishAndTranscribe(fieldHint: widget.fieldHint);
      if (text != null && text.trim().isNotEmpty && mounted) {
        setState(() {
          final existing = _textController.text.trim();
          _textController.text =
              existing.isEmpty ? text.trim() : '$existing ${text.trim()}';
          _textController.selection = TextSelection.fromPosition(
            TextPosition(offset: _textController.text.length),
          );
          _hasRecognizedOnce = true;
        });
      }
    }
  }

  Future<void> _analyzeTypedText() async {
    final raw = _textController.text.trim();
    if (raw.isEmpty) return;
    if (!widget.isSmartSearch) {
      _confirmAndApply();
      return;
    }

    final speech = context.read<SpeechInputService>();
    final result = await speech.extractSearchFromText(raw);
    if (result != null && mounted) {
      _applyExtractionToFields(result);
    }
  }

  void _applyExtractionToFields(VoiceSearchExtraction result) {
    final locRepo = context.read<LocationRepository>();
    final resolved = VoiceLocationResolver.resolve(
      repo: locRepo,
      divisionText: result.division,
      districtText: result.district,
      upazilaText: result.upazilaThana,
      unionWardText: result.unionWard,
      areaText: result.area,
    );

    // Auto-save any newly spoken locality name immediately for real-time future suggestions
    final spokenArea = resolved.customAreaText ?? resolved.canonicalAreaName;
    if (spokenArea != null && spokenArea.trim().isNotEmpty) {
      locRepo.learnAndSaveArea(
        areaName: spokenArea,
        districtId: resolved.district?.id,
        upazilaThanaId: resolved.upazila?.id,
        unionWardId: resolved.unionWard?.id,
      );
    }

    setState(() {
      if (result.transcript.isNotEmpty) {
        _textController.text = result.transcript;
      }
      _selectedIntent = result.intent;
      _selectedDivision = resolved.division;
      _selectedDistrict = resolved.district;
      _selectedUpazila = resolved.upazila;
      _selectedUnionWard = resolved.unionWard;
      _selectedCanonicalArea = resolved.canonicalAreaName;
      _customAreaController.text = resolved.customAreaText ?? '';
      _minBudgetController.text =
          result.minPrice != null ? result.minPrice!.toInt().toString() : '';
      _maxBudgetController.text =
          result.maxPrice != null ? result.maxPrice!.toInt().toString() : '';
      _selectedBedrooms = result.minBedrooms?.clamp(1, 5);
      _selectedBathrooms = result.minBathrooms?.clamp(1, 4);
      _selectedAmenities
        ..clear()
        ..addAll(
          result.amenities.where(VoiceSearchFilterForm.allAmenities.contains),
        );
      _hasRecognizedOnce = true;
    });
  }

  void _clearAll() {
    setState(() {
      _textController.clear();
      _customAreaController.clear();
      _minBudgetController.clear();
      _maxBudgetController.clear();
      _selectedIntent = null;
      _selectedDivision = null;
      _selectedDistrict = null;
      _selectedUpazila = null;
      _selectedUnionWard = null;
      _selectedCanonicalArea = null;
      _selectedBedrooms = null;
      _selectedBathrooms = null;
      _selectedAmenities.clear();
      _hasRecognizedOnce = false;
    });
  }

  void _confirmAndApply() {
    if (widget.isSmartSearch) {
      final effectiveArea = _customAreaController.text.trim().isNotEmpty
          ? _customAreaController.text.trim()
          : _selectedCanonicalArea;

      if (effectiveArea != null && effectiveArea.isNotEmpty) {
        context.read<LocationRepository>().learnAndSaveArea(
          areaName: effectiveArea,
          districtId: _selectedDistrict?.id,
          upazilaThanaId: _selectedUpazila?.id,
          unionWardId: _selectedUnionWard?.id,
        );
      }

      final result = VoiceSearchExtraction(
        transcript: _textController.text.trim(),
        intent: _selectedIntent,
        division: _selectedDivision?.nameBn,
        district: _selectedDistrict?.nameBn,
        upazilaThana: _selectedUpazila?.nameBn,
        unionWard: _selectedUnionWard?.nameBn,
        area: effectiveArea,
        minPrice: double.tryParse(_minBudgetController.text.trim()),
        maxPrice: double.tryParse(_maxBudgetController.text.trim()),
        minBedrooms: _selectedBedrooms,
        minBathrooms: _selectedBathrooms,
        amenities: _selectedAmenities.toList(),
      );
      Navigator.of(context).pop(result);
    } else {
      final text = _textController.text.trim();
      if (text.isNotEmpty) {
        Navigator.of(context).pop(text);
      }
    }
  }

  Future<void> _cancel() async {
    _timer?.cancel();
    final speech = context.read<SpeechInputService>();
    if (speech.isListening) {
      await speech.cancelCapture();
    }
    if (mounted) Navigator.of(context).pop();
  }

  String _formatDuration(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseController.dispose();
    _textController.dispose();
    _customAreaController.dispose();
    _minBudgetController.dispose();
    _maxBudgetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final speech = context.watch<SpeechInputService>();
    final auth = context.watch<AuthRepository>();
    final isAdmin = auth.currentUser?.isAdmin ?? false;
    final hasAnyInput = _textController.text.trim().isNotEmpty ||
        _selectedIntent != null ||
        _selectedDivision != null ||
        _selectedDistrict != null ||
        _customAreaController.text.trim().isNotEmpty;

    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 500,
            maxHeight: MediaQuery.of(context).size.height * 0.90,
          ),
          child: Container(
            margin: const EdgeInsets.all(14),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.16),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.borderDark,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Glowing Coral-Amber Center Mic Button
                  GestureDetector(
                    onTap: speech.isProcessing ? null : _toggleMic,
                    child: AnimatedBuilder(
                      animation: _pulseController,
                      builder: (context, child) {
                        final glowSpread = speech.isListening
                            ? 14.0 + (_pulseController.value * 14.0)
                            : 8.0;
                        return Container(
                          width: 84,
                          height: 84,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: speech.isListening
                                  ? [const Color(0xFFFF3D00), AppColors.accent]
                                  : [const Color(0xFFFF6D2E), AppColors.accent],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.accent.withOpacity(
                                  speech.isListening ? 0.45 : 0.30,
                                ),
                                blurRadius: glowSpread * 1.6,
                                spreadRadius: glowSpread * 0.25,
                              ),
                            ],
                          ),
                          child: speech.isProcessing
                              ? const Padding(
                                  padding: EdgeInsets.all(24.0),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 3,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                )
                              : Icon(
                                  speech.isListening
                                      ? Icons.stop_rounded
                                      : Icons.mic_rounded,
                                  color: Colors.white,
                                  size: 38,
                                ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),

                  Text(
                    speech.isListening
                        ? context.tr(
                            'শুনছি... (${_formatDuration(_elapsedSeconds)}) — বন্ধ করতে চাপুন',
                            'Listening... (${_formatDuration(_elapsedSeconds)}) — Tap to stop',
                          )
                        : context.tr('কথা বলতে চাপুন', 'Tap to Speak'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFB53D0A),
                    ),
                  ),
                  const SizedBox(height: 4),

                  if (speech.isProcessing)
                    Text(
                      context.tr('আপনার কথা শনাক্ত ও বিশ্লেষণ হচ্ছে...', 'Recognizing and analyzing your speech...'),
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    )
                  else if (_hasRecognizedOnce)
                    Text(
                      context.tr('সফলভাবে শনাক্ত হয়েছে!', 'Recognized successfully!'),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.success,
                      ),
                    )
                  else
                    Text(
                      widget.title,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  const SizedBox(height: 14),

                  // Recognized or Typed Text Box
                  TextFormField(
                    controller: _textController,
                    maxLines: 2,
                    minLines: 1,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: context.tr('বলা বা লেখা কথা', 'Recognized or Typed Text'),
                      hintText: widget.samplePhrases.isNotEmpty
                          ? context.tr('যেমন: ${widget.samplePhrases.first}', 'e.g. ${widget.samplePhrases.first}')
                          : widget.exampleHint,
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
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
                        borderSide:
                            const BorderSide(color: AppColors.primary, width: 1.5),
                      ),
                      suffixIcon: _textController.text.trim().isNotEmpty
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: widget.isSmartSearch
                                      ? 'তথ্য বিশ্লেষণ করুন'
                                      : 'নিশ্চিত করুন',
                                  icon: const Icon(
                                    Icons.arrow_forward_rounded,
                                    color: AppColors.accent,
                                  ),
                                  onPressed: speech.isProcessing
                                      ? null
                                      : _analyzeTypedText,
                                ),
                                IconButton(
                                  tooltip: 'মুছে ফেলুন',
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    color: AppColors.textSecondary,
                                  ),
                                  onPressed:
                                      speech.isProcessing ? null : _clearAll,
                                ),
                              ],
                            )
                          : null,
                    ),
                  ),

                  // Sample phrases before first recognition
                  if (widget.samplePhrases.isNotEmpty && !_hasRecognizedOnce) ...[
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: widget.samplePhrases
                            .map(
                              (phrase) => InkWell(
                                onTap: () {
                                  setState(() => _textController.text = phrase);
                                  if (widget.isSmartSearch) {
                                    _analyzeTypedText();
                                  }
                                },
                                borderRadius: BorderRadius.circular(16),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceVariant,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  child: Text(
                                    '“$phrase”',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ],

                  // Error Banner
                  if (speech.errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.error.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(12),
                        border:
                            Border.all(color: AppColors.error.withOpacity(0.3)),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.info_outline_rounded,
                                color: AppColors.error,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  speech.errorMessage!,
                                  style: const TextStyle(
                                    color: AppColors.error,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (!speech.hasApiKey && isAdmin) ...[
                            const SizedBox(height: 8),
                            TextButton.icon(
                              onPressed: () {
                                Navigator.of(context).pop();
                                context.go(RouteNames.adminAiSettings);
                              },
                              icon: const Icon(Icons.settings, size: 16),
                              label:
                                  const Text('এখনই AI সেটিংসে গিয়ে API Key বসান'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],

                  // Full Manual-Search-Parity Extracted Form
                  if (widget.isSmartSearch && _hasRecognizedOnce) ...[
                    const SizedBox(height: 16),
                    VoiceSearchFilterForm(
                      selectedIntent: _selectedIntent,
                      selectedDivision: _selectedDivision,
                      selectedDistrict: _selectedDistrict,
                      selectedUpazila: _selectedUpazila,
                      selectedUnionWard: _selectedUnionWard,
                      selectedCanonicalArea: _selectedCanonicalArea,
                      customAreaController: _customAreaController,
                      minBudgetController: _minBudgetController,
                      maxBudgetController: _maxBudgetController,
                      selectedBedrooms: _selectedBedrooms,
                      selectedBathrooms: _selectedBathrooms,
                      selectedAmenities: _selectedAmenities,
                      onIntentChanged: (val) =>
                          setState(() => _selectedIntent = val),
                      onDivisionChanged: (div) => setState(() {
                        _selectedDivision = div;
                        _selectedDistrict = null;
                        _selectedUpazila = null;
                        _selectedUnionWard = null;
                        _selectedCanonicalArea = null;
                      }),
                      onDistrictChanged: (dist) => setState(() {
                        _selectedDistrict = dist;
                        _selectedUpazila = null;
                        _selectedUnionWard = null;
                        _selectedCanonicalArea = null;
                      }),
                      onUpazilaChanged: (u) => setState(() {
                        _selectedUpazila = u;
                        _selectedUnionWard = null;
                        _selectedCanonicalArea = null;
                      }),
                      onUnionWardChanged: (uw) =>
                          setState(() => _selectedUnionWard = uw),
                      onCanonicalAreaChanged: (a) =>
                          setState(() => _selectedCanonicalArea = a),
                      onBedroomsChanged: (b) =>
                          setState(() => _selectedBedrooms = b),
                      onBathroomsChanged: (b) =>
                          setState(() => _selectedBathrooms = b),
                      onAmenityToggled: (amenity) => setState(() {
                        if (_selectedAmenities.contains(amenity)) {
                          _selectedAmenities.remove(amenity);
                        } else {
                          _selectedAmenities.add(amenity);
                        }
                      }),
                    ),
                  ],

                  const SizedBox(height: 20),

                  // Bottom Single-Line Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: OutlinedButton(
                            onPressed: speech.isProcessing ? null : _cancel,
                            style: OutlinedButton.styleFrom(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                            ),
                            child: Text(
                              context.tr('বাতিল', 'Cancel'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                      if (hasAnyInput && !speech.isListening) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: SizedBox(
                            height: 48,
                            child: AppButton(
                              label: widget.isSmartSearch
                                  ? context.tr('সার্চ করুন', 'Search')
                                  : context.tr('ব্যবহার করুন', 'Apply'),
                              icon: Icons.check_circle_outline,
                              isLoading: speech.isProcessing,
                              onPressed:
                                  speech.isProcessing ? null : _confirmAndApply,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
