import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/media/media_picker.dart';
import '../../../core/services/cloudinary_service.dart';
import '../../../core/services/indoor_navigation_bridge.dart';
import '../../../core/widgets/app_labeled_field.dart';
import '../../../core/widgets/voice_input_sheet.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/hospital_wayfinder_repository.dart';

/// Google-Maps-Style Hospital Indoor Navigator:
/// - State 1 (Setup & Route Overview): Clean labeled From & To (Dropdown + Type + Voice + Auto-Add to Dropdown)
///   with static route summary and "যাত্রা শুরু করুন (Start)" + "পথের ধাপ দেখুন" buttons. No auto-playing animation!
/// - State 2 (Live Walking Navigation — starts ONLY on tapping Start):
///   Real-time Step Detector + GPS advances the 3D Road ONLY when you walk,
///   speaks Bangla Audio (TTS) automatically at every turn, and lets users report/edit wrong turns
///   using East/West/North/South or facing-landmark Left/Right!
class HospitalWayfinderScreen extends StatefulWidget {
  const HospitalWayfinderScreen({super.key});

  @override
  State<HospitalWayfinderScreen> createState() =>
      _HospitalWayfinderScreenState();
}

class _HospitalWayfinderScreenState extends State<HospitalWayfinderScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _walkAnim;
  Timer? _idlePauseTimer;
  StreamSubscription<int>? _stepSub;
  StreamSubscription<Position>? _gpsSub;

  String _selectedHospital = HospitalWayfinderRepository.majorGovtHospitals.first;
  String _selectedStartPoint = 'আমার বর্তমান লোকেশন (অটো)';
  HospitalPlace? _selectedDestination;

  // Navigation Mode State
  bool _isNavigating = false;
  bool _isCurrentlyWalking = false;
  bool _audioEnabled = true;
  int _currentStepIdx = 0;
  double _metersWalkedInStep = 0;
  Position? _lastGpsPos;

  bool _isDetectingGps = false;
  String? _gpsLabel;

  @override
  void initState() {
    super.initState();
    _walkAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final repo = context.read<HospitalWayfinderRepository>();
      repo.ensureInitialized().then((_) {
        if (!mounted) return;
        final places = repo.placesForHospital(_selectedHospital);
        if (places.isNotEmpty && _selectedDestination == null) {
          setState(() => _selectedDestination = places.first);
        }
      });
      _detectCurrentLocationAuto();
    });
  }

  @override
  void dispose() {
    _stopNavigation(silent: true);
    _walkAnim.dispose();
    super.dispose();
  }

  Future<void> _detectCurrentLocationAuto() async {
    setState(() => _isDetectingGps = true);
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        if (mounted) setState(() { _gpsLabel = 'মেইন গেট (অটো)'; _isDetectingGps = false; });
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        if (mounted) setState(() { _gpsLabel = 'মেইন গেট (অটো)'; _isDetectingGps = false; });
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 6),
        ),
      );
      _lastGpsPos = pos;
      if (mounted) {
        setState(() {
          _gpsLabel = 'বর্তমান GPS লোকেশন (${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)})';
          _isDetectingGps = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() { _gpsLabel = 'মেইন গেট (অটো)'; _isDetectingGps = false; });
    }
  }

  void _startLiveNavigation() {
    final dest = _selectedDestination;
    if (dest == null || dest.steps.isEmpty) return;

    setState(() {
      _isNavigating = true;
      _isCurrentlyWalking = false;
      _currentStepIdx = 0;
      _metersWalkedInStep = 0;
    });

    final firstStep = dest.steps.first;
    if (_audioEnabled) {
      IndoorNavigationBridge.speakBangla(
        'যাত্রা শুরু হলো। ${firstStep.instruction}',
      );
    }

    // 1. Listen to real-time Android Step Detector (each step ≈ 0.75 meters)
    _stepSub?.cancel();
    _stepSub = IndoorNavigationBridge.stepStream().listen((stepsDelta) {
      if (!mounted || !_isNavigating) return;
      _onMovementDetected(stepsDelta * 0.75);
    });

    // 2. Listen to live GPS stream as secondary outdoor/corridor distance tracker
    _gpsSub?.cancel();
    try {
      _gpsSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          distanceFilter: 2,
        ),
      ).listen((pos) {
        if (!mounted || !_isNavigating) return;
        if (_lastGpsPos != null) {
          final dist = Geolocator.distanceBetween(
            _lastGpsPos!.latitude,
            _lastGpsPos!.longitude,
            pos.latitude,
            pos.longitude,
          );
          if (dist >= 1.5 && dist <= 35) {
            _onMovementDetected(dist);
          }
        }
        _lastGpsPos = pos;
      }, onError: (_) {});
    } catch (_) {}
  }

  void _onMovementDetected(double deltaMeters) {
    final dest = _selectedDestination;
    if (dest == null || !_isNavigating) return;
    final steps = dest.steps;
    if (_currentStepIdx >= steps.length) return;

    // Animate 3D road ONLY while actually walking; pause automatically 2.2s after stopping!
    if (!_walkAnim.isAnimating) {
      _walkAnim.repeat();
    }
    _idlePauseTimer?.cancel();
    _idlePauseTimer = Timer(const Duration(milliseconds: 2200), () {
      if (mounted) {
        _walkAnim.stop();
        setState(() => _isCurrentlyWalking = false);
      }
    });

    final targetDist = steps[_currentStepIdx].distanceMeters.clamp(8, 120).toDouble();
    final nextWalked = _metersWalkedInStep + deltaMeters;

    if (nextWalked >= targetDist) {
      if (_currentStepIdx < steps.length - 1) {
        final nextIdx = _currentStepIdx + 1;
        setState(() {
          _isCurrentlyWalking = true;
          _currentStepIdx = nextIdx;
          _metersWalkedInStep = 0;
        });
        if (_audioEnabled) {
          IndoorNavigationBridge.speakBangla(steps[nextIdx].instruction);
        }
      } else {
        // Reached destination!
        setState(() {
          _isCurrentlyWalking = false;
          _metersWalkedInStep = targetDist;
        });
        _walkAnim.stop();
        if (_audioEnabled) {
          IndoorNavigationBridge.speakBangla(
            'অভিনন্দন! আপনি আপনার গন্তব্য ${dest.name}-এ পৌঁছে গেছেন।',
          );
        }
      }
    } else {
      setState(() {
        _isCurrentlyWalking = true;
        _metersWalkedInStep = nextWalked;
      });
    }
  }

  void _stopNavigation({bool silent = false}) {
    _stepSub?.cancel();
    _stepSub = null;
    _gpsSub?.cancel();
    _gpsSub = null;
    _idlePauseTimer?.cancel();
    _idlePauseTimer = null;
    _walkAnim.stop();
    IndoorNavigationBridge.stopSpeaking();
    if (!silent && mounted) {
      setState(() {
        _isNavigating = false;
        _isCurrentlyWalking = false;
        _metersWalkedInStep = 0;
      });
    }
  }

  void _openStartPointPickerSheet(HospitalWayfinderRepository repo) {
    final typeCtrl = TextEditingController();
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
          final q = typeCtrl.text.trim();
          final options = repo.allStartPoints.where((opt) {
            if (q.isEmpty) return true;
            return opt.toLowerCase().contains(q.toLowerCase());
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
                  'বর্তমান অবস্থান (কোথায় আছেন?)',
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: ctx.textPrimary),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: typeCtrl,
                  onChanged: (_) => setModalState(() {}),
                  decoration: InputDecoration(
                    hintText: 'লিখুন বা নিচ থেকে বাছুন (যেমন: ওটি গেট)...',
                    prefixIcon: const Icon(Icons.my_location_rounded, color: Color(0xFF10B981)),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.mic_rounded, color: AppColors.accent),
                      onPressed: () async {
                        final spoken = await VoiceInputSheet.dictateText(
                          ctx,
                          title: 'আপনি এখন কোথায় আছেন বলুন',
                          exampleHint: 'যেমন: মেইন গেট, জরুরি বিভাগ, ২ নম্বর লিফট',
                          fieldHint: 'Current location inside hospital in Bangla',
                          samplePhrases: const ['মেইন গেট', 'জরুরি বিভাগ'],
                        );
                        if (spoken != null && spoken.trim().isNotEmpty) {
                          setModalState(() => typeCtrl.text = spoken.trim());
                        }
                      },
                    ),
                    filled: true,
                    fillColor: ctx.subtleBg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                if (q.isNotEmpty && !repo.allStartPoints.any((o) => o.toLowerCase() == q.toLowerCase())) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: const Color(0xFF10B981)),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text('“$q” ড্রপডাউনে যুক্ত করে সিলেক্ট করুন'),
                      onPressed: () async {
                        await repo.addCustomStartPoint(q);
                        if (ctx.mounted) Navigator.pop(ctx);
                        setState(() => _selectedStartPoint = q);
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: options.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final opt = options[i];
                      final isAuto = opt == 'আমার বর্তমান লোকেশন (অটো)';
                      return ListTile(
                        dense: true,
                        leading: Icon(
                          isAuto ? Icons.gps_fixed_rounded : Icons.place_outlined,
                          color: const Color(0xFF10B981),
                          size: 20,
                        ),
                        title: Text(
                          isAuto && _gpsLabel != null ? _gpsLabel! : opt,
                          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: ctx.textPrimary),
                        ),
                        onTap: () {
                          Navigator.pop(ctx);
                          setState(() => _selectedStartPoint = opt);
                          if (isAuto) _detectCurrentLocationAuto();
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

  void _openDestinationPickerSheet(HospitalWayfinderRepository repo, List<HospitalPlace> places) {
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
          final q = queryCtrl.text.trim();
          final qLower = q.toLowerCase();
          final filtered = places.where((p) {
            if (qLower.isEmpty) return true;
            return '${p.name} ${p.wardNumber} ${p.building} ${p.floorLabel} ${p.category}'
                .toLowerCase()
                .contains(qLower);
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
                  'গন্তব্য নির্বাচন করুন (কোথায় যেতে চান?)',
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: ctx.textPrimary),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: queryCtrl,
                  autofocus: true,
                  onChanged: (_) => setModalState(() {}),
                  decoration: InputDecoration(
                    hintText: 'লিখুন বা বলুন: ওয়ার্ড ৩০, জরুরি, ICU, শিশু...',
                    prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF0284C7)),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.mic_rounded, color: AppColors.accent),
                      onPressed: () async {
                        final spoken = await VoiceInputSheet.dictateText(
                          ctx,
                          title: 'কোথায় যেতে চান বলুন',
                          exampleHint: 'যেমন: ৩০ নম্বর ওয়ার্ড, জরুরি বিভাগ, ICU',
                          fieldHint: 'Hospital ward or department in Bangla',
                          samplePhrases: const ['৩০ নম্বর ওয়ার্ড', 'জরুরি বিভাগ'],
                        );
                        if (spoken != null && spoken.trim().isNotEmpty) {
                          setModalState(() => queryCtrl.text = spoken.trim());
                        }
                      },
                    ),
                    filled: true,
                    fillColor: ctx.subtleBg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                if (q.isNotEmpty && filtered.isEmpty) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0284C7)),
                      icon: const Icon(Icons.add_location_alt_rounded, size: 18),
                      label: Text('“$q” ড্রপডাউনে যুক্ত করে গন্তব্য করুন'),
                      onPressed: () async {
                        final user = context.read<AuthRepository>().currentUser;
                        final created = await repo.addTypedDestination(
                          hospitalName: _selectedHospital,
                          typedName: q,
                          startGate: _selectedStartPoint,
                          submittedByUid: user?.id ?? 'guest',
                          submittedByName: user?.displayName ?? 'ইউজার',
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        setState(() {
                          _selectedDestination = created;
                          _currentStepIdx = 0;
                        });
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 320),
                  child: ListView.separated(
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
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: ctx.textPrimary),
                        ),
                        subtitle: Text(
                          '${p.building} • ${p.floorLabel}',
                          style: TextStyle(fontSize: 11.5, color: ctx.textSecondary),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFF0284C7)),
                        onTap: () {
                          Navigator.pop(ctx);
                          setState(() {
                            _selectedDestination = p;
                            _currentStepIdx = 0;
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

  void _openStepsPreviewSheet(HospitalPlace dest) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: context.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.grey.shade400, borderRadius: BorderRadius.circular(4)),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '${dest.name} — সম্পূর্ণ পথের ধাপসমূহ',
              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: ctx.textPrimary),
            ),
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 360),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: dest.steps.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final s = dest.steps[i];
                  return Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: ctx.subtleBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 13,
                          backgroundColor: const Color(0xFF0284C7),
                          child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(s.instruction, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: ctx.textPrimary)),
                              if (s.landmark.isNotEmpty)
                                Text('চিহ্ন: ${s.landmark}', style: TextStyle(fontSize: 11.5, color: ctx.textSecondary)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openStepCorrectionSheet(HospitalPlace place, int stepIndex) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: context.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => _StepCorrectionReviewSheet(
        place: place,
        stepIndex: stepIndex,
      ),
    );
  }

  void _openContributeSheet() {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: context.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => _ContributeHospitalPlaceSheet(defaultHospital: _selectedHospital),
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
      _currentStepIdx = 0;
    }

    final dest = _selectedDestination;

    return PopScope(
      canPop: !_isNavigating,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isNavigating) {
          _stopNavigation();
        }
      },
      child: Scaffold(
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
            _isNavigating
                ? context.tr('লাইভ ওয়ার্ড গাইড', 'Live Ward Guide')
                : context.tr('হাসপাতাল ওয়ার্ড নেভিগেটর', 'Hospital Ward Navigator'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 17.5, fontWeight: FontWeight.w800),
          ),
          actions: _isNavigating
              ? [
                  IconButton(
                    icon: Icon(_audioEnabled ? Icons.volume_up_rounded : Icons.volume_off_rounded),
                    tooltip: 'বাংলা অডিও গাইড অন/অফ',
                    onPressed: () {
                      setState(() => _audioEnabled = !_audioEnabled);
                      if (!_audioEnabled) {
                        IndoorNavigationBridge.stopSpeaking();
                      } else if (dest != null && dest.steps.isNotEmpty) {
                        IndoorNavigationBridge.speakBangla(
                          dest.steps[_currentStepIdx.clamp(0, dest.steps.length - 1)].instruction,
                        );
                      }
                    },
                  ),
                ]
              : null,
        ),
        body: _isNavigating && dest != null
            ? _buildLiveNavigationBody(dest)
            : _buildSetupAndOverviewBody(repo, hospitals, places, dest),
      ),
    );
  }

  /// STATE 1: Clean Google-Maps Setup + Static Route Overview (No auto-playing animation!)
  Widget _buildSetupAndOverviewBody(
    HospitalWayfinderRepository repo,
    List<String> hospitals,
    List<HospitalPlace> places,
    HospitalPlace? dest,
  ) {
    final totalMeters = dest == null
        ? 0
        : dest.steps.fold<int>(0, (acc, s) => acc + s.distanceMeters);
    final estMins = math.max(1, (totalMeters / 55).ceil());

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
            children: [
              // 1. Hospital Dropdown
              Text(
                'হাসপাতাল নির্বাচন করুন',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: context.textSecondary),
              ),
              const SizedBox(height: 5),
              Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: context.cardBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: context.borderCol),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedHospital,
                    isExpanded: true,
                    icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF0284C7)),
                    items: hospitals
                        .map((h) => DropdownMenuItem(
                              value: h,
                              child: Row(
                                children: [
                                  const Icon(Icons.local_hospital_rounded, color: Color(0xFFDC2626), size: 18),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      h,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: context.textPrimary),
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
                        _currentStepIdx = 0;
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 2. FROM Box (Clear Label + Auto GPS + Dropdown + Write + Voice)
              Text(
                '🟢 বর্তমান অবস্থান (আপনি এখন কোথায় আছেন?)',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: context.textPrimary),
              ),
              const SizedBox(height: 6),
              InkWell(
                onTap: () => _openStartPointPickerSheet(repo),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(
                    color: context.cardBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF10B981), width: 1.3),
                  ),
                  child: Row(
                    children: [
                      _isDetectingGps
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.my_location_rounded, color: Color(0xFF10B981), size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _selectedStartPoint == 'আমার বর্তমান লোকেশন (অটো)' && _gpsLabel != null
                              ? _gpsLabel!
                              : _selectedStartPoint,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: context.textPrimary),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.arrow_drop_down_rounded, color: Color(0xFF10B981)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 3. TO Box (Clear Label + 2-Line No-Truncation Display + Dropdown + Write + Voice)
              Text(
                '🔴 গন্তব্য (কোথায় যেতে চান?)',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: context.textPrimary),
              ),
              const SizedBox(height: 6),
              InkWell(
                onTap: () => _openDestinationPickerSheet(repo, places),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(
                    color: context.isDark ? context.cardBg : const Color(0xFFF0F9FF),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF0284C7), width: 1.5),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.location_on_rounded, color: Color(0xFFEF4444), size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: dest == null
                            ? Text(
                                'ওয়ার্ড, জরুরি, ICU বা বিভাগ সিলেক্ট/লিখুন...',
                                style: TextStyle(fontSize: 13.5, color: context.textMuted),
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    dest.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                      color: context.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${dest.building} • ${dest.floorLabel}',
                                    style: TextStyle(fontSize: 12, color: context.textSecondary, fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.arrow_drop_down_rounded, color: Color(0xFF0284C7)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // 4. Static Route Overview Card (Google Maps style BEFORE tapping Start!)
              if (dest != null)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: context.cardBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: context.borderCol),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0284C7).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.directions_walk_rounded, size: 16, color: Color(0xFF0284C7)),
                                const SizedBox(width: 4),
                                Text(
                                  '$estMins মিনিট (~$totalMeters মিটার)',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0284C7),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${dest.steps.length}টি ধাপ • ${dest.floorLabel}',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.textSecondary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        dest.steps.isNotEmpty ? dest.steps.first.instruction : '',
                        style: TextStyle(fontSize: 13, height: 1.4, color: context.textPrimary),
                      ),
                      const SizedBox(height: 14),
                      // Google-Maps-Style Start + Steps Buttons
                      Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: SizedBox(
                              height: 48,
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF0284C7),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                icon: const Icon(Icons.navigation_rounded, size: 20),
                                label: const Text(
                                  'যাত্রা শুরু করুন',
                                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                                ),
                                onPressed: _startLiveNavigation,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 2,
                            child: SizedBox(
                              height: 48,
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF0284C7),
                                  side: const BorderSide(color: Color(0xFF0284C7)),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                icon: const Icon(Icons.list_alt_rounded, size: 18),
                                label: const Text('ধাপ দেখুন', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                                onPressed: () => _openStepsPreviewSheet(dest),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '🔊 যাত্রা শুরু করলে আপনি হাঁটার সাথে সাথে অটোমেটিক ৩D রোড এগোবে ও বাংলায় অডিও গাইড করবে।',
                        style: TextStyle(fontSize: 11.5, color: context.textSecondary),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: context.cardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: context.borderCol),
                  ),
                  child: const Text(
                    'এই হাসপাতালের ওয়ার্ড তথ্য এখনো নেই। উপরের গন্তব্য বক্সে ওয়ার্ডের নাম লিখুন অথবা নিচে "+ তথ্য যোগ করুন" চাপুন।',
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          ),
        ),

        // Clean Bottom Community Contribution Strip
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: context.cardBg,
              border: Border(top: BorderSide(color: context.borderCol)),
            ),
            child: Row(
              children: [
                const Icon(Icons.add_location_alt_rounded, color: Color(0xFF0284C7), size: 19),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'নতুন ওয়ার্ড বা পথের তথ্য যুক্ত করতে চান?',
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
                  onPressed: _openContributeSheet,
                  child: const Text('+ তথ্য যোগ করুন', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// STATE 2: Live Walking 3D Navigation (Advances via Step Detector + GPS, speaks Bangla Audio, lets user edit/review wrong turns!)
  Widget _buildLiveNavigationBody(HospitalPlace dest) {
    final steps = dest.steps;
    final safeIdx = _currentStepIdx.clamp(0, steps.length - 1);
    final activeStep = steps[safeIdx];
    final remainingMeters = math.max(0, (activeStep.distanceMeters - _metersWalkedInStep).round());

    return Stack(
      children: [
        // 3D Perspective Road Canvas (animates ONLY while walking!)
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _walkAnim,
            builder: (_, __) => CustomPaint(
              painter: _Hospital3DRoadPainter(
                progress: _walkAnim.value,
                direction: activeStep.direction,
                floorLabel: activeStep.floorLabel,
                destinationShort: dest.wardNumber.isNotEmpty ? 'ওয়ার্ড ${dest.wardNumber}' : dest.name,
                isDark: context.isDark,
              ),
            ),
          ),
        ),

        // Top Live Turn Instruction + Remaining Distance + Audio Replay
        Positioned(
          top: 12,
          left: 12,
          right: 12,
          child: Container(
            padding: const EdgeInsets.all(14),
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
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(_directionIcon(activeStep.direction), color: Colors.white, size: 30),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF59E0B),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'আরো ~$remainingMeters মিটার • ${activeStep.floorLabel}',
                              style: const TextStyle(
                                color: Color(0xFF111827),
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          const Spacer(),
                          InkWell(
                            onTap: () => IndoorNavigationBridge.speakBangla(activeStep.instruction),
                            child: const Icon(Icons.replay_rounded, color: Colors.white, size: 20),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        activeStep.instruction,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          height: 1.32,
                        ),
                      ),
                      if (activeStep.landmark.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          'চিহ্ন: ${activeStep.landmark}',
                          style: const TextStyle(color: Color(0xFFBAE6FD), fontSize: 11.5),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // Bottom Live Status + Correction/Review + Exit Bar (NO manual "Next/Prev Step" buttons!)
        Positioned(
          left: 12,
          right: 12,
          bottom: 12,
          child: SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.cardBg.withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.borderCol),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.16),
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
                      Icon(
                        _isCurrentlyWalking ? Icons.directions_walk_rounded : Icons.accessibility_new_rounded,
                        size: 18,
                        color: _isCurrentlyWalking ? const Color(0xFF10B981) : const Color(0xFFF59E0B),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _isCurrentlyWalking
                              ? 'হাঁটা শনাক্ত হয়েছে — অটো গাইড চলছে (ধাপ ${safeIdx + 1}/${steps.length})'
                              : 'হাঁটা শুরু করুন — পা বাড়ালেই ৩D রোড ও অডিও অটো এগোবে',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: context.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      SizedBox(
                        height: 42,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFEF4444),
                            side: const BorderSide(color: Color(0xFFEF4444)),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          icon: const Icon(Icons.close_rounded, size: 17),
                          label: const Text('বন্ধ', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                          onPressed: _stopNavigation,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SizedBox(
                          height: 42,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFFFEF3C7),
                              foregroundColor: const Color(0xFFB45309),
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                            ),
                            icon: const Icon(Icons.edit_location_alt_rounded, size: 17),
                            label: const Text(
                              'ভুল পথ? সংশোধন / রিভিউ',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                            ),
                            onPressed: () => _openStepCorrectionSheet(dest, safeIdx),
                          ),
                        ),
                      ),
                      if (activeStep.direction == 'stairs_up' || activeStep.direction == 'lift_up') ...[
                        const SizedBox(width: 8),
                        SizedBox(
                          height: 42,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF10B981),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                            ),
                            onPressed: () => _onMovementDetected(activeStep.distanceMeters.toDouble()),
                            child: const Text('তলায় উঠেছি', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5)),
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
      ],
    );
  }
}

