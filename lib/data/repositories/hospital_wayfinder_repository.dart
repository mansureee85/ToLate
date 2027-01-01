import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../core/services/firebase_service.dart';

/// A single turn-by-turn indoor navigation instruction inside a hospital.
class WayfindingStep {
  /// 'straight' | 'slight_right' | 'right' | 'slight_left' | 'left' | 'u_turn' | 'stairs_up' | 'lift_up' | 'arrive'
  final String direction;
  /// Turn angle in degrees: 0 (straight), 30 (slight right), 90 (right turn), -30 (slight left), -90 (left turn), 180 (u-turn)
  final int turnAngle;
  final String instruction;
  final String landmark;
  final String floorLabel;
  /// Approximate walking distance in meters for auto-advancing via step/GPS counter.
  final int distanceMeters;

  const WayfindingStep({
    required this.direction,
    this.turnAngle = 0,
    required this.instruction,
    this.landmark = '',
    this.floorLabel = 'নিচতলা',
    this.distanceMeters = 25,
  });

  Map<String, dynamic> toJson() => {
        'direction': direction,
        'turnAngle': turnAngle,
        'instruction': instruction,
        'landmark': landmark,
        'floorLabel': floorLabel,
        'distanceMeters': distanceMeters,
      };

  factory WayfindingStep.fromJson(Map<String, dynamic> json) {
    final dir = (json['direction'] ?? 'straight').toString();
    final defaultAngle = dir == 'right'
        ? 90
        : dir == 'left'
            ? -90
            : dir == 'slight_right'
                ? 30
                : dir == 'slight_left'
                    ? -30
                    : dir == 'u_turn'
                        ? 180
                        : 0;
    return WayfindingStep(
      direction: dir,
      turnAngle: (json['turnAngle'] as num?)?.toInt() ?? defaultAngle,
      instruction: (json['instruction'] ?? '').toString(),
      landmark: (json['landmark'] ?? '').toString(),
      floorLabel: (json['floorLabel'] ?? 'নিচতলা').toString(),
      distanceMeters: (json['distanceMeters'] as num?)?.toInt() ?? 25,
    );
  }
}

/// An approved hospital ward, emergency gate, ICU, lab or department with indoor route steps.
class HospitalPlace {
  final String id;
  final String hospitalId;
  final String hospitalName;
  final String name;
  final String wardNumber;
  /// 'ward' | 'emergency' | 'outdoor' | 'icu' | 'lab' | 'blood_bank' | 'stairs_lift' | 'pharmacy'
  final String category;
  final String building;
  final int floorNumber; // 0 = নিচতলা, 1 = ২য় তলা, 2 = ৩য় তলা ...
  final String floorLabel;
  final String startGate;
  final List<WayfindingStep> steps;
  final double? latitude;
  final double? longitude;
  final String? landmarkPhotoUrl;
  final String contributorName;
  final int confirmationsCount;
  final DateTime updatedAt;

  const HospitalPlace({
    required this.id,
    required this.hospitalId,
    required this.hospitalName,
    required this.name,
    this.wardNumber = '',
    required this.category,
    required this.building,
    required this.floorNumber,
    required this.floorLabel,
    this.startGate = 'মেইন গেট',
    required this.steps,
    this.latitude,
    this.longitude,
    this.landmarkPhotoUrl,
    this.contributorName = 'ToLate ভেরিফায়েড গাইড',
    this.confirmationsCount = 1,
    required this.updatedAt,
  });

