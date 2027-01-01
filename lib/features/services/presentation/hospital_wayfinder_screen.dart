import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/media/media_picker.dart';
import '../../../core/services/cloudinary_service.dart';
import '../../../core/widgets/app_labeled_field.dart';
import '../../../core/widgets/voice_input_sheet.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/hospital_wayfinder_repository.dart';

/// Google-Maps-style Hospital Indoor Navigator with:
/// - Clean full-title AppBar (never truncated)
/// - Compact From (Auto Current Location / Manual Gate Dropdown) -> To (Dropdown + Type + Voice)
/// - Instant Animated 3D Perspective Road Navigation View as soon as both are selected
/// - Clean bottom "+ তথ্য যোগ করুন" button for community contributions
class HospitalWayfinderScreen extends StatefulWidget {
  const HospitalWayfinderScreen({super.key});

  @override
  State<HospitalWayfinderScreen> createState() =>
      _HospitalWayfinderScreenState();
}

class _HospitalWayfinderScreenState extends State<HospitalWayfinderScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _destSearchCtrl = TextEditingController();
  late final AnimationController _walkAnim;

  String _selectedHospital = HospitalWayfinderRepository.majorGovtHospitals.first;
  String _selectedStartPoint = 'আমার বর্তমান লোকেশন (অটো)';
  HospitalPlace? _selectedDestination;
  int _currentStep = 0;
  bool _isWalking = true;
  bool _isDetectingGps = false;
  String? _gpsLabel;
  bool _confirmedCurrentRoute = false;

  static const List<String> _startOptions = [
    'আমার বর্তমান লোকেশন (অটো)',
    'মেইন গেট',
    'জরুরি বিভাগ (Emergency)',
    'আউটডোর গেট',
    'নতুন ভবন লিফট',
    'পুরাতন ভবন সিঁড়ি',
  ];

  @override
  void initState() {
    super.initState();
    _walkAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final repo = context.read<HospitalWayfinderRepository>();
      repo.ensureInitialized().then((_) {
        if (!mounted) return;
        final places = repo.placesForHospital(_selectedHospital);
        if (places.isNotEmpty && _selectedDestination == null) {
          setState(() {
            _selectedDestination = places.first; // Default: RMCH Ward 30 ready!
            _destSearchCtrl.text = _placeDisplayLabel(places.first);
          });
        }
      });
      _detectCurrentLocationAuto();
    });
  }

  @override
  void dispose() {
    _walkAnim.dispose();
    _destSearchCtrl.dispose();
    super.dispose();
  }

  String _placeDisplayLabel(HospitalPlace p) {
    if (p.wardNumber.isNotEmpty && p.category == 'ward') {
      return 'ওয়ার্ড ${p.wardNumber} — ${p.name}';
    }
    return p.name;
  }

  Future<void> _detectCurrentLocationAuto() async {
    setState(() => _isDetectingGps = true);
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        if (mounted) {
          setState(() {
            _gpsLabel = 'মেইন গেট (অটো)';
            _isDetectingGps = false;
          });
        }
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() {
            _gpsLabel = 'মেইন গেট (অটো)';
            _isDetectingGps = false;
          });
        }
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 6),
        ),
      );
      if (mounted) {
        setState(() {
          _gpsLabel =
              'বর্তমান লোকেশন (${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)})';
          _isDetectingGps = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _gpsLabel = 'মেইন গেট (অটো)';
          _isDetectingGps = false;
        });
      }
    }
  }

  Future<void> _voiceSelectDestination(List<HospitalPlace> places) async {
    final spoken = await VoiceInputSheet.dictateText(
      context,
      title: context.trRead('কোথায় যেতে চান বলুন', 'Speak Your Destination'),
      exampleHint: context.trRead(
        'যেমন: ৩০ নম্বর ওয়ার্ড, জরুরি বিভাগ, ICU, শিশু ওয়ার্ড, ব্লাড ব্যাংক',
        'e.g. Ward 30, Emergency, ICU, Blood Bank',
      ),
      fieldHint: 'Bangladesh hospital ward number or department name',
      samplePhrases: const ['৩০ নম্বর ওয়ার্ড', 'জরুরি বিভাগ', 'ICU'],
    );
    if (spoken == null || spoken.trim().isEmpty || !mounted) return;

    final q = spoken.trim().toLowerCase();
    HospitalPlace? matched;
    for (final p in places) {
      final hay = '${p.name} ${p.wardNumber} ${p.building} ${p.category}'.toLowerCase();
      if (hay.contains(q) ||
          (p.wardNumber.isNotEmpty && q.contains(p.wardNumber.toLowerCase()))) {
        matched = p;
        break;
      }
    }
    setState(() {
      _destSearchCtrl.text = spoken.trim();
      if (matched != null) {
        _selectedDestination = matched;
        _currentStep = 0;
        _confirmedCurrentRoute = false;
      }
    });
    if (matched == null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '“${spoken.trim()}” এখনো এই হাসপাতালে যুক্ত নেই। নিচের "+ তথ্য যোগ করুন" থেকে যুক্ত করতে পারেন।',
          ),
        ),
      );
    }
  }

  void _openDestinationPickerSheet(List<HospitalPlace> places) {
    final queryCtrl = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: context.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final q = queryCtrl.text.trim().toLowerCase();
          final filtered = places.where((p) {
            if (q.isEmpty) return true;
            return '${p.name} ${p.wardNumber} ${p.building} ${p.floorLabel} ${p.category}'
                .toLowerCase()
                .contains(q);
          }).toList();

          return Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              12,
              16,
              MediaQuery.of(ctx).viewInsets.bottom + 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'কোথায় যেতে চান? (ওয়ার্ড / বিভাগ বাছুন)',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: ctx.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: queryCtrl,
                  autofocus: true,
                  onChanged: (_) => setModalState(() {}),
                  decoration: InputDecoration(
                    hintText: 'লিখুন: ৩০, জরুরি, ICU, শিশু, ল্যাব...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: ctx.subtleBg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 320),
                  child: filtered.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'কোনো ওয়ার্ড পাওয়া যায়নি।',
                                style: TextStyle(color: ctx.textSecondary),
                              ),
                              const SizedBox(height: 8),
                              FilledButton.icon(
                                icon: const Icon(Icons.add_location_alt_rounded, size: 17),
                                label: const Text('এই ওয়ার্ডের তথ্য যোগ করুন'),
                                onPressed: () {
                                  Navigator.pop(ctx);
                                  _openContributeSheet();
                                },
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (_, i) {
                            final p = filtered[i];
                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                              leading: CircleAvatar(
                                radius: 18,
                                backgroundColor: const Color(0xFF0284C7).withValues(alpha: 0.14),
                                child: Text(
                                  p.wardNumber.isNotEmpty
                                      ? (p.wardNumber.length > 3 ? p.wardNumber.substring(0, 3) : p.wardNumber)
                                      : '🏥',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0284C7),
                                  ),
                                ),
                              ),
                              title: Text(
                                p.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                  color: ctx.textPrimary,
                                ),
                              ),
                              subtitle: Text(
                                '${p.building} • ${p.floorLabel}',
                                style: TextStyle(fontSize: 11.5, color: ctx.textSecondary),
                              ),
                              trailing: const Icon(Icons.navigation_rounded, color: Color(0xFF0284C7), size: 18),
                              onTap: () {
                                Navigator.pop(ctx);
                                setState(() {
                                  _selectedDestination = p;
                                  _destSearchCtrl.text = _placeDisplayLabel(p);
                                  _currentStep = 0;
                                  _confirmedCurrentRoute = false;
                                });
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _openContributeSheet({HospitalPlace? prefillPlace}) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: context.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => _ContributeHospitalPlaceSheet(
        defaultHospital: _selectedHospital,
        prefillPlace: prefillPlace,
      ),
    );
  }

  IconData _directionIcon(String dir) {
    switch (dir) {
      case 'right':
        return Icons.turn_right_rounded;
      case 'left':
        return Icons.turn_left_rounded;
      case 'stairs_up':
        return Icons.stairs_rounded;
      case 'lift_up':
        return Icons.elevator_rounded;
      case 'arrive':
        return Icons.flag_rounded;
      default:
        return Icons.straight_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<HospitalWayfinderRepository>();
    final hospitals = repo.hospitalNames;
    if (!hospitals.contains(_selectedHospital) && hospitals.isNotEmpty) {
      _selectedHospital = hospitals.first;
    }
    final places = repo.placesForHospital(_selectedHospital);
    if (_selectedDestination != null &&
        !places.any((p) => p.id == _selectedDestination!.id)) {
      _selectedDestination = places.isNotEmpty ? places.first : null;
      _currentStep = 0;
    }

    final dest = _selectedDestination;
    final steps = dest?.steps ?? const <WayfindingStep>[];
    final safeStepIdx = steps.isEmpty ? 0 : _currentStep.clamp(0, steps.length - 1);
    final activeStep = steps.isNotEmpty ? steps[safeStepIdx] : null;
    final isLastStep = steps.isNotEmpty && safeStepIdx >= steps.length - 1;

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        foregroundColor: Colors.white,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF0C4A6E), Color(0xFF0284C7)],
            ),
          ),
        ),
        title: Text(
          context.tr('হাসপাতাল ওয়ার্ড নেভিগেটর', 'Hospital Ward Navigator'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 17.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: Column(
        children: [
          // 1. Compact Google-Maps-Style Route Selector Panel
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            decoration: BoxDecoration(
              color: context.cardBg,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              children: [
                // Hospital Selector Dropdown
                Container(
                  height: 42,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: context.subtleBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: context.borderCol),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedHospital,
                      isExpanded: true,
                      icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 20, color: Color(0xFF0284C7)),
                      items: hospitals
                          .map((h) => DropdownMenuItem(
                                value: h,
                                child: Row(
                                  children: [
                                    const Icon(Icons.local_hospital_rounded, color: Color(0xFFDC2626), size: 17),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        h,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                          color: context.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v == null) return;
                        final nextPlaces = repo.placesForHospital(v);
                        setState(() {
                          _selectedHospital = v;
                          _selectedDestination = nextPlaces.isNotEmpty ? nextPlaces.first : null;
                          _destSearchCtrl.text = _selectedDestination != null
                              ? _placeDisplayLabel(_selectedDestination!)
                              : '';
                          _currentStep = 0;
                          _confirmedCurrentRoute = false;
                        });
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // From (Auto Current Location / Manual Gate) -> To (Dropdown + Search + Voice)
                Row(
                  children: [
                    // Vertical Connector Dots (Google Maps style)
                    Column(
                      children: [
                        Container(
                          width: 11,
                          height: 11,
                          decoration: const BoxDecoration(
                            color: Color(0xFF10B981),
                            shape: BoxShape.circle,
                          ),
                        ),
                        Container(width: 2, height: 24, color: context.borderCol),
                        const Icon(Icons.location_on_rounded, color: Color(0xFFEF4444), size: 15),
                      ],
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        children: [
                          // FROM Dropdown
                          Container(
                            height: 40,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: context.subtleBg,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: context.borderCol),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _selectedStartPoint,
                                isExpanded: true,
                                icon: _isDetectingGps
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : const Icon(Icons.my_location_rounded, size: 16, color: Color(0xFF10B981)),
                                items: _startOptions
                                    .map((opt) => DropdownMenuItem(
                                          value: opt,
                                          child: Text(
                                            opt == _startOptions.first && _gpsLabel != null
                                                ? _gpsLabel!
                                                : opt,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(fontSize: 12.5, color: context.textPrimary),
                                          ),
                                        ))
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) {
                                    setState(() => _selectedStartPoint = v);
                                    if (v == _startOptions.first) {
                                      _detectCurrentLocationAuto();
                                    }
                                  }
                                },
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          // TO Selector (Tap for Dropdown/Search + Voice Mic)
                          InkWell(
                            onTap: () => _openDestinationPickerSheet(places),
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              height: 42,
                              padding: const EdgeInsets.only(left: 10, right: 4),
                              decoration: BoxDecoration(
                                color: context.isDark
                                    ? const Color(0xFF1E293B)
                                    : const Color(0xFFF0F9FF),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: const Color(0xFF0284C7), width: 1.3),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      dest != null
                                          ? _placeDisplayLabel(dest)
                                          : 'কোথায় যেতে চান? (ওয়ার্ড / জরুরি সিলেক্ট করুন)',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: dest != null ? FontWeight.w800 : FontWeight.w500,
                                        color: dest != null ? context.textPrimary : context.textMuted,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                    icon: const Icon(Icons.mic_rounded, color: AppColors.accent, size: 20),
                                    tooltip: 'ভয়েসে ওয়ার্ড বলুন',
                                    onPressed: () => _voiceSelectDestination(places),
                                  ),
                                  const Icon(Icons.arrow_drop_down_rounded, color: Color(0xFF0284C7)),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // 2. Full Interactive 3D Perspective Road Navigation Canvas
          Expanded(
            child: dest == null || activeStep == null
                ? _buildEmptyHospitalState()
                : Stack(
                    children: [
                      // Animated 3D Road Canvas
                      Positioned.fill(
                        child: AnimatedBuilder(
                          animation: _walkAnim,
                          builder: (_, __) => CustomPaint(
                            painter: _Hospital3DRoadPainter(
                              progress: _isWalking ? _walkAnim.value : 0.0,
                              direction: activeStep.direction,
                              floorLabel: activeStep.floorLabel,
                              destinationShort: dest.wardNumber.isNotEmpty
                                  ? 'ওয়ার্ড ${dest.wardNumber}'
                                  : dest.name,
                              stepIndex: safeStepIdx,
                              totalSteps: steps.length,
                              isDark: context.isDark,
                            ),
                          ),
                        ),
                      ),

                      // Top Floating Turn-by-Turn Instruction Banner
                      Positioned(
                        top: 12,
                        left: 12,
                        right: 12,
                        child: Container(
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF0C4A6E), Color(0xFF0284C7)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.28),
                                blurRadius: 14,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  _directionIcon(activeStep.direction),
                                  color: Colors.white,
                                  size: 30,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF59E0B),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            'ধাপ ${safeStepIdx + 1}/${steps.length} • ${activeStep.floorLabel}',
                                            style: const TextStyle(
                                              color: Color(0xFF111827),
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ),
                                        const Spacer(),
                                        InkWell(
                                          onTap: () => setState(() => _isWalking = !_isWalking),
                                          child: Icon(
                                            _isWalking ? Icons.pause_circle_outline_rounded : Icons.play_circle_outline_rounded,
                                            color: Colors.white70,
                                            size: 20,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      activeStep.instruction,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w800,
                                        height: 1.3,
                                      ),
                                    ),
                                    if (activeStep.landmark.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        'চিহ্ন: ${activeStep.landmark}',
                                        style: const TextStyle(
                                          color: Color(0xFFBAE6FD),
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Bottom Floating Navigation Controls on top of 3D View
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: 12,
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: context.cardBg.withValues(alpha: 0.94),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: context.borderCol),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.14),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${dest.building} • ${dest.floorLabel} • ✓ ${dest.confirmationsCount + (_confirmedCurrentRoute ? 1 : 0)} নিশ্চিত',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: context.textSecondary,
                                      ),
                                    ),
                                  ),
                                  InkWell(
                                    onTap: _confirmedCurrentRoute
                                        ? null
                                        : () {
                                            setState(() => _confirmedCurrentRoute = true);
                                            repo.confirmPlaceAccuracy(dest.id);
                                          },
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          _confirmedCurrentRoute ? Icons.thumb_up_rounded : Icons.thumb_up_outlined,
                                          size: 14,
                                          color: const Color(0xFF059669),
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          _confirmedCurrentRoute ? 'সঠিক ✓' : 'সঠিক পথ',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF059669),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: SizedBox(
                                      height: 42,
                                      child: OutlinedButton(
                                        onPressed: safeStepIdx > 0
                                            ? () => setState(() => _currentStep--)
                                            : null,
                                        child: const Text('← আগের ধাপ', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    flex: 2,
                                    child: SizedBox(
                                      height: 42,
                                      child: FilledButton.icon(
                                        style: FilledButton.styleFrom(
                                          backgroundColor: isLastStep
                                              ? const Color(0xFF10B981)
                                              : const Color(0xFF0284C7),
                                          foregroundColor: Colors.white,
                                        ),
                                        icon: Icon(
                                          isLastStep ? Icons.check_circle_rounded : Icons.directions_walk_rounded,
                                          size: 18,
                                        ),
                                        label: Text(
                                          isLastStep ? 'গন্তব্যে পৌঁছে গেছি ✓' : 'পরবর্তী ধাপে এগোন →',
                                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                                        ),
                                        onPressed: () {
                                          if (isLastStep) {
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(
                                                content: Text('${dest.name}-এ সফলভাবে পৌঁছেছেন!'),
                                                backgroundColor: AppColors.success,
                                              ),
                                            );
                                            setState(() => _currentStep = 0);
                                          } else {
                                            setState(() => _currentStep++);
                                          }
                                        },
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
          ),

          // 3. Clean Bottom Community Contribution Strip
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: context.cardBg,
                border: Border(top: BorderSide(color: context.borderCol)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.add_location_alt_rounded, color: Color(0xFF0284C7), size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      context.tr('নতুন ওয়ার্ড বা পথের তথ্য জানেন?', 'Know a ward or route here?'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: context.textSecondary, fontWeight: FontWeight.w600),
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      backgroundColor: const Color(0xFF0284C7).withValues(alpha: 0.12),
                      foregroundColor: const Color(0xFF0284C7),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    ),
                    onPressed: () => _openContributeSheet(),
                    child: const Text(
                      '+ তথ্য যোগ করুন',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyHospitalState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.map_rounded, size: 54, color: Color(0xFF0284C7)),
            const SizedBox(height: 12),
            Text(
              '$_selectedHospital-এর ওয়ার্ড তথ্য এখনো যুক্ত হয়নি',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: context.textPrimary),
            ),
            const SizedBox(height: 6),
            Text(
              'আপনি এই হাসপাতালের ইমার্জেন্সি, ওয়ার্ড বা ল্যাবের পথ যোগ করলে অ্যাডমিন যাচাই করেই ৩D গাইডে যুক্ত করে দেবে!',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: context.textSecondary),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF0284C7),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              ),
              icon: const Icon(Icons.add_location_alt_rounded, size: 18),
              label: const Text('প্রথম ওয়ার্ডের তথ্য যোগ করুন'),
              onPressed: () => _openContributeSheet(),
            ),
          ],
        ),
      ),
    );
  }
}

/// Animated 3D Perspective Road & Corridor Navigation Canvas (60 FPS, zero external SDK).
class _Hospital3DRoadPainter extends CustomPainter {
  final double progress;
  final String direction;
  final String floorLabel;
  final String destinationShort;
  final int stepIndex;
  final int totalSteps;
  final bool isDark;

  const _Hospital3DRoadPainter({
    required this.progress,
    required this.direction,
    required this.floorLabel,
    required this.destinationShort,
    required this.stepIndex,
    required this.totalSteps,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final horizonY = h * 0.34;
    final curveShift = direction == 'right'
        ? w * 0.16
        : direction == 'left'
            ? -w * 0.16
            : 0.0;
    final vanishX = w * 0.5 + curveShift;

    // 1. Sky / Indoor Ceiling Gradient
    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? [const Color(0xFF0B1120), const Color(0xFF1E293B)]
            : [const Color(0xFFBAE6FD), const Color(0xFFE0F2FE)],
      ).createShader(Rect.fromLTWH(0, 0, w, horizonY + 20));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, horizonY + 20), skyPaint);

    // 2. Ground / Hospital Floor Plane
    final groundPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
            : [const Color(0xFFCBD5E1), const Color(0xFFE2E8F0)],
      ).createShader(Rect.fromLTWH(0, horizonY, w, h - horizonY));
    canvas.drawRect(Rect.fromLTWH(0, horizonY, w, h - horizonY), groundPaint);

    // 3. 3D Side Hospital Building Walls / Corridor Blocks
    final wallPaintLeft = Paint()
      ..color = isDark ? const Color(0xFF334155) : const Color(0xFFFFFFFF);
    final wallPaintRight = Paint()
      ..color = isDark ? const Color(0xFF283548) : const Color(0xFFF1F5F9);
    final wallBorder = Paint()
      ..color = isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final leftWall = Path()
      ..moveTo(0, horizonY - 26)
      ..lineTo(vanishX - 24, horizonY)
      ..lineTo(w * 0.08, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(leftWall, wallPaintLeft);
    canvas.drawPath(leftWall, wallBorder);

    final rightWall = Path()
      ..moveTo(w, horizonY - 26)
      ..lineTo(vanishX + 24, horizonY)
      ..lineTo(w * 0.92, h)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(rightWall, wallPaintRight);
    canvas.drawPath(rightWall, wallBorder);

    // 4. 3D Perspective Road Surface
    final roadPath = Path()
      ..moveTo(vanishX - 24, horizonY)
      ..lineTo(vanishX + 24, horizonY)
      ..lineTo(w * 0.92, h)
      ..lineTo(w * 0.08, h)
      ..close();

    final roadPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? [const Color(0xFF1E293B), const Color(0xFF334155)]
            : [const Color(0xFF475569), const Color(0xFF334155)],
      ).createShader(Rect.fromLTWH(0, horizonY, w, h - horizonY));
    canvas.drawPath(roadPath, roadPaint);

    // Glowing Blue Side Curbs
    final curbPaint = Paint()
      ..color = const Color(0xFF38BDF8)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(vanishX - 24, horizonY), Offset(w * 0.08, h), curbPaint);
    canvas.drawLine(Offset(vanishX + 24, horizonY), Offset(w * 0.92, h), curbPaint);

    // 5. Animated 3D Walking Chevrons (Forward Motion Effect!)
    const chevronCount = 7;
    for (int i = 0; i < chevronCount; i++) {
      // Moves from horizon (0.05) toward viewer (1.0) so it feels like walking forward
      final rawT = ((i / chevronCount) + progress) % 1.0;
      final depth = math.pow(rawT, 1.85).toDouble();
      final y = horizonY + (h - horizonY) * depth;
      final cx = vanishX + (w * 0.5 - vanishX) * depth;
      final halfW = (14 + 46 * depth);
      final chevH = (5 + 18 * depth);
      final alpha = (0.25 + 0.75 * (1.0 - (depth - 0.5).abs())).clamp(0.15, 0.95);

      final chevPaint = Paint()
        ..color = (direction == 'arrive'
                ? const Color(0xFF34D399)
                : const Color(0xFF38BDF8))
            .withValues(alpha: alpha)
        ..strokeWidth = 2.5 + 3.5 * depth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      final chevPath = Path()
        ..moveTo(cx - halfW, y + chevH)
        ..lineTo(cx, y)
        ..lineTo(cx + halfW, y + chevH);
      canvas.drawPath(chevPath, chevPaint);
    }

    // 6. 3D Destination / Stairs / Lift Portal at Horizon
    final portalRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(vanishX, horizonY - 10), width: 118, height: 34),
      const Radius.circular(10),
    );
    final portalColor = direction == 'arrive'
        ? const Color(0xFF10B981)
        : (direction == 'stairs_up' || direction == 'lift_up')
            ? const Color(0xFFF59E0B)
            : const Color(0xFF0284C7);
    canvas.drawRRect(portalRect, Paint()..color = portalColor);
    canvas.drawRRect(
      portalRect,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    final portalLabel = direction == 'arrive'
        ? '🏁 $destinationShort'
        : (direction == 'stairs_up' || direction == 'lift_up')
            ? '⬆ $floorLabel'
            : direction == 'right'
                ? '↱ ডানে ঘুরুন'
                : direction == 'left'
                    ? '↰ বামে ঘুরুন'
                    : '↑ সোজা এগোন';

    final tp = TextPainter(
      text: TextSpan(
        text: portalLabel,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: 110);
    tp.paint(
      canvas,
      Offset(vanishX - tp.width / 2, horizonY - 10 - tp.height / 2),
    );

    // 7. Viewer's Live 3D Navigation Arrow Puck (Bottom Center)
    final puckCenter = Offset(w * 0.5, h * 0.72);
    canvas.drawCircle(
      puckCenter,
      26 + 4 * math.sin(progress * math.pi * 2),
      Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.25),
    );
    canvas.drawCircle(puckCenter, 19, Paint()..color = Colors.white);
    final arrowPath = Path()
      ..moveTo(puckCenter.dx, puckCenter.dy - 12)
      ..lineTo(puckCenter.dx + 10, puckCenter.dy + 9)
      ..lineTo(puckCenter.dx, puckCenter.dy + 4)
      ..lineTo(puckCenter.dx - 10, puckCenter.dy + 9)
      ..close();
    canvas.drawPath(arrowPath, Paint()..color = const Color(0xFF0284C7));
  }

  @override
  bool shouldRepaint(covariant _Hospital3DRoadPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.direction != direction ||
      oldDelegate.stepIndex != stepIndex ||
      oldDelegate.destinationShort != destinationShort;
}