/// Live Navigation Route Correction & Landmark-Facing Review Sheet
/// (e.g., "ওটির সামনে দাঁড়িয়ে মুখ করে হাতের ডানে / পূর্ব দিকে / ওয়ার্ড ৩০ লেখা বোর্ডের দিকে মুখ করে হাতের বামে").
class _StepCorrectionReviewSheet extends StatefulWidget {
  final HospitalPlace place;
  final int stepIndex;

  const _StepCorrectionReviewSheet({
    required this.place,
    required this.stepIndex,
  });

  @override
  State<_StepCorrectionReviewSheet> createState() =>
      _StepCorrectionReviewSheetState();
}

class _StepCorrectionReviewSheetState extends State<_StepCorrectionReviewSheet> {
  final _landmarkCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  String _selectedDirection = 'হাতের ডানে';
  bool _isSaving = false;

  static const List<String> _directionChoices = [
    'হাতের ডানে',
    'হাতের বামে',
    'সোজা সামনে',
    'পূর্ব দিকে',
    'পশ্চিম দিকে',
    'উত্তর দিকে',
    'দক্ষিণ দিকে',
    'সিঁড়ি দিয়ে উপরে',
    'লিফট দিয়ে উপরে',
  ];

  @override
  void dispose() {
    _landmarkCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _dictateCorrection() async {
    final spoken = await VoiceInputSheet.dictateText(
      context,
      title: 'সঠিক দিক ও চিহ্ন মুখে বলুন',
      exampleHint: 'যেমন: ওটির সামনে দাঁড়িয়ে মুখ করে হাতের ডানে অথবা ওয়ার্ড ৩০ বোর্ডের দিকে মুখ করে হাতের বামে',
      fieldHint: 'Bangla indoor hospital landmark facing direction correction',
      samplePhrases: const [
        'ওটির সামনে দাঁড়িয়ে মুখ করে হাতের ডানে গেলেই ৩০ নম্বর ওয়ার্ড',
        'ওয়ার্ড ৩০ লেখা বোর্ডের দিকে মুখ করে হাতের বামে সিঁড়ি',
      ],
    );
    if (spoken != null && spoken.trim().isNotEmpty && mounted) {
      setState(() => _noteCtrl.text = spoken.trim());
    }
  }

  Future<void> _submit() async {
    final user = context.read<AuthRepository>().currentUser;
    setState(() => _isSaving = true);
    try {
      await context.read<HospitalWayfinderRepository>().submitStepCorrection(
            place: widget.place,
            stepIndex: widget.stepIndex,
            correctedDirectionLabel: _selectedDirection,
            facingLandmark: _landmarkCtrl.text,
            detailNote: _noteCtrl.text,
            submittedByUid: user?.id ?? 'guest',
            submittedByName: user?.displayName ?? 'কমিউনিটি গাইড',
            submittedByPhone: user?.phoneNumber ?? '',
          );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('ধন্যবাদ! আপনার পথ সংশোধন/রিভিউ যাচাইয়ের জন্য পাঠানো হয়েছে। অ্যাপ্রুভ হলেই সবাই সঠিক পথ পাবে!'),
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
                decoration: BoxDecoration(color: Colors.grey.shade400, borderRadius: BorderRadius.circular(4)),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'পথ সংশোধন / রিভিউ দিন (ধাপ ${widget.stepIndex + 1})',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: context.textPrimary),
            ),
            const SizedBox(height: 4),
            Text(
              'কোনো জায়গার দিকে মুখ করে হাতের ডান/বাম অথবা পূর্ব-পশ্চিম-উত্তর-দক্ষিণ উল্লেখ করলে নতুন মানুষ সহজেই চিনতে পারবে।',
              style: TextStyle(fontSize: 12, color: context.textSecondary),
            ),
            const SizedBox(height: 12),
            Text('সঠিক দিক কোনটি?', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textPrimary)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _directionChoices.map((d) {
                final selected = _selectedDirection == d;
                return ChoiceChip(
                  visualDensity: VisualDensity.compact,
                  selected: selected,
                  selectedColor: const Color(0xFF0284C7),
                  label: Text(d, style: TextStyle(fontSize: 11.5, color: selected ? Colors.white : context.textPrimary)),
                  onSelected: (_) => setState(() => _selectedDirection = d),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            AppLabeledField(
              label: 'কোন জায়গা বা বোর্ডের দিকে মুখ করে? (পয়েন্ট-আউট)',
              child: TextField(
                controller: _landmarkCtrl,
                decoration: AppLabeledField.decoration(
                  hint: 'যেমন: ওটির সামনে মুখ করে / ওয়ার্ড ৩০ বোর্ডের দিকে মুখ করে',
                ),
              ),
            ),
            const SizedBox(height: 10),
            AppLabeledField(
              label: 'বিস্তারিত সংশোধন / রিভিউ (লিখুন বা 🎙️ বলুন)',
              child: TextField(
                controller: _noteCtrl,
                maxLines: 3,
                decoration: AppLabeledField.decoration(
                  hint: 'যেমন: এখানে ডান নয়, ওটির দিকে মুখ করে হাতের বামে ২০ কদম এগোলেই ওয়ার্ড ৩০',
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.mic_rounded, color: AppColors.accent),
                    onPressed: _dictateCorrection,
                  ),
                ),
              ),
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
                    : const Text('সংশোধন ও রিভিউ পাঠান', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 3D Perspective Road Canvas (animates ONLY while user is walking!).
class _Hospital3DRoadPainter extends CustomPainter {
  final double progress;
  final String direction;
  final String floorLabel;
  final String destinationShort;
  final bool isDark;

  const _Hospital3DRoadPainter({
    required this.progress,
    required this.direction,
    required this.floorLabel,
    required this.destinationShort,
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

    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? [const Color(0xFF0B1120), const Color(0xFF1E293B)]
            : [const Color(0xFFBAE6FD), const Color(0xFFE0F2FE)],
      ).createShader(Rect.fromLTWH(0, 0, w, horizonY + 20));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, horizonY + 20), skyPaint);

    final groundPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
            : [const Color(0xFFCBD5E1), const Color(0xFFE2E8F0)],
      ).createShader(Rect.fromLTWH(0, horizonY, w, h - horizonY));
    canvas.drawRect(Rect.fromLTWH(0, horizonY, w, h - horizonY), groundPaint);

    final wallPaintLeft = Paint()..color = isDark ? const Color(0xFF334155) : const Color(0xFFFFFFFF);
    final wallPaintRight = Paint()..color = isDark ? const Color(0xFF283548) : const Color(0xFFF1F5F9);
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

    final curbPaint = Paint()
      ..color = const Color(0xFF38BDF8)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(vanishX - 24, horizonY), Offset(w * 0.08, h), curbPaint);
    canvas.drawLine(Offset(vanishX + 24, horizonY), Offset(w * 0.92, h), curbPaint);

    const chevronCount = 7;
    for (int i = 0; i < chevronCount; i++) {
      final rawT = ((i / chevronCount) + progress) % 1.0;
      final depth = math.pow(rawT, 1.85).toDouble();
      final y = horizonY + (h - horizonY) * depth;
      final cx = vanishX + (w * 0.5 - vanishX) * depth;
      final halfW = (14 + 46 * depth);
      final chevH = (5 + 18 * depth);
      final alpha = (0.25 + 0.75 * (1.0 - (depth - 0.5).abs())).clamp(0.15, 0.95);

      final chevPaint = Paint()
        ..color = (direction == 'arrive' ? const Color(0xFF34D399) : const Color(0xFF38BDF8))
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

    final portalRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(vanishX, horizonY - 10), width: 124, height: 34),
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
        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: 116);
    tp.paint(canvas, Offset(vanishX - tp.width / 2, horizonY - 10 - tp.height / 2));

    final puckCenter = Offset(w * 0.5, h * 0.72);
    canvas.drawCircle(puckCenter, 24, Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.25));
    canvas.drawCircle(puckCenter, 18, Paint()..color = Colors.white);
    final arrowPath = Path()
      ..moveTo(puckCenter.dx, puckCenter.dy - 11)
      ..lineTo(puckCenter.dx + 9, puckCenter.dy + 8)
      ..lineTo(puckCenter.dx, puckCenter.dy + 4)
      ..lineTo(puckCenter.dx - 9, puckCenter.dy + 8)
      ..close();
    canvas.drawPath(arrowPath, Paint()..color = const Color(0xFF0284C7));
  }

  @override
  bool shouldRepaint(covariant _Hospital3DRoadPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.direction != direction ||
      oldDelegate.destinationShort != destinationShort;
}