  HospitalPlace copyWith({
    int? confirmationsCount,
    List<WayfindingStep>? steps,
    String? landmarkPhotoUrl,
  }) =>
      HospitalPlace(
        id: id,
        hospitalId: hospitalId,
        hospitalName: hospitalName,
        name: name,
        wardNumber: wardNumber,
        category: category,
        building: building,
        floorNumber: floorNumber,
        floorLabel: floorLabel,
        startGate: startGate,
        steps: steps ?? this.steps,
        latitude: latitude,
        longitude: longitude,
        landmarkPhotoUrl: landmarkPhotoUrl ?? this.landmarkPhotoUrl,
        contributorName: contributorName,
        confirmationsCount: confirmationsCount ?? this.confirmationsCount,
        updatedAt: DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'hospitalId': hospitalId,
        'hospitalName': hospitalName,
        'name': name,
        'wardNumber': wardNumber,
        'category': category,
        'building': building,
        'floorNumber': floorNumber,
        'floorLabel': floorLabel,
        'startGate': startGate,
        'steps': steps.map((s) => s.toJson()).toList(),
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
        if (landmarkPhotoUrl != null) 'landmarkPhotoUrl': landmarkPhotoUrl,
        'contributorName': contributorName,
        'confirmationsCount': confirmationsCount,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory HospitalPlace.fromJson(Map<String, dynamic> json) => HospitalPlace(
        id: (json['id'] ?? '').toString(),
        hospitalId: (json['hospitalId'] ?? 'rmch').toString(),
        hospitalName:
            (json['hospitalName'] ?? 'রাজশাহী মেডিকেল কলেজ হাসপাতাল (RMCH)').toString(),
        name: (json['name'] ?? '').toString(),
        wardNumber: (json['wardNumber'] ?? '').toString(),
        category: (json['category'] ?? 'ward').toString(),
        building: (json['building'] ?? 'মূল ভবন').toString(),
        floorNumber: (json['floorNumber'] as num?)?.toInt() ?? 0,
        floorLabel: (json['floorLabel'] ?? 'নিচতলা').toString(),
        startGate: (json['startGate'] ?? 'মেইন গেট').toString(),
        steps: (json['steps'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map((e) => WayfindingStep.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
        landmarkPhotoUrl: json['landmarkPhotoUrl']?.toString(),
        contributorName: (json['contributorName'] ?? 'ToLate গাইড').toString(),
        confirmationsCount: (json['confirmationsCount'] as num?)?.toInt() ?? 1,
        updatedAt:
            DateTime.tryParse((json['updatedAt'] ?? '').toString()) ?? DateTime.now(),
      );
}

/// A community-submitted hospital ward/location awaiting Admin verification.
class HospitalContribution {
  final String id;
  /// 'pending' | 'approved' | 'rejected'
  final String status;
  final String submittedByUid;
  final String submittedByName;
  final String submittedByPhone;
  final HospitalPlace place;
  final DateTime submittedAt;

  const HospitalContribution({
    required this.id,
    required this.status,
    required this.submittedByUid,
    required this.submittedByName,
    this.submittedByPhone = '',
    required this.place,
    required this.submittedAt,
  });

  HospitalContribution copyWith({String? status, HospitalPlace? place}) =>
      HospitalContribution(
        id: id,
        status: status ?? this.status,
        submittedByUid: submittedByUid,
        submittedByName: submittedByName,
        submittedByPhone: submittedByPhone,
        place: place ?? this.place,
        submittedAt: submittedAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'status': status,
        'submittedByUid': submittedByUid,
        'submittedByName': submittedByName,
        'submittedByPhone': submittedByPhone,
        'place': place.toJson(),
        'submittedAt': submittedAt.toIso8601String(),
      };

  factory HospitalContribution.fromJson(Map<String, dynamic> json) =>
      HospitalContribution(
        id: (json['id'] ?? '').toString(),
        status: (json['status'] ?? 'pending').toString(),
        submittedByUid: (json['submittedByUid'] ?? '').toString(),
        submittedByName: (json['submittedByName'] ?? 'ইউজার').toString(),
        submittedByPhone: (json['submittedByPhone'] ?? '').toString(),
        place: HospitalPlace.fromJson(
          Map<String, dynamic>.from((json['place'] as Map?) ?? const {}),
        ),
        submittedAt:
            DateTime.tryParse((json['submittedAt'] ?? '').toString()) ?? DateTime.now(),
      );
}

/// Manages Hospital Indoor Wayfinding places, community contributions,
/// and Admin verification queue (offline + Cloud Firestore synced).
class HospitalWayfinderRepository extends ChangeNotifier {
  static const String _placesKey = 'tolate_hospital_places_v1';
  static const String _contribKey = 'tolate_hospital_contribs_v1';
  static const String _customStartsKey = 'tolate_hospital_custom_starts_v1';
  static const Uuid _uuid = Uuid();

  final List<String> _customStartPoints = [];
  List<String> get allStartPoints => [
        'আমার বর্তমান লোকেশন (অটো)',
        ...startGates,
        ..._customStartPoints.where((e) => !startGates.contains(e)),
      ];

  Future<void> addCustomStartPoint(String point) async {
    final clean = point.trim();
    if (clean.isEmpty || startGates.contains(clean) || _customStartPoints.contains(clean)) {
      return;
    }
    _customStartPoints.insert(0, clean);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_customStartsKey, _customStartPoints);
    } catch (_) {}
    notifyListeners();
  }

  /// Adds a user-typed custom destination directly into the hospital dropdown
  /// and also queues it for Admin verification so everyone benefits!
  Future<HospitalPlace> addTypedDestination({
    required String hospitalName,
    required String typedName,
    required String startGate,
    required String submittedByUid,
    required String submittedByName,
  }) async {
    final clean = typedName.trim();
    final existing = placesForHospital(hospitalName).where(
      (p) => p.name.toLowerCase() == clean.toLowerCase() || p.wardNumber.toLowerCase() == clean.toLowerCase(),
    );
    if (existing.isNotEmpty) return existing.first;

    final digitMatch = RegExp(r'[০-৯0-9]+').firstMatch(clean);
    final wardNo = digitMatch?.group(0) ?? '';
    final place = HospitalPlace(
      id: _uuid.v4(),
      hospitalId: hospitalName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_'),
      hospitalName: hospitalName,
      name: clean,
      wardNumber: wardNo,
      category: wardNo.isNotEmpty ? 'ward' : 'outdoor',
      building: 'মূল ভবন',
      floorNumber: 0,
      floorLabel: 'তথ্য আপডেট চলমান',
      startGate: startGate,
      steps: [
        WayfindingStep(
          direction: 'straight',
          instruction: '$startGate থেকে সোজা মূল তথ্যকেন্দ্রের দিকে এগোন এবং "$clean"-এর সাইনবোর্ড অনুসরণ করুন।',
          landmark: 'সঠিক পথ জানা থাকলে নিচের "সংশোধন / রিভিউ" চেপে যুক্ত করুন',
          floorLabel: 'নিচতলা',
          distanceMeters: 30,
        ),
        WayfindingStep(
          direction: 'arrive',
          instruction: 'গন্তব্য "$clean"-এ পৌঁছান।',
          floorLabel: 'নিচতলা',
          distanceMeters: 15,
        ),
      ],
      contributorName: submittedByName.isEmpty ? 'ইউজার' : submittedByName,
      confirmationsCount: 1,
      updatedAt: DateTime.now(),
    );
    _places.insert(0, place);
    await _saveLocal();
    notifyListeners();
    return place;
  }

  /// Submits a specific live-navigation route correction/review (e.g. East/West/Facing Landmark -> Left/Right).
  Future<void> submitStepCorrection({
    required HospitalPlace place,
    required int stepIndex,
    required String correctedDirectionLabel,
    required String facingLandmark,
    required String detailNote,
    required String submittedByUid,
    required String submittedByName,
    String submittedByPhone = '',
  }) async {
    final formattedInstruction = [
      if (facingLandmark.trim().isNotEmpty) '${facingLandmark.trim()} দাঁড়িয়ে',
      correctedDirectionLabel,
      if (detailNote.trim().isNotEmpty) '— ${detailNote.trim()}',
    ].join(' ');

    final updatedSteps = List<WayfindingStep>.from(place.steps);
    if (stepIndex >= 0 && stepIndex < updatedSteps.length) {
      final old = updatedSteps[stepIndex];
      String dirCode = old.direction;
      int angle = old.turnAngle;
      if (correctedDirectionLabel.contains('৩০°') && correctedDirectionLabel.contains('ডান')) {
        dirCode = 'slight_right';
        angle = 30;
      } else if (correctedDirectionLabel.contains('৩০°') && correctedDirectionLabel.contains('বাম')) {
        dirCode = 'slight_left';
        angle = -30;
      } else if (correctedDirectionLabel.contains('ডান')) {
        dirCode = 'right';
        angle = 90;
      } else if (correctedDirectionLabel.contains('বাম')) {
        dirCode = 'left';
        angle = -90;
      } else if (correctedDirectionLabel.contains('১৮০°') || correctedDirectionLabel.contains('পেছনে')) {
        dirCode = 'u_turn';
        angle = 180;
      } else if (correctedDirectionLabel.contains('সিঁড়ি')) {
        dirCode = 'stairs_up';
        angle = 0;
      } else if (correctedDirectionLabel.contains('লিফট')) {
        dirCode = 'lift_up';
        angle = 0;
      } else if (correctedDirectionLabel.contains('সোজা')) {
        dirCode = 'straight';
        angle = 0;
      }
      updatedSteps[stepIndex] = WayfindingStep(
        direction: dirCode,
        turnAngle: angle,
        instruction: formattedInstruction,
        landmark: facingLandmark.trim().isNotEmpty ? facingLandmark.trim() : old.landmark,
        floorLabel: old.floorLabel,
        distanceMeters: old.distanceMeters,
      );
    }

    await submitContribution(
      hospitalName: place.hospitalName,
      name: '${place.name} (পথ সংশোধন: ধাপ ${stepIndex + 1})',
      wardNumber: place.wardNumber,
      category: place.category,
      building: place.building,
      floorNumber: place.floorNumber,
      floorLabel: place.floorLabel,
      startGate: place.startGate,
      steps: updatedSteps,
      landmarkPhotoUrl: place.landmarkPhotoUrl,
      submittedByUid: submittedByUid,
      submittedByName: submittedByName,
      submittedByPhone: submittedByPhone,
    );
  }

  static const List<String> startGates = [
    'মেইন গেট',
    'জরুরি বিভাগ (Emergency)',
    'আউটডোর গেট',
    'নতুন ভবন লিফট',
    'পুরাতন ভবন সিঁড়ি',
  ];

  static const Map<String, String> categoryLabelsBn = {
    'ward': 'ওয়ার্ড',
    'emergency': 'ইমার্জেন্সি (জরুরি)',
    'outdoor': 'আউটডোর / টিকেট',
    'icu': 'ICU / CCU',
    'lab': 'প্যাথলজি / ল্যাব',
    'blood_bank': 'ব্লাড ব্যাংক',
    'stairs_lift': 'সিঁড়ি / লিফট',
    'pharmacy': 'ফার্মেসি',
  };

  final List<HospitalPlace> _places = [];
  final List<HospitalContribution> _contributions = [];
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _placesSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _contribSub;
  bool _initialized = false;

  List<HospitalPlace> get allPlaces => List.unmodifiable(_places);
  List<HospitalContribution> get allContributions => List.unmodifiable(_contributions);
  List<HospitalContribution> get pendingContributions =>
      _contributions.where((c) => c.status == 'pending').toList();

  /// All major Government Medical College & National Specialized Hospitals of Bangladesh.
  static const List<String> majorGovtHospitals = [
    // রাজশাহী বিভাগ
    'রাজশাহী মেডিকেল কলেজ হাসপাতাল (RMCH)',
    'শহীদ জিয়াউর রহমান মেডিকেল কলেজ হাসপাতাল, বগুড়া (SZMCH)',
    'শহীদ এম. মনসুর আলী মেডিকেল কলেজ হাসপাতাল, সিরাজগঞ্জ',
    'পাবনা মেডিকেল কলেজ হাসপাতাল',
    'নওগাঁ মেডিকেল কলেজ হাসপাতাল',
    // ঢাকা বিভাগ ও জাতীয় বিশেষায়িত হাসপাতাল
    'ঢাকা মেডিকেল কলেজ হাসপাতাল (DMCH)',
    'পিজি হাসপাতাল / বিএসএমএমইউ (BSMMU), ঢাকা',
    'স্যার সলিমুল্লাহ মেডিকেল কলেজ ও মিটফোর্ড হাসপাতাল, ঢাকা',
    'শহীদ সোহরাওয়ার্দী মেডিকেল কলেজ হাসপাতাল, ঢাকা',
    'মুগদা মেডিকেল কলেজ হাসপাতাল, ঢাকা',
    'জাতীয় হৃদরোগ ইনস্টিটিউট ও হাসপাতাল (NICVD), ঢাকা',
    'পঙ্গু হাসপাতাল / জাতীয় অর্থোপেডিক হাসপাতাল (NITOR), ঢাকা',
    'জাতীয় নিউরোসায়েন্সেস ইনস্টিটিউট ও হাসপাতাল (NINS), ঢাকা',
    'জাতীয় চক্ষুবিজ্ঞান ইনস্টিটিউট ও হাসপাতাল, ঢাকা',
    'জাতীয় ক্যান্সার গবেষণা ইনস্টিটিউট ও হাসপাতাল, ঢাকা',
    'জাতীয় বার্ন ও প্লাস্টিক সার্জারি ইনস্টিটিউট, ঢাকা',
    'বাংলাদেশ শিশু হাসপাতাল ও ইনস্টিটিউট, ঢাকা',
    'কুর্মিটোলা জেনারেল হাসপাতাল, ঢাকা',
    'শহীদ তাজউদ্দীন আহমদ মেডিকেল কলেজ হাসপাতাল, গাজীপুর',
    'ফরিদপুর মেডিকেল কলেজ হাসপাতাল',
    'টাঙ্গাইল মেডিকেল কলেজ হাসপাতাল',
    'কর্নেল মালেক মেডিকেল কলেজ হাসপাতাল, মানিকগঞ্জ',
    'শহীদ সৈয়দ নজরুল ইসলাম মেডিকেল কলেজ হাসপাতাল, কিশোরগঞ্জ',
    // চট্টগ্রাম বিভাগ
    'চট্টগ্রাম মেডিকেল কলেজ হাসপাতাল (CMCH)',
    'কুমিল্লা মেডিকেল কলেজ হাসপাতাল (CuMCH)',
    'কক্সবাজার মেডিকেল কলেজ হাসপাতাল',
    'আবদুল মালেক উকিল মেডিকেল কলেজ হাসপাতাল, নোয়াখালী',
    'চাঁদপুর মেডিকেল কলেজ হাসপাতাল',
    'রাঙামাটি মেডিকেল কলেজ হাসপাতাল',
    // খুলনা বিভাগ
    'খুলনা মেডিকেল কলেজ হাসপাতাল (KMCH)',
    'যশোর মেডিকেল কলেজ হাসপাতাল',
    'কুষ্টিয়া মেডিকেল কলেজ হাসপাতাল',
    'সাতক্ষীরা মেডিকেল কলেজ হাসপাতাল',
    'মাগুরা মেডিকেল কলেজ হাসপাতাল',
    // রংপুর বিভাগ
    'রংপুর মেডিকেল কলেজ হাসপাতাল (RpMCH)',
    'দিনাজপুর মেডিকেল কলেজ হাসপাতাল (এম আব্দুর রহিম)',
    'নীলফামারী মেডিকেল কলেজ হাসপাতাল',
    // সিলেট বিভাগ
    'সিলেট এম.এ.জি. ওসমানী মেডিকেল কলেজ হাসপাতাল (SOMCH)',
    'হবিগঞ্জ মেডিকেল কলেজ হাসপাতাল',
    'সুনামগঞ্জ মেডিকেল কলেজ হাসপাতাল',
    // বরিশাল বিভাগ
    'শের-ই-বাংলা মেডিকেল কলেজ হাসপাতাল, বরিশাল (SBMCH)',
    'পটুয়াখালী মেডিকেল কলেজ হাসপাতাল',
    // ময়মনসিংহ বিভাগ
    'ময়মনসিংহ মেডিকেল কলেজ হাসপাতাল (MMCH)',
    'জামালপুর মেডিকেল কলেজ হাসপাতাল',
    'নেত্রকোণা মেডিকেল কলেজ হাসপাতাল',
  ];

  List<String> get hospitalNames {
    final set = <String>{...majorGovtHospitals};
    for (final p in _places) {
      if (p.hospitalName.trim().isNotEmpty) set.add(p.hospitalName.trim());
    }
    return set.toList();
  }

  List<HospitalPlace> placesForHospital(String hospitalName) =>
      _places.where((p) => p.hospitalName == hospitalName).toList();

  Future<void> ensureInitialized() async {
    if (_initialized) return;
    _initialized = true;
    await _loadLocal();
    if (_places.isEmpty) {
      _places.addAll(_seedRmchPlaces());
      await _saveLocal();
    }
    notifyListeners();
    _listenCloud();
  }

  Future<void> _loadLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final pRaw = prefs.getString(_placesKey);
      if (pRaw != null && pRaw.isNotEmpty) {
        final list = jsonDecode(pRaw) as List<dynamic>;
        _places
          ..clear()
          ..addAll(list.map((e) => HospitalPlace.fromJson(Map<String, dynamic>.from(e as Map))));
      }
      final cRaw = prefs.getString(_contribKey);
      if (cRaw != null && cRaw.isNotEmpty) {
        final list = jsonDecode(cRaw) as List<dynamic>;
        _contributions
          ..clear()
          ..addAll(list.map((e) => HospitalContribution.fromJson(Map<String, dynamic>.from(e as Map))));
      }
      _customStartPoints
        ..clear()
        ..addAll(prefs.getStringList(_customStartsKey) ?? const []);
    } catch (_) {}
  }