/// Community Hospital Location Contribution Sheet (sends to Admin verification queue).
class _ContributeHospitalPlaceSheet extends StatefulWidget {
  final String defaultHospital;
  final HospitalPlace? prefillPlace;

  const _ContributeHospitalPlaceSheet({
    required this.defaultHospital,
    this.prefillPlace,
  });

  @override
  State<_ContributeHospitalPlaceSheet> createState() =>
      _ContributeHospitalPlaceSheetState();
}

class _ContributeHospitalPlaceSheetState
    extends State<_ContributeHospitalPlaceSheet> {
  late final TextEditingController _hospitalCtrl;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _wardNoCtrl;
  late final TextEditingController _buildingCtrl;
  late final TextEditingController _routeCtrl;
  final MediaPicker _mediaPicker = getPlatformMediaPicker();

  String _category = 'ward';
  int _floorNumber = 0;
  String _startGate = HospitalWayfinderRepository.startGates.first;
  String? _photoUrl;
  bool _isUploading = false;
  bool _isSaving = false;

  static const _floorLabels = [
    'নিচতলা',
    '২য় তলা',
    '৩য় তলা',
    '৪র্থ তলা',
    '৫ম তলা',
    '৬ষ্ঠ তলা',
    '৭ম তলা',
    '৮ম তলা',
  ];

  @override
  void initState() {
    super.initState();
    final p = widget.prefillPlace;
    _hospitalCtrl = TextEditingController(text: p?.hospitalName ?? widget.defaultHospital);
    _nameCtrl = TextEditingController(text: p?.name ?? '');
    _wardNoCtrl = TextEditingController(text: p?.wardNumber ?? '');
    _buildingCtrl = TextEditingController(text: p?.building ?? 'নতুন ভবন');
    _routeCtrl = TextEditingController(
      text: p != null ? p.steps.map((s) => s.instruction).join('। ') : '',
    );
    if (p != null) {
      _category = p.category;
      _floorNumber = p.floorNumber.clamp(0, _floorLabels.length - 1);
      _startGate = p.startGate;
      _photoUrl = p.landmarkPhotoUrl;
    }
  }

  @override
  void dispose() {
    _hospitalCtrl.dispose();
    _nameCtrl.dispose();
    _wardNoCtrl.dispose();
    _buildingCtrl.dispose();
    _routeCtrl.dispose();
    super.dispose();
  }

  Future<void> _dictateRoute() async {
    final spoken = await VoiceInputSheet.dictateText(
      context,
      title: context.trRead('যাওয়ার পথ মুখে বলুন', 'Speak Step-by-Step Route'),
      exampleHint: context.trRead(
        'যেমন: মেইন গেট দিয়ে ঢুকে ডানে গিয়ে ২ নম্বর সিঁড়ি দিয়ে ৩য় তলায় উঠে বামে গেলেই ৩০ নম্বর ওয়ার্ড',
        'Speak directions from the gate to this ward',
      ),
      fieldHint: 'Bangla indoor directions inside a hospital to a ward or emergency',
      samplePhrases: const [
        'মেইন গেট দিয়ে ঢুকে ডানে গিয়ে ২ নম্বর সিঁড়ি দিয়ে ৩য় তলায় উঠে বামে গেলেই ৩০ নম্বর ওয়ার্ড',
      ],
    );
    if (spoken != null && spoken.trim().isNotEmpty && mounted) {
      setState(() => _routeCtrl.text = spoken.trim());
    }
  }

  Future<void> _pickPhoto() async {
    try {
      final picked = await _mediaPicker.pickImage(
        source: MediaSourceType.camera,
        maxWidth: 1000,
        maxHeight: 1000,
        imageQuality: 80,
      );
      if (picked == null || !mounted) return;
      setState(() => _isUploading = true);
      final url = await CloudinaryService.uploadImageBytes(
        bytes: picked.bytes,
        folder: 'tolate/hospitals',
        fileName: 'hosp_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      if (mounted) {
        setState(() {
          _photoUrl = url;
          _isUploading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _submit() async {
    if (_nameCtrl.text.trim().isEmpty || _routeCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('জায়গার নাম এবং যাওয়ার পথ অবশ্যই লিখুন।'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    final user = context.read<AuthRepository>().currentUser;
    final floorLabel = _floorLabels[_floorNumber];
    final steps = HospitalWayfinderRepository.parseStepsFromText(_routeCtrl.text, floorLabel);

    setState(() => _isSaving = true);
    try {
      await context.read<HospitalWayfinderRepository>().submitContribution(
            hospitalName: _hospitalCtrl.text,
            name: _nameCtrl.text,
            wardNumber: _wardNoCtrl.text,
            category: _category,
            building: _buildingCtrl.text,
            floorNumber: _floorNumber,
            floorLabel: floorLabel,
            startGate: _startGate,
            steps: steps,
            landmarkPhotoUrl: _photoUrl,
            submittedByUid: user?.id ?? 'guest',
            submittedByName: user?.displayName ?? 'কমিউনিটি গাইড',
            submittedByPhone: user?.phoneNumber ?? '',
          );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('ধন্যবাদ! আপনার তথ্য যাচাইয়ের জন্য পাঠানো হয়েছে। অ্যাডমিন অ্যাপ্রুভ করলেই ৩D গাইডে যুক্ত হবে।'),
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
    return Padding(
      padding: EdgeInsets.fromLTRB(18, 14, 18, MediaQuery.of(context).viewInsets.bottom + 18),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'হাসপাতালের ওয়ার্ড / জায়গার তথ্য যুক্ত করুন',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: context.textPrimary),
            ),
            const SizedBox(height: 12),
            AppLabeledField(
              label: 'হাসপাতালের নাম',
              child: TextField(
                controller: _hospitalCtrl,
                decoration: AppLabeledField.decoration(hint: 'যেমন: রাজশাহী মেডিকেল কলেজ হাসপাতাল (RMCH)'),
              ),
            ),
            const SizedBox(height: 10),
            Text('জায়গার ধরন', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textPrimary)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: HospitalWayfinderRepository.categoryLabelsBn.entries.map((e) {
                final selected = _category == e.key;
                return ChoiceChip(
                  visualDensity: VisualDensity.compact,
                  selected: selected,
                  selectedColor: const Color(0xFF0284C7),
                  label: Text(
                    e.value,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: selected ? Colors.white : context.textPrimary,
                    ),
                  ),
                  onSelected: (_) => setState(() => _category = e.key),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: AppLabeledField(
                    label: 'জায়গার / ওয়ার্ডের নাম',
                    child: TextField(
                      controller: _nameCtrl,
                      decoration: AppLabeledField.decoration(hint: 'যেমন: ওয়ার্ড নং ৩০ (মেডিসিন)'),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppLabeledField(
                    label: 'ওয়ার্ড নং',
                    child: TextField(
                      controller: _wardNoCtrl,
                      decoration: AppLabeledField.decoration(hint: '৩০'),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: AppLabeledField(
                    label: 'ভবনের নাম',
                    child: TextField(
                      controller: _buildingCtrl,
                      decoration: AppLabeledField.decoration(hint: 'নতুন ভবন'),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppLabeledField(
                    label: 'কোন তলা?',
                    child: DropdownButtonFormField<int>(
                      value: _floorNumber,
                      isExpanded: true,
                      decoration: AppLabeledField.decoration(),
                      items: List.generate(
                        _floorLabels.length,
                        (i) => DropdownMenuItem(value: i, child: Text(_floorLabels[i])),
                      ),
                      onChanged: (v) {
                        if (v != null) setState(() => _floorNumber = v);
                      },
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            AppLabeledField(
              label: 'কোন গেট থেকে পথ বলছেন?',
              child: DropdownButtonFormField<String>(
                value: _startGate,
                isExpanded: true,
                decoration: AppLabeledField.decoration(),
                items: HospitalWayfinderRepository.startGates
                    .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _startGate = v);
                },
              ),
            ),
            const SizedBox(height: 10),
            AppLabeledField(
              label: 'যাওয়ার পথ লিখুন অথবা 🎙️ ভয়েসে বলুন',
              child: TextField(
                controller: _routeCtrl,
                maxLines: 3,
                decoration: AppLabeledField.decoration(
                  hint: 'মেইন গেট দিয়ে ঢুকে ডানে গিয়ে ২ নম্বর সিঁড়ি দিয়ে ৩য় তলায় উঠে বামে গেলেই...',
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.mic_rounded, color: AppColors.accent),
                    onPressed: _dictateRoute,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                OutlinedButton.icon(
                  icon: _isUploading
                      ? const SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.camera_alt_outlined, size: 17),
                  label: const Text('সাইনবোর্ডের ছবি (ঐচ্ছিক)', style: TextStyle(fontSize: 12)),
                  onPressed: _isUploading ? null : _pickPhoto,
                ),
                if (_photoUrl != null) ...[
                  const SizedBox(width: 8),
                  const Icon(Icons.check_circle_rounded, color: AppColors.success),
                ],
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF0284C7),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _isSaving ? null : _submit,
                child: _isSaving
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('যাচাইয়ের জন্য পাঠান', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