/// Community Hospital Location Contribution Sheet (sends to Admin verification queue).
class _ContributeHospitalPlaceSheet extends StatefulWidget {
  final String defaultHospital;

  const _ContributeHospitalPlaceSheet({required this.defaultHospital});

  @override
  State<_ContributeHospitalPlaceSheet> createState() =>
      _ContributeHospitalPlaceSheetState();
}

class _ContributeHospitalPlaceSheetState
    extends State<_ContributeHospitalPlaceSheet> {
  late final TextEditingController _hospitalCtrl;
  final _nameCtrl = TextEditingController();
  final _wardNoCtrl = TextEditingController();
  final _buildingCtrl = TextEditingController(text: 'নতুন ভবন');
  final _routeCtrl = TextEditingController();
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
    _hospitalCtrl = TextEditingController(text: widget.defaultHospital);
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
      title: 'যাওয়ার পথ মুখে বলুন',
      exampleHint: 'যেমন: মেইন গেট দিয়ে ঢুকে ওটির দিকে মুখ করে হাতের ডানে ২ নম্বর সিঁড়ি দিয়ে ৩য় তলায় উঠুন',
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
                decoration: BoxDecoration(color: Colors.grey.shade400, borderRadius: BorderRadius.circular(4)),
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
                  label: Text(e.value, style: TextStyle(fontSize: 11.5, color: selected ? Colors.white : context.textPrimary)),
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
                  hint: 'মেইন গেট দিয়ে ঢুকে ওটির সামনে মুখ করে হাতের ডানে গিয়ে...',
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