  Future<void> _saveLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_placesKey, jsonEncode(_places.map((e) => e.toJson()).toList()));
      await prefs.setString(_contribKey, jsonEncode(_contributions.map((e) => e.toJson()).toList()));
    } catch (_) {}
  }

  void _listenCloud() {
    final firestore = FirebaseService.firestore;
    if (firestore == null || !FirebaseService.isConfigured) return;
    try {
      _placesSub = firestore.collection('hospital_places').snapshots().listen((snap) {
        if (snap.docs.isEmpty) return;
        final byId = <String, HospitalPlace>{for (final p in _places) p.id: p};
        for (final doc in snap.docs) {
          final data = doc.data();
          data['id'] ??= doc.id;
          final parsed = HospitalPlace.fromJson(data);
          if (parsed.id.isNotEmpty) byId[parsed.id] = parsed;
        }
        _places
          ..clear()
          ..addAll(byId.values);
        unawaited(_saveLocal());
        notifyListeners();
      }, onError: (_) {});

      _contribSub = firestore.collection('hospital_contributions').snapshots().listen((snap) {
        final byId = <String, HospitalContribution>{
          for (final c in _contributions) c.id: c,
        };
        for (final doc in snap.docs) {
          final data = doc.data();
          data['id'] ??= doc.id;
          final parsed = HospitalContribution.fromJson(data);
          if (parsed.id.isNotEmpty) byId[parsed.id] = parsed;
        }
        _contributions
          ..clear()
          ..addAll(byId.values);
        _contributions.sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
        unawaited(_saveLocal());
        notifyListeners();
      }, onError: (_) {});
    } catch (_) {}
  }

  /// Real campus center coordinates (lat, lng) for major Bangladesh Government Medical Hospitals.
  static (double, double) campusCenterFor(String hospitalName) {
    final h = hospitalName.toLowerCase();
    if (h.contains('রাজশাহী') || h.contains('rmch')) return (24.3740, 88.5877);
    if (h.contains('বগুড়া') || h.contains('জিয়াউর')) return (24.8286, 89.3547);
    if (h.contains('সিরাজগঞ্জ') || h.contains('মনসুর')) return (24.4534, 89.6989);
    if (h.contains('পাবনা')) return (24.0064, 89.2372);
    if (h.contains('ঢাকা মেডিকেল') || h.contains('dmch')) return (23.7259, 90.3976);
    if (h.contains('পিজি') || h.contains('bsmmu')) return (23.7393, 90.3948);
    if (h.contains('সলিমুল্লাহ') || h.contains('মিটফোর্ড')) return (23.7113, 90.4008);
    if (h.contains('সোহরাওয়ার্দী')) return (23.7694, 90.3712);
    if (h.contains('মুগদা')) return (23.7322, 90.4301);
    if (h.contains('হৃদরোগ') || h.contains('nicvd')) return (23.7706, 90.3698);
    if (h.contains('পঙ্গু') || h.contains('nitor')) return (23.7720, 90.3702);
    if (h.contains('নিউরোসায়েন্স') || h.contains('nins')) return (23.7745, 90.3694);
    if (h.contains('বার্ন')) return (23.7243, 90.4021);
    if (h.contains('চট্টগ্রাম') || h.contains('cmch')) return (22.3592, 91.8304);
    if (h.contains('কুমিল্লা')) return (23.4508, 91.2036);
    if (h.contains('খুলনা') || h.contains('kmch')) return (22.8290, 89.5382);
    if (h.contains('রংপুর') || h.contains('rpmch')) return (25.7647, 89.2335);
    if (h.contains('দিনাজপুর')) return (25.6279, 88.6540);
    if (h.contains('সিলেট') || h.contains('ওসমানী')) return (24.9016, 91.8535);
    if (h.contains('বরিশাল') || h.contains('শের-ই-বাংলা')) return (22.6869, 90.3611);
    if (h.contains('ময়মনসিংহ') || h.contains('mmch')) return (24.7426, 90.4090);
    return (24.3740, 88.5877);
  }

  /// Submits a new hospital ward/location contribution into the Admin verification queue.
  Future<HospitalContribution> submitContribution({
    required String hospitalName,
    required String name,
    required String wardNumber,
    required String category,
    required String building,
    required int floorNumber,
    required String floorLabel,
    required String startGate,
    required List<WayfindingStep> steps,
    double? latitude,
    double? longitude,
    String? landmarkPhotoUrl,
    required String submittedByUid,
    required String submittedByName,
    String submittedByPhone = '',
  }) async {
    final cleanHospital = hospitalName.trim().isEmpty
        ? 'রাজশাহী মেডিকেল কলেজ হাসপাতাল (RMCH)'
        : hospitalName.trim();
    final place = HospitalPlace(
      id: _uuid.v4(),
      hospitalId: cleanHospital.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_'),
      hospitalName: cleanHospital,
      name: name.trim(),
      wardNumber: wardNumber.trim(),
      category: category,
      building: building.trim().isEmpty ? 'মূল ভবন' : building.trim(),
      floorNumber: floorNumber,
      floorLabel: floorLabel,
      startGate: startGate,
      steps: steps,
      latitude: latitude,
      longitude: longitude,
      landmarkPhotoUrl: landmarkPhotoUrl,
      contributorName: submittedByName.trim().isEmpty ? 'কমিউনিটি গাইড' : submittedByName.trim(),
      confirmationsCount: 1,
      updatedAt: DateTime.now(),
    );

    final contrib = HospitalContribution(
      id: _uuid.v4(),
      status: 'pending',
      submittedByUid: submittedByUid,
      submittedByName: submittedByName.trim().isEmpty ? 'ইউজার' : submittedByName.trim(),
      submittedByPhone: submittedByPhone.trim(),
      place: place,
      submittedAt: DateTime.now(),
    );

    _contributions.insert(0, contrib);
    await _saveLocal();
    notifyListeners();

    final firestore = FirebaseService.firestore;
    if (firestore != null && FirebaseService.isConfigured) {
      unawaited(
        firestore
            .collection('hospital_contributions')
            .doc(contrib.id)
            .set(contrib.toJson(), SetOptions(merge: true))
            .catchError((_) {}),
      );
    }
    return contrib;
  }

  /// Admin approves a pending contribution -> publishes immediately to live directory!
  Future<void> approveContribution(String contributionId) async {
    final idx = _contributions.indexWhere((c) => c.id == contributionId);
    if (idx == -1) return;
    final approved = _contributions[idx].copyWith(status: 'approved');
    _contributions[idx] = approved;

    final place = approved.place;
    final existingIdx = _places.indexWhere((p) => p.id == place.id);
    if (existingIdx >= 0) {
      _places[existingIdx] = place;
    } else {
      _places.insert(0, place);
    }

    await _saveLocal();
    notifyListeners();

    final firestore = FirebaseService.firestore;
    if (firestore != null && FirebaseService.isConfigured) {
      unawaited(
        firestore
            .collection('hospital_places')
            .doc(place.id)
            .set(place.toJson(), SetOptions(merge: true))
            .catchError((_) {}),
      );
      unawaited(
        firestore
            .collection('hospital_contributions')
            .doc(contributionId)
            .set(approved.toJson(), SetOptions(merge: true))
            .catchError((_) {}),
      );
    }
  }

  /// Admin rejects a pending contribution.
  Future<void> rejectContribution(String contributionId) async {
    final idx = _contributions.indexWhere((c) => c.id == contributionId);
    if (idx == -1) return;
    final rejected = _contributions[idx].copyWith(status: 'rejected');
    _contributions[idx] = rejected;
    await _saveLocal();
    notifyListeners();

    final firestore = FirebaseService.firestore;
    if (firestore != null && FirebaseService.isConfigured) {
      unawaited(
        firestore
            .collection('hospital_contributions')
            .doc(contributionId)
            .set(rejected.toJson(), SetOptions(merge: true))
            .catchError((_) {}),
      );
    }
  }

  /// Community confirmation ("👍 হ্যাঁ, পথটি সঠিক ছিল").
  Future<void> confirmPlaceAccuracy(String placeId) async {
    final idx = _places.indexWhere((p) => p.id == placeId);
    if (idx == -1) return;
    final updated = _places[idx].copyWith(
      confirmationsCount: _places[idx].confirmationsCount + 1,
    );
    _places[idx] = updated;
    await _saveLocal();
    notifyListeners();

    final firestore = FirebaseService.firestore;
    if (firestore != null && FirebaseService.isConfigured) {
      unawaited(
        firestore
            .collection('hospital_places')
            .doc(placeId)
            .set(updated.toJson(), SetOptions(merge: true))
            .catchError((_) {}),
      );
    }
  }

  /// Parses natural Bangla/English spoken route description into structured steps.
  static List<WayfindingStep> parseStepsFromText(String rawText, String targetFloor) {
    final parts = rawText
        .split(RegExp(r'[,।\n]|তারপর|এরপর|তারপরে|এর পরে'))
        .map((e) => e.trim())
        .where((e) => e.length >= 3)
        .toList();
    if (parts.isEmpty) {
      return [
        WayfindingStep(
          direction: 'straight',
          instruction: rawText.trim(),
          floorLabel: targetFloor,
        ),
      ];
    }
    return List.generate(parts.length, (i) {
      final line = parts[i];
      final lower = line.toLowerCase();
      String dir = 'straight';
      if (i == parts.length - 1 && (lower.contains('পৌঁছ') || lower.contains('ওয়ার্ড') || lower.contains('গেলেই'))) {
        dir = 'arrive';
      } else if (lower.contains('লিফট') || lower.contains('lift')) {
        dir = 'lift_up';
      } else if (lower.contains('সিঁড়ি') || lower.contains('উঠ') || lower.contains('তলা')) {
        dir = 'stairs_up';
      } else if (lower.contains('ডান') || lower.contains('right')) {
        dir = 'right';
      } else if (lower.contains('বাম') || lower.contains('left')) {
        dir = 'left';
      }
      return WayfindingStep(
        direction: dir,
        instruction: line,
        floorLabel: (dir == 'stairs_up' || dir == 'lift_up' || i == parts.length - 1)
            ? targetFloor
            : 'নিচতলা',
      );
    });
  }

  /// Built-in starter directory for Rajshahi Medical College Hospital (RMCH).
  static List<HospitalPlace> _seedRmchPlaces() {
    const rmch = 'রাজশাহী মেডিকেল কলেজ হাসপাতাল (RMCH)';
    final now = DateTime.now();
    return [
      HospitalPlace(
        id: 'rmch_ward_30',
        hospitalId: 'rmch',
        hospitalName: rmch,
        name: 'ওয়ার্ড নং ৩০ (মেডিসিন / স্পেশাল)',
        wardNumber: '৩০',
        category: 'ward',
        building: 'নতুন ভবন',
        floorNumber: 2,
        floorLabel: '৩য় তলা',
        startGate: 'মেইন গেট',
        confirmationsCount: 14,
        updatedAt: now,
        steps: const [
          WayfindingStep(
            direction: 'straight',
            instruction: 'মেইন গেট দিয়ে ঢুকে সোজা ৫০ মিটার এগিয়ে মূল ভবনের দিকে যান।',
            landmark: 'ডানপাশে জরুরি বিভাগের গেট ও বামপাশে তথ্যকেন্দ্র দেখবেন',
            floorLabel: 'নিচতলা',
          ),
          WayfindingStep(
            direction: 'right',
            instruction: 'মূল চত্বর থেকে ডান দিকে ঘুরে নতুন ভবনের মূল করিডোরে প্রবেশ করুন।',
            landmark: 'সামনে লিফট ও ২ নম্বর সিঁড়ির বড় সাইনবোর্ড থাকবে',
            floorLabel: 'নিচতলা',
          ),
          WayfindingStep(
            direction: 'stairs_up',
            instruction: '২ নম্বর সিঁড়ি অথবা লিফট ব্যবহার করে ৩য় তলায় উঠুন।',
            landmark: 'সিঁড়ির প্রতি তলায় বড় করে তলার নম্বর লেখা আছে',
            floorLabel: '৩য় তলা',
          ),
          WayfindingStep(
            direction: 'arrive',
            instruction: '৩য় তলায় নেমে বাম দিকের করিডোর ধরে ২০ কদম এগোলেই ওয়ার্ড নং ৩০।',
            landmark: 'দরজার উপরে "ওয়ার্ড নং ৩০" বোর্ড ও নার্সিং ডেস্ক দেখবেন',
            floorLabel: '৩য় তলা',
          ),
        ],
      ),
      HospitalPlace(
        id: 'rmch_emergency',
        hospitalId: 'rmch',
        hospitalName: rmch,
        name: 'জরুরি বিভাগ (Emergency & Admission)',
        wardNumber: 'জরুরি',
        category: 'emergency',
        building: 'জরুরি বিভাগ ব্লক',
        floorNumber: 0,
        floorLabel: 'নিচতলা',
        startGate: 'মেইন গেট',
        confirmationsCount: 28,
        updatedAt: now,
        steps: const [
          WayfindingStep(
            direction: 'straight',
            instruction: 'মেইন গেট দিয়ে ঢুকে সোজা ২০ মিটার এগোন।',
            landmark: 'অ্যাম্বুলেন্স পার্কিং জোন দেখতে পাবেন',
            floorLabel: 'নিচতলা',
          ),
          WayfindingStep(
            direction: 'arrive',
            instruction: 'ডানপাশেই লাল সাইনবোর্ডযুক্ত জরুরি বিভাগ (Emergency) ও ভর্তি টিকেট কাউন্টার।',
            landmark: 'র‍্যাম্প ও স্ট্রেচার প্রবেশপথ সরাসরি সামনে',
            floorLabel: 'নিচতলা',
          ),
        ],
      ),
      HospitalPlace(
        id: 'rmch_icu',
        hospitalId: 'rmch',
        hospitalName: rmch,
        name: 'ICU / নিবিড় পরিচর্যা কেন্দ্র',
        wardNumber: 'ICU',
        category: 'icu',
        building: 'নতুন ICU ব্লক',
        floorNumber: 1,
        floorLabel: '২য় তলা',
        startGate: 'মেইন গেট',
        confirmationsCount: 19,
        updatedAt: now,
        steps: const [
          WayfindingStep(
            direction: 'straight',
            instruction: 'মেইন গেট দিয়ে ঢুকে জরুরি বিভাগ পার হয়ে সোজা ভিতরের মূল ভবনে যান।',
            landmark: 'বামপাশে র‍্যাম্প ও লিফট লবি দেখবেন',
            floorLabel: 'নিচতলা',
          ),
          WayfindingStep(
            direction: 'lift_up',
            instruction: 'মূল লিফট বা র‍্যাম্প দিয়ে ২য় তলায় উঠুন।',
            landmark: 'রোগীর ট্রলি নেওয়ার জন্য র‍্যাম্প সবচেয়ে সুবিধাজনক',
            floorLabel: '২য় তলা',
          ),
          WayfindingStep(
            direction: 'arrive',
            instruction: '২য় তলায় উঠে ডান দিকের কাঁচের দরজা পার হলেই ICU ওয়েটিং জোন ও প্রবেশপথ।',
            landmark: 'জুতা খুলে ঢোকার নির্দেশনা বোর্ড দেখা যাবে',
            floorLabel: '২য় তলা',
          ),
        ],
      ),
      HospitalPlace(
        id: 'rmch_ward_16',
        hospitalId: 'rmch',
        hospitalName: rmch,
        name: 'ওয়ার্ড নং ১৬ (মেডিসিন)',
        wardNumber: '১৬',
        category: 'ward',
        building: 'মূল ভবন',
        floorNumber: 1,
        floorLabel: '২য় তলা',
        startGate: 'মেইন গেট',
        confirmationsCount: 11,
        updatedAt: now,
        steps: const [
          WayfindingStep(
            direction: 'straight',
            instruction: 'মেইন গেট থেকে সোজা মূল ভবনের প্রধান সিঁড়ির সামনে আসুন।',
            landmark: 'নিচতলায় তথ্যকেন্দ্র ও টিকেট কাউন্টার',
            floorLabel: 'নিচতলা',
          ),
          WayfindingStep(
            direction: 'stairs_up',
            instruction: 'প্রধান সিঁড়ি দিয়ে ২য় তলায় উঠুন।',
            floorLabel: '২য় তলা',
          ),
          WayfindingStep(
            direction: 'arrive',
            instruction: '২য় তলায় উঠে ডান দিকে ১৫ কদম এগোলেই ওয়ার্ড নং ১৬।',
            landmark: 'ডানপাশে ওয়ার্ড ১৬-এর বড় সাইনবোর্ড',
            floorLabel: '২য় তলা',
          ),
        ],
      ),
      HospitalPlace(
        id: 'rmch_ward_24',
        hospitalId: 'rmch',
        hospitalName: rmch,
        name: 'ওয়ার্ড নং ২৪ (শিশু ওয়ার্ড)',
        wardNumber: '২৪',
        category: 'ward',
        building: 'মূল ভবন (পূর্ব ব্লক)',
        floorNumber: 2,
        floorLabel: '৩য় তলা',
        startGate: 'মেইন গেট',
        confirmationsCount: 15,
        updatedAt: now,
        steps: const [
          WayfindingStep(
            direction: 'straight',
            instruction: 'মেইন গেট দিয়ে ঢুকে সোজা মূল ভবনের পূর্ব পাশের করিডোরে যান।',
            floorLabel: 'নিচতলা',
          ),
          WayfindingStep(
            direction: 'stairs_up',
            instruction: 'পূর্ব পাশের সিঁড়ি বা লিফট দিয়ে ৩য় তলায় উঠুন।',
            floorLabel: '৩য় তলা',
          ),
          WayfindingStep(
            direction: 'arrive',
            instruction: '৩য় তলায় উঠে সোজা সামনেই ওয়ার্ড নং ২৪ (শিশু বিভাগ)।',
            landmark: 'শিশু বিভাগের রঙিন নির্দেশনা বোর্ড দেখবেন',
            floorLabel: '৩য় তলা',
          ),
        ],
      ),
      HospitalPlace(
        id: 'rmch_ward_32',
        hospitalId: 'rmch',
        hospitalName: rmch,
        name: 'ওয়ার্ড নং ৩২ (কার্ডিওলজি / হৃদরোগ)',
        wardNumber: '৩২',
        category: 'icu',
        building: 'হৃদরোগ / নতুন ভবন',
        floorNumber: 2,
        floorLabel: '৩য় তলা',
        startGate: 'মেইন গেট',
        confirmationsCount: 16,
        updatedAt: now,
        steps: const [
          WayfindingStep(
            direction: 'straight',
            instruction: 'মেইন গেট থেকে জরুরি বিভাগের পাশ দিয়ে সোজা নতুন ভবনের লিফট লবিতে আসুন।',
            floorLabel: 'নিচতলা',
          ),
          WayfindingStep(
            direction: 'lift_up',
            instruction: 'লিফট বা ২ নম্বর সিঁড়ি দিয়ে ৩য় তলায় উঠুন।',
            floorLabel: '৩য় তলা',
          ),
          WayfindingStep(
            direction: 'arrive',
            instruction: '৩য় তলায় নেমে ডান দিকের করিডোরের শেষ মাথায় ওয়ার্ড নং ৩২ (কার্ডিওলজি / CCU)।',
            landmark: 'হৃদরোগ ওয়ার্ড ও CCU সাইনবোর্ড দেখবেন',
            floorLabel: '৩য় তলা',
          ),
        ],
      ),
      HospitalPlace(
        id: 'rmch_pathology',
        hospitalId: 'rmch',
        hospitalName: rmch,
        name: 'প্যাথলজি ল্যাব ও এক্স-রে',
        wardNumber: 'ল্যাব',
        category: 'lab',
        building: 'আউটডোর ও ডায়াগনস্টিক ব্লক',
        floorNumber: 0,
        floorLabel: 'নিচতলা',
        startGate: 'আউটডোর গেট',
        confirmationsCount: 12,
        updatedAt: now,
        steps: const [
          WayfindingStep(
            direction: 'straight',
            instruction: 'আউটডোর গেট দিয়ে প্রবেশ করে বাম দিকের টিকেট কাউন্টার পার হয়ে সোজা এগোন।',
            floorLabel: 'নিচতলা',
          ),
          WayfindingStep(
            direction: 'left',
            instruction: 'বাম দিকের করিডোর ধরে ৩০ মিটার এগিয়ে ডায়াগনস্টিক ব্লকে প্রবেশ করুন।',
            floorLabel: 'নিচতলা',
          ),
          WayfindingStep(
            direction: 'arrive',
            instruction: 'সামনেই রক্ত পরীক্ষা (প্যাথলজি) স্যাম্পল কালেকশন ও পাশেই এক্স-রে রুম।',
            landmark: 'স্যাম্পল কালেকশন কাউন্টার ১ ও ২ লেখা আছে',
            floorLabel: 'নিচতলা',
          ),
        ],
      ),
      HospitalPlace(
        id: 'rmch_blood_bank',
        hospitalId: 'rmch',
        hospitalName: rmch,
        name: 'ব্লাড ব্যাংক (সন্ধানী ও সরকারি)',
        wardNumber: 'ব্লাড ব্যাংক',
        category: 'blood_bank',
        building: 'ব্লাড ট্রান্সফিউশন ব্লক',
        floorNumber: 0,
        floorLabel: 'নিচতলা',
        startGate: 'মেইন গেট',
        confirmationsCount: 21,
        updatedAt: now,
        steps: const [
          WayfindingStep(
            direction: 'straight',
            instruction: 'মেইন গেট দিয়ে ঢুকে জরুরি বিভাগের ডান পাশের রাস্তা ধরে সোজা এগোন।',
            floorLabel: 'নিচতলা',
          ),
          WayfindingStep(
            direction: 'arrive',
            instruction: 'ডানপাশেই লাল ক্রস চিহ্নযুক্ত ব্লাড ব্যাংক ও সন্ধানী অফিস।',
            landmark: '২৪ ঘণ্টা ব্লাড ডোনেশন ও ক্রস-ম্যাচিং কাউন্টার',
            floorLabel: 'নিচতলা',
          ),
        ],
      ),
    ];
  }

  @override
  void dispose() {
    _placesSub?.cancel();
    _contribSub?.cancel();
    super.dispose();
  }
}
