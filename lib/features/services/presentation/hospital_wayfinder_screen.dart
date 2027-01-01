import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart' hide Path;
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
  final MapController _mapController = MapController();
  Timer? _idlePauseTimer;
  StreamSubscription<int>? _stepSub;
  StreamSubscription<Position>? _gpsSub;
  StreamSubscription<double>? _headingSub;

  String _selectedHospital = HospitalWayfinderRepository.majorGovtHospitals.first;
  String _selectedStartPoint = 'আমার বর্তমান লোকেশন (অটো)';
  HospitalPlace? _selectedDestination;

  // Navigation Mode State
  bool _isNavigating = false;
  bool _use3DView = false; // Google Maps Real Map view by default, 1-tap toggle to 3D Human/Stairs view!
  int? _selectedFloorFilter; // null = All floors, 0 = G, 1 = 2nd, 2 = 3rd, 3 = 4th
  bool _isCurrentlyWalking = false;
  bool _audioEnabled = true;
  int _currentStepIdx = 0;
  double _metersWalkedInStep = 0;
  double _compassHeadingDeg = 0;
  Position? _lastGpsPos;
  DateTime? _lastStepDetectedAt;
  int _consecutiveSteps = 0;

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
      _headingSub = IndoorNavigationBridge.headingStream().listen((deg) {
        if (mounted) setState(() => _compassHeadingDeg = deg);
      });
    });
  }

  @override
  void dispose() {
    _stopNavigation(silent: true);
    _headingSub?.cancel();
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

    // 1. Listen to real-time Android Step Detector (require 2 consecutive steps within 1.8s so hand jitter never animates!)
    _stepSub?.cancel();
    _consecutiveSteps = 0;
    _lastStepDetectedAt = null;
    _stepSub = IndoorNavigationBridge.stepStream().listen((stepsDelta) {
      if (!mounted || !_isNavigating) return;
      final now = DateTime.now();
      if (_lastStepDetectedAt != null &&
          now.difference(_lastStepDetectedAt!).inMilliseconds <= 1800) {
        _consecutiveSteps += stepsDelta;
      } else {
        _consecutiveSteps = stepsDelta;
      }
      _lastStepDetectedAt = now;
      if (_consecutiveSteps >= 2) {
        _onMovementDetected(stepsDelta * 0.75);
      }
    });

    // 2. Listen to live GPS stream with strict indoor drift rejection (requires real walking speed >= 0.65 m/s & >= 6m)
    _gpsSub?.cancel();
    try {
      _gpsSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          distanceFilter: 6,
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
          // Reject indoor sitting GPS jitter: only count if real walking speed is detected
          if (pos.speed >= 0.65 && dist >= 6.0 && dist <= 30.0) {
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

  void _openContributeSheet({double? lat, double? lng}) {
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
        initialLat: lat,
        initialLng: lng,
      ),
    );
  }

  /// Generates a campus LatLng for a ward/place (uses saved pin coords or deterministic offset around hospital center).
  LatLng _coordsForPlace(HospitalPlace place, int index) {
    if (place.latitude != null && place.longitude != null) {
      return LatLng(place.latitude!, place.longitude!);
    }
    final (baseLat, baseLng) = HospitalWayfinderRepository.campusCenterFor(place.hospitalName);
    final angle = (index * 1.15) % (math.pi * 2);
    final radius = 0.00045 + (index % 3) * 0.00022;
    return LatLng(
      baseLat + math.sin(angle) * radius,
      baseLng + math.cos(angle) * radius,
    );
  }

  /// Reusable Google-Maps-Inspired real FlutterMap campus view with Blue Dot + Compass Cone,
  /// Ward Markers, Blue Route Polyline, Indoor Floor Picker (G / 2 / 3 / 4), and Long-Press Pin Drop!
  Widget _buildHospitalCampusMap({
    required List<HospitalPlace> allPlaces,
    required HospitalPlace? dest,
    required bool isNavigationMode,
  }) {
    final (centerLat, centerLng) =
        HospitalWayfinderRepository.campusCenterFor(_selectedHospital);
    final campusCenter = LatLng(centerLat, centerLng);
    final userPoint = _lastGpsPos != null
        ? LatLng(_lastGpsPos!.latitude, _lastGpsPos!.longitude)
        : LatLng(centerLat - 0.0006, centerLng - 0.0004);
    final startPoint = Geolocator.distanceBetween(
              userPoint.latitude,
              userPoint.longitude,
              campusCenter.latitude,
              campusCenter.longitude,
            ) <
            1200
        ? userPoint
        : LatLng(centerLat - 0.00055, centerLng - 0.00035);

    final visiblePlaces = _selectedFloorFilter == null
        ? allPlaces
        : allPlaces.where((p) => p.floorNumber == _selectedFloorFilter).toList();

    LatLng? destPoint;
    if (dest != null) {
      final idx = allPlaces.indexWhere((p) => p.id == dest.id);
      destPoint = _coordsForPlace(dest, idx < 0 ? 0 : idx);
    }

    final routePoints = <LatLng>[
      startPoint,
      if (destPoint != null) ...[
        LatLng(
          (startPoint.latitude + destPoint.latitude) / 2 + 0.00012,
          (startPoint.longitude + destPoint.longitude) / 2 - 0.00008,
        ),
        destPoint,
      ],
    ];

    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: destPoint ?? campusCenter,
            initialZoom: isNavigationMode ? 18.2 : 17.2,
            minZoom: 14,
            maxZoom: 19.5,
            onLongPress: (_, latLng) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('ম্যাপে পিন বসানো হয়েছে — এই জায়গার ওয়ার্ড/তথ্য যুক্ত করুন!'),
                  duration: Duration(seconds: 2),
                ),
              );
              _openContributeSheet(lat: latLng.latitude, lng: latLng.longitude);
            },
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.tolate.marketplace.tolate',
            ),
            if (routePoints.length >= 2)
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: routePoints,
                    strokeWidth: isNavigationMode ? 7.0 : 5.0,
                    color: const Color(0xFF1A73E8),
                    borderStrokeWidth: 2.0,
                    borderColor: Colors.white,
                  ),
                ],
              ),
            MarkerLayer(
              markers: [
                // Ward / Department Markers
                ...visiblePlaces.asMap().entries.map((entry) {
                  final p = entry.value;
                  final isSelected = dest != null && p.id == dest.id;
                  final pt = _coordsForPlace(p, allPlaces.indexOf(p));
                  return Marker(
                    point: pt,
                    width: isSelected ? 105 : 74,
                    height: isSelected ? 40 : 30,
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedDestination = p;
                          _currentStepIdx = 0;
                        });
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFFDC2626)
                                  : (p.category == 'emergency' || p.category == 'icu'
                                      ? const Color(0xFFEA580C)
                                      : const Color(0xFF0284C7)),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.white, width: 1.5),
                              boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
                            ),
                            child: Text(
                              p.wardNumber.isNotEmpty
                                  ? (p.category == 'ward' ? 'ওয়ার্ড ${p.wardNumber}' : p.wardNumber)
                                  : p.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                // Google Maps Blue Dot + Live Compass Heading Cone
                Marker(
                  point: startPoint,
                  width: 52,
                  height: 52,
                  child: Transform.rotate(
                    angle: _compassHeadingDeg * math.pi / 180.0,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                const Color(0xFF1A73E8).withValues(alpha: 0.35),
                                const Color(0xFF1A73E8).withValues(alpha: 0.0),
                              ],
                            ),
                          ),
                        ),
                        const Positioned(
                          top: 4,
                          child: Icon(Icons.navigation_rounded, size: 16, color: Color(0xFF1A73E8)),
                        ),
                        Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A73E8),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2.5),
                            boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),

        // Right-side Google Maps Indoor Floor Picker (সব | G | ২ | ৩ | ৪) + Recenter
        Positioned(
          right: 10,
          top: isNavigationMode ? 148 : 10,
          child: Column(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: context.cardBg.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6)],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _floorChipButton('সব', null),
                    _floorChipButton('G', 0),
                    _floorChipButton('২', 1),
                    _floorChipButton('৩', 2),
                    _floorChipButton('৪', 3),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              FloatingActionButton.small(
                heroTag: isNavigationMode ? 'nav_recenter' : 'setup_recenter',
                backgroundColor: context.cardBg,
                foregroundColor: const Color(0xFF1A73E8),
                onPressed: () {
                  _mapController.move(destPoint ?? campusCenter, 18.0);
                },
                child: const Icon(Icons.my_location_rounded, size: 20),
              ),
            ],
          ),
        ),

        if (!isNavigationMode)
          Positioned(
            left: 10,
            bottom: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'ম্যাপে চেপে ধরলে নতুন ওয়ার্ড পিন করতে পারবেন',
                style: TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w600),
              ),
            ),
          ),
      ],
    );
  }

  Widget _floorChipButton(String label, int? floorValue) {
    final selected = _selectedFloorFilter == floorValue;
    return InkWell(
      onTap: () => setState(() => _selectedFloorFilter = floorValue),
      child: Container(
        width: 34,
        height: 30,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF1A73E8) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: selected ? Colors.white : context.textPrimary,
          ),
        ),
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
          iconTheme: const IconThemeData(color: Colors.white),
          actionsIconTheme: const IconThemeData(color: Colors.white),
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
              const SizedBox(height: 14),

              // 3.5 Google-Maps-Style Live Campus Map Preview + Indoor Floor Picker + Long-Press Pin Drop
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  height: 205,
                  decoration: BoxDecoration(
                    border: Border.all(color: context.borderCol),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: _buildHospitalCampusMap(
                    allPlaces: places,
                    dest: dest,
                    isNavigationMode: false,
                  ),
                ),
              ),
              const SizedBox(height: 14),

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

  /// STATE 2: Google-Maps-Inspired Live Navigation:
  /// - Dark Green Google Maps Navigation HUD (#0F5338) with "Then (এরপর)" next-step preview
  /// - Real Campus Map (Blue Dot + Live Compass Heading Cone + Blue Polyline + Floor Picker)
  ///   with 1-tap toggle to 3D Human Walker & 3D Stairs View
  /// - Bottom Google Maps ETA Card + Re-route ("পথ হারিয়েছি") + Wrong Turn Correction/Review
  Widget _buildLiveNavigationBody(HospitalPlace dest) {
    final repo = context.watch<HospitalWayfinderRepository>();
    final allPlaces = repo.placesForHospital(_selectedHospital);
    final steps = dest.steps;
    final safeIdx = _currentStepIdx.clamp(0, steps.length - 1);
    final activeStep = steps[safeIdx];
    final nextStep = (safeIdx + 1 < steps.length) ? steps[safeIdx + 1] : null;
    final remainingStepMeters = math.max(0, (activeStep.distanceMeters - _metersWalkedInStep).round());
    final totalRemainingMeters = remainingStepMeters +
        steps.skip(safeIdx + 1).fold<int>(0, (acc, s) => acc + s.distanceMeters);
    final remainingMins = math.max(1, (totalRemainingMeters / 55).ceil());

    return Stack(
      children: [
        // Background: Real Google-Maps-Style Campus Map OR 3D Human/Stairs View
        Positioned.fill(
          child: _use3DView || activeStep.direction == 'stairs_up'
              ? AnimatedBuilder(
                  animation: _walkAnim,
                  builder: (_, __) => CustomPaint(
                    painter: _Hospital3DRoadPainter(
                      progress: _walkAnim.value,
                      isWalking: _isCurrentlyWalking,
                      direction: activeStep.direction,
                      turnAngle: activeStep.turnAngle,
                      floorLabel: activeStep.floorLabel,
                      destinationShort: dest.wardNumber.isNotEmpty ? 'ওয়ার্ড ${dest.wardNumber}' : dest.name,
                      isDark: context.isDark,
                    ),
                  ),
                )
              : _buildHospitalCampusMap(
                  allPlaces: allPlaces,
                  dest: dest,
                  isNavigationMode: true,
                ),
        ),

        // Top Google Maps Dark-Green (#0F5338) Turn-by-Turn Banner + "এরপর (Then)" Strip
        Positioned(
          top: 10,
          left: 12,
          right: 12,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F5338),
                  borderRadius: BorderRadius.vertical(
                    top: const Radius.circular(16),
                    bottom: Radius.circular(nextStep == null ? 16 : 0),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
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
                        color: Colors.white.withValues(alpha: 0.16),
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
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF59E0B),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '$remainingStepMeters মিটার • ${activeStep.floorLabel}',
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
                          const SizedBox(height: 5),
                          Text(
                            activeStep.instruction,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              height: 1.3,
                            ),
                          ),
                          if (activeStep.landmark.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              'চিহ্ন: ${activeStep.landmark}',
                              style: const TextStyle(color: Color(0xFFA7F3D0), fontSize: 11.5),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (nextStep != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: const BoxDecoration(
                    color: Color(0xFF0A3D29),
                    borderRadius: BorderRadius.vertical(bottom: Radius.circular(14)),
                  ),
                  child: Row(
                    children: [
                      const Text(
                        'এরপর:',
                        style: TextStyle(color: Color(0xFFA7F3D0), fontSize: 11.5, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(width: 6),
                      Icon(_directionIcon(nextStep.direction), color: Colors.white, size: 15),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          '${nextStep.instruction} (${nextStep.floorLabel})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),

        // Left-side 1-Tap Map <-> 3D Human/Stairs View Toggle Pill
        Positioned(
          left: 12,
          bottom: 150,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: _use3DView ? const Color(0xFF0284C7) : context.cardBg,
              foregroundColor: _use3DView ? Colors.white : context.textPrimary,
              elevation: 4,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
            icon: Icon(_use3DView ? Icons.map_rounded : Icons.view_in_ar_rounded, size: 17),
            label: Text(
              _use3DView ? 'ম্যাপ ভিউ' : '৩D হিউম্যান ভিউ',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            ),
            onPressed: () => setState(() => _use3DView = !_use3DView),
          ),
        ),

        // Bottom Google Maps White ETA Card + Re-route + Correction/Review + Exit
        Positioned(
          left: 12,
          right: 12,
          bottom: 12,
          child: SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.cardBg.withValues(alpha: 0.96),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: context.borderCol),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Text(
                        '$remainingMins মিনিট',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF0F5338),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '($totalRemainingMeters মি. বাকি) • ${_isCurrentlyWalking ? 'হাঁটা চলছে' : 'স্থির আছেন'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.textSecondary),
                        ),
                      ),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        icon: const Icon(Icons.alt_route_rounded, size: 15),
                        label: const Text('রি-রুট', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
                        onPressed: () {
                          _stopNavigation();
                          _openStartPointPickerSheet(repo);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      SizedBox(
                        height: 40,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFEF4444),
                            side: const BorderSide(color: Color(0xFFEF4444)),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          icon: const Icon(Icons.close_rounded, size: 16),
                          label: const Text('বন্ধ', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                          onPressed: _stopNavigation,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SizedBox(
                          height: 40,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFFFEF3C7),
                              foregroundColor: const Color(0xFFB45309),
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                            ),
                            icon: const Icon(Icons.edit_location_alt_rounded, size: 16),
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
                          height: 40,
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
  String _selectedDirection = '↱ ডানে মোড় (৯০°)';
  bool _isSaving = false;

  static const List<String> _directionChoices = [
    '↑ সোজা (০°)',
    '↗ হালকা ডানে (৩০°)',
    '↱ ডানে মোড় (৯০°)',
    '↖ হালকা বামে (৩০°)',
    '↰ বামে মোড় (৯০°)',
    '↩ পেছনে ঘুরুন (১৮০°)',
    '🪜 সিঁড়ি দিয়ে উপরে',
    '🛗 লিফট দিয়ে উপরে',
    'পূর্ব দিকে',
    'পশ্চিম দিকে',
    'উত্তর দিকে',
    'দক্ষিণ দিকে',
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

/// 3D Perspective Road + 3D Stairs + 90°/30° Turns + Animated 3D Walking Human Character.
/// Animates ONLY while `isWalking == true` (100% static when standing still!).
class _Hospital3DRoadPainter extends CustomPainter {
  final double progress;
  final bool isWalking;
  final String direction;
  final int turnAngle;
  final String floorLabel;
  final String destinationShort;
  final bool isDark;

  const _Hospital3DRoadPainter({
    required this.progress,
    required this.isWalking,
    required this.direction,
    required this.turnAngle,
    required this.floorLabel,
    required this.destinationShort,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final horizonY = h * 0.34;
    final isStairs = direction == 'stairs_up';
    final isRight90 = direction == 'right' || turnAngle >= 75;
    final isLeft90 = direction == 'left' || turnAngle <= -75;
    final isRight30 = direction == 'slight_right' || (turnAngle > 10 && turnAngle < 75);
    final isLeft30 = direction == 'slight_left' || (turnAngle < -10 && turnAngle > -75);

    final curveShift = isRight90
        ? w * 0.22
        : isLeft90
            ? -w * 0.22
            : isRight30
                ? w * 0.12
                : isLeft30
                    ? -w * 0.12
                    : 0.0;
    final vanishX = w * 0.5 + curveShift;

    // 1. Ceiling / Sky Gradient
    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? [const Color(0xFF0B1120), const Color(0xFF1E293B)]
            : [const Color(0xFFBAE6FD), const Color(0xFFE0F2FE)],
      ).createShader(Rect.fromLTWH(0, 0, w, horizonY + 24));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, horizonY + 24), skyPaint);

    // 2. Floor / Ground Plane
    final groundPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
            : [const Color(0xFFCBD5E1), const Color(0xFFE2E8F0)],
      ).createShader(Rect.fromLTWH(0, horizonY, w, h - horizonY));
    canvas.drawRect(Rect.fromLTWH(0, horizonY, w, h - horizonY), groundPaint);

    if (isStairs) {
      _draw3DStairsScene(canvas, w, h, horizonY);
    } else {
      _draw3DRoadScene(
        canvas,
        w,
        h,
        horizonY,
        vanishX,
        isRight90: isRight90,
        isLeft90: isLeft90,
        isRight30: isRight30,
        isLeft30: isLeft30,
      );
    }

    // 3. Horizon Portal Signboard
    final portalX = isStairs ? w * 0.5 : vanishX;
    final portalRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(portalX, horizonY - 12), width: 138, height: 34),
      const Radius.circular(10),
    );
    final portalColor = direction == 'arrive'
        ? const Color(0xFF10B981)
        : (isStairs || direction == 'lift_up')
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
        : isStairs
            ? '🪜 সিঁড়ি → $floorLabel'
            : direction == 'lift_up'
                ? '🛗 লিফট → $floorLabel'
                : isRight90
                    ? '↱ ডানে ৯০° মোড়'
                    : isLeft90
                        ? '↰ বামে ৯০° মোড়'
                        : isRight30
                            ? '↗ হালকা ডানে ৩০°'
                            : isLeft30
                                ? '↖ হালকা বামে ৩০°'
                                : '↑ সোজা এগোন';

    final tp = TextPainter(
      text: TextSpan(
        text: portalLabel,
        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: 130);
    tp.paint(canvas, Offset(portalX - tp.width / 2, horizonY - 12 - tp.height / 2));

    // 4. 3D Walking Human Character (stands still when idle, walks/climbs stairs smoothly when moving!)
    _draw3DHuman(
      canvas,
      center: Offset(w * 0.5, h * 0.72),
      walkPhase: isWalking ? progress * math.pi * 2 : 0.0,
      isWalking: isWalking,
      isClimbingStairs: isStairs,
    );
  }

  /// Renders a realistic 3D perspective staircase ascending toward the upper floor with side handrails.
  void _draw3DStairsScene(Canvas canvas, double w, double h, double horizonY) {
    final topY = horizonY + 8;
    final bottomY = h;
    final topHalfW = w * 0.16;
    final bottomHalfW = w * 0.44;
    const stepCount = 11;
    final animShift = isWalking ? progress : 0.0;

    // Stairwell Side Walls
    final wallPaint = Paint()..color = isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9);
    final leftWall = Path()
      ..moveTo(0, horizonY - 24)
      ..lineTo(w * 0.5 - topHalfW, topY)
      ..lineTo(w * 0.5 - bottomHalfW, bottomY)
      ..lineTo(0, bottomY)
      ..close();
    final rightWall = Path()
      ..moveTo(w, horizonY - 24)
      ..lineTo(w * 0.5 + topHalfW, topY)
      ..lineTo(w * 0.5 + bottomHalfW, bottomY)
      ..lineTo(w, bottomY)
      ..close();
    canvas.drawPath(leftWall, wallPaint);
    canvas.drawPath(rightWall, wallPaint);

    // 3D Ascending Stair Steps (Tread + Riser shading)
    for (int i = 0; i < stepCount; i++) {
      final rawT = ((i + animShift) / stepCount).clamp(0.0, 1.0);
      final rawNext = ((i + 1 + animShift) / stepCount).clamp(0.0, 1.0);
      final d0 = math.pow(rawT, 1.45).toDouble();
      final d1 = math.pow(rawNext, 1.45).toDouble();

      final y0 = topY + (bottomY - topY) * d0;
      final y1 = topY + (bottomY - topY) * d1;
      final midY = y0 + (y1 - y0) * 0.55;

      final hw0 = topHalfW + (bottomHalfW - topHalfW) * d0;
      final hwMid = topHalfW + (bottomHalfW - topHalfW) * (d0 + (d1 - d0) * 0.55);
      final hw1 = topHalfW + (bottomHalfW - topHalfW) * d1;

      // Top tread (lighter)
      final tread = Path()
        ..moveTo(w * 0.5 - hw0, y0)
        ..lineTo(w * 0.5 + hw0, y0)
        ..lineTo(w * 0.5 + hwMid, midY)
        ..lineTo(w * 0.5 - hwMid, midY)
        ..close();
      canvas.drawPath(
        tread,
        Paint()..color = isDark ? const Color(0xFF475569) : const Color(0xFFE2E8F0),
      );

      // Vertical riser (darker 3D depth)
      final riser = Path()
        ..moveTo(w * 0.5 - hwMid, midY)
        ..lineTo(w * 0.5 + hwMid, midY)
        ..lineTo(w * 0.5 + hw1, y1)
        ..lineTo(w * 0.5 - hw1, y1)
        ..close();
      canvas.drawPath(
        riser,
        Paint()..color = isDark ? const Color(0xFF334155) : const Color(0xFF94A3B8),
      );

      // Amber glowing step edge highlight
      canvas.drawLine(
        Offset(w * 0.5 - hwMid, midY),
        Offset(w * 0.5 + hwMid, midY),
        Paint()
          ..color = const Color(0xFFF59E0B).withValues(alpha: 0.7)
          ..strokeWidth = 1.6,
      );
    }

    // 3D Metallic Side Handrails (Left & Right)
    final railPaint = Paint()
      ..color = const Color(0xFFF59E0B)
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.5 - topHalfW, topY - 18),
      Offset(w * 0.5 - bottomHalfW, bottomY - 52),
      railPaint,
    );
    canvas.drawLine(
      Offset(w * 0.5 + topHalfW, topY - 18),
      Offset(w * 0.5 + bottomHalfW, bottomY - 52),
      railPaint,
    );
  }

  /// Renders a 3D perspective corridor with true 90° L-turn branch or 30° Bézier curve.
  void _draw3DRoadScene(
    Canvas canvas,
    double w,
    double h,
    double horizonY,
    double vanishX, {
    required bool isRight90,
    required bool isLeft90,
    required bool isRight30,
    required bool isLeft30,
  }) {
    final wallPaintLeft = Paint()..color = isDark ? const Color(0xFF334155) : const Color(0xFFFFFFFF);
    final wallPaintRight = Paint()..color = isDark ? const Color(0xFF283548) : const Color(0xFFF1F5F9);
    final wallBorder = Paint()
      ..color = isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final leftWall = Path()
      ..moveTo(0, horizonY - 24)
      ..lineTo(vanishX - 26, horizonY)
      ..lineTo(w * 0.08, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(leftWall, wallPaintLeft);
    canvas.drawPath(leftWall, wallBorder);

    final rightWall = Path()
      ..moveTo(w, horizonY - 24)
      ..lineTo(vanishX + 26, horizonY)
      ..lineTo(w * 0.92, h)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(rightWall, wallPaintRight);
    canvas.drawPath(rightWall, wallBorder);

    final roadPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? [const Color(0xFF1E293B), const Color(0xFF334155)]
            : [const Color(0xFF475569), const Color(0xFF334155)],
      ).createShader(Rect.fromLTWH(0, horizonY, w, h - horizonY));

    // Main road (Bézier curved if 30° slight turn, straight into L-junction if 90°)
    final ctrlShift = isRight30 ? w * 0.14 : (isLeft30 ? -w * 0.14 : 0.0);
    final roadPath = Path()
      ..moveTo(w * 0.08, h)
      ..quadraticBezierTo(w * 0.25 + ctrlShift, (horizonY + h) * 0.5, vanishX - 26, horizonY)
      ..lineTo(vanishX + 26, horizonY)
      ..quadraticBezierTo(w * 0.75 + ctrlShift, (horizonY + h) * 0.5, w * 0.92, h)
      ..close();
    canvas.drawPath(roadPath, roadPaint);

    // 90° Side Branch Corridor (True L-Turn Junction!)
    if (isRight90) {
      final branch = Path()
        ..moveTo(vanishX + 12, horizonY + 18)
        ..lineTo(w, horizonY + 26)
        ..lineTo(w, horizonY + 94)
        ..lineTo(vanishX + 38, horizonY + 76)
        ..close();
      canvas.drawPath(branch, roadPaint);
      canvas.drawLine(
        Offset(vanishX + 12, horizonY + 18),
        Offset(w, horizonY + 26),
        Paint()..color = const Color(0xFF38BDF8)..strokeWidth = 3,
      );
      canvas.drawLine(
        Offset(vanishX + 38, horizonY + 76),
        Offset(w, horizonY + 94),
        Paint()..color = const Color(0xFF38BDF8)..strokeWidth = 3,
      );
    } else if (isLeft90) {
      final branch = Path()
        ..moveTo(vanishX - 12, horizonY + 18)
        ..lineTo(0, horizonY + 26)
        ..lineTo(0, horizonY + 94)
        ..lineTo(vanishX - 38, horizonY + 76)
        ..close();
      canvas.drawPath(branch, roadPaint);
      canvas.drawLine(
        Offset(vanishX - 12, horizonY + 18),
        Offset(0, horizonY + 26),
        Paint()..color = const Color(0xFF38BDF8)..strokeWidth = 3,
      );
      canvas.drawLine(
        Offset(vanishX - 38, horizonY + 76),
        Offset(0, horizonY + 94),
        Paint()..color = const Color(0xFF38BDF8)..strokeWidth = 3,
      );
    }

    // Glowing Side Curbs
    final curbPaint = Paint()
      ..color = const Color(0xFF38BDF8)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    final leftCurb = Path()
      ..moveTo(w * 0.08, h)
      ..quadraticBezierTo(w * 0.25 + ctrlShift, (horizonY + h) * 0.5, vanishX - 26, horizonY);
    final rightCurb = Path()
      ..moveTo(w * 0.92, h)
      ..quadraticBezierTo(w * 0.75 + ctrlShift, (horizonY + h) * 0.5, vanishX + 26, horizonY);
    canvas.drawPath(leftCurb, curbPaint);
    canvas.drawPath(rightCurb, curbPaint);

    // Animated Directional Chevrons (only animate while walking!)
    const chevronCount = 6;
    final anim = isWalking ? progress : 0.0;
    for (int i = 0; i < chevronCount; i++) {
      final rawT = ((i / chevronCount) + anim) % 1.0;
      final depth = math.pow(rawT, 1.75).toDouble();
      final y = horizonY + (h - horizonY) * depth;
      final cx = vanishX + (w * 0.5 - vanishX) * depth + ctrlShift * (1 - (depth - 0.5).abs() * 2) * 0.4;
      final halfW = 13 + 38 * depth;
      final chevH = 5 + 15 * depth;
      final alpha = (0.25 + 0.75 * (1.0 - (depth - 0.5).abs())).clamp(0.18, 0.95);

      final chevPaint = Paint()
        ..color = (direction == 'arrive' ? const Color(0xFF34D399) : const Color(0xFF38BDF8))
            .withValues(alpha: alpha)
        ..strokeWidth = 2.4 + 3.0 * depth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      final chevPath = Path()
        ..moveTo(cx - halfW, y + chevH)
        ..lineTo(cx, y)
        ..lineTo(cx + halfW, y + chevH);
      canvas.drawPath(chevPath, chevPaint);
    }
  }

  /// Draws a clean 3D-shaded stylized Human Walker (back-view) who stands still when idle,
  /// swings arms & legs smoothly while walking, and climbs stairs step-by-step on staircases!
  void _draw3DHuman(
    Canvas canvas, {
    required Offset center,
    required double walkPhase,
    required bool isWalking,
    required bool isClimbingStairs,
  }) {
    final swing = isWalking ? math.sin(walkPhase) : 0.0;
    final bob = isWalking ? (math.sin(walkPhase * 2).abs() * (isClimbingStairs ? 5.5 : 3.0)) : 0.0;
    final baseY = center.dy - bob;

    // Ground / Step 3D Shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(center.dx, center.dy + 34), width: 42, height: 14),
      Paint()..color = Colors.black.withValues(alpha: 0.30),
    );

    // Legs (Pants + Shoes with walking / stair-climbing stride)
    final leftLegLift = isClimbingStairs ? math.max(0.0, swing) * 10.0 : swing * 6.0;
    final rightLegLift = isClimbingStairs ? math.max(0.0, -swing) * 10.0 : -swing * 6.0;

    final legPaint = Paint()
      ..color = const Color(0xFF1E3A8A)
      ..strokeWidth = 8.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(center.dx - 7, baseY + 6),
      Offset(center.dx - 8 - swing * 3, baseY + 30 - leftLegLift),
      legPaint,
    );
    canvas.drawLine(
      Offset(center.dx + 7, baseY + 6),
      Offset(center.dx + 8 + swing * 3, baseY + 30 - rightLegLift),
      legPaint,
    );

    // Shoes
    final shoePaint = Paint()..color = const Color(0xFF111827);
    canvas.drawCircle(Offset(center.dx - 8 - swing * 3, baseY + 31 - leftLegLift), 4.5, shoePaint);
    canvas.drawCircle(Offset(center.dx + 8 + swing * 3, baseY + 31 - rightLegLift), 4.5, shoePaint);

    // Arms (Opposite swing to legs for natural human gait)
    final armPaint = Paint()
      ..color = const Color(0xFFF59E0B)
      ..strokeWidth = 6.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(center.dx - 14, baseY - 14),
      Offset(center.dx - 18, baseY + 4 + swing * 7),
      armPaint,
    );
    canvas.drawLine(
      Offset(center.dx + 14, baseY - 14),
      Offset(center.dx + 18, baseY + 4 - swing * 7),
      armPaint,
    );

    // Torso (3D Shaded Backpack / Shirt)
    final torsoRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(center.dx, baseY - 5), width: 26, height: 28),
      const Radius.circular(9),
    );
    canvas.drawRRect(
      torsoRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF38BDF8), Color(0xFF0284C7)],
        ).createShader(torsoRect.outerRect),
    );
    // Subtle 3D highlight on shoulder
    canvas.drawRRect(
      torsoRect,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // Head + Hair (3D sphere shading)
    final headCenter = Offset(center.dx, baseY - 29);
    canvas.drawCircle(
      headCenter,
      11.5,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.3),
          colors: [Color(0xFFFDE68A), Color(0xFFD97706)],
        ).createShader(Rect.fromCircle(center: headCenter, radius: 11.5)),
    );
    // Hair cap (back-of-head 3D look)
    canvas.drawArc(
      Rect.fromCircle(center: headCenter, radius: 11.5),
      math.pi * 0.95,
      math.pi * 1.1,
      true,
      Paint()..color = const Color(0xFF1F2937),
    );
  }

  @override
  bool shouldRepaint(covariant _Hospital3DRoadPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.isWalking != isWalking ||
      oldDelegate.direction != direction ||
      oldDelegate.turnAngle != turnAngle ||
      oldDelegate.destinationShort != destinationShort;
}

/// Community Hospital Location Contribution Sheet (sends to Admin verification queue).
class _ContributeHospitalPlaceSheet extends StatefulWidget {
  final String defaultHospital;
  final double? initialLat;
  final double? initialLng;

  const _ContributeHospitalPlaceSheet({
    required this.defaultHospital,
    this.initialLat,
    this.initialLng,
  });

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
            latitude: widget.initialLat,
            longitude: widget.initialLng,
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
