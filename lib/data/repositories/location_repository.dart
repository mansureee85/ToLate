import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../core/errors/app_error.dart';
import '../../core/services/firebase_service.dart';
import '../data_sources/bangladesh_locations_data.dart';
import '../data_sources/bangladesh_popular_areas_data.dart';
import '../models/location_models.dart';

/// Suggestion entry returned for live real-time area autocomplete.
class AreaSuggestionItem {
  final String nameBn;
  final String? nameEn;
  final bool isUserSaved;

  const AreaSuggestionItem({
    required this.nameBn,
    this.nameEn,
    this.isUserSaved = false,
  });
}

/// Internally persisted user-spoken or typed locality entry.
class _LearnedAreaEntry {
  final String name;
  final String? districtId;
  final String? upazilaId;
  final String? unionWardId;

  const _LearnedAreaEntry({
    required this.name,
    this.districtId,
    this.upazilaId,
    this.unionWardId,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'districtId': districtId,
        'upazilaId': upazilaId,
        'unionWardId': unionWardId,
      };

  factory _LearnedAreaEntry.fromJson(Map<String, dynamic> json) =>
      _LearnedAreaEntry(
        name: (json['name'] as String? ?? '').trim(),
        districtId: json['districtId'] as String?,
        upazilaId: json['upazilaId'] as String?,
        unionWardId: json['unionWardId'] as String?,
      );
}

/// Bangladesh Administrative Location Hierarchy Repository.
/// Supports 8 Divisions, 64 Districts, Thanas/Upazilas, Unions/Wards,
/// rich city neighborhoods, and auto-saved user-learned localities.
class LocationRepository extends ChangeNotifier {
  static const String _prefLearnedAreasKey = 'tolate_learned_areas_v1';

  // Authoritative Bangladesh Divisions (8 Divisions)
  final List<LocationDivision> _divisions = List.from(kBangladeshDivisions);

  // Authoritative Districts (All 64 Districts across Bangladesh)
  final List<LocationDistrict> _districts = List.from(kBangladeshDistricts);

  // Authoritative Upazilas / Thanas across all 64 Districts
  final List<LocationUpazilaThana> _upazilas = List.from(kBangladeshUpazilas);

  // Unions & Wards
  final List<LocationUnionWard> _unionWards = List.from(kBangladeshUnionWards);

  // Canonical Localities / Areas
  final List<CanonicalArea> _canonicalAreas = List.from(kBangladeshCanonicalAreas);

  // User-submitted Proposed Areas awaiting Admin Review
  final List<ProposedArea> _proposedAreas = [];

  // Auto-saved user-spoken / typed areas persisted locally & synced to cloud
  final List<_LearnedAreaEntry> _learnedAreas = [];
  bool _learnedAreasLoaded = false;

  // Cache dynamically generated wards/unions to maintain instance identity
  final Map<String, List<LocationUnionWard>> _generatedWardsCache = {};
  bool _fullDatasetLoaded = false;

  LocationRepository() {
    _loadFullBangladeshDataset();
    loadSavedAreas();
  }

  /// Loads the bundled official Bangladesh 495+ Upazilas & 4,541 real Unions
  /// from assets/data/bd_locations_full.json and merges with Metropolitan Thanas.
  Future<void> _loadFullBangladeshDataset() async {
    if (_fullDatasetLoaded) return;
    try {
      final raw = await rootBundle.loadString('assets/data/bd_locations_full.json');
      final decoded = jsonDecode(raw) as Map<String, dynamic>;

      final existingUpaIds = _upazilas.map((u) => u.id).toSet();
      final upasJson = (decoded['upazilas'] as List<dynamic>? ?? const []);
      for (final item in upasJson) {
        if (item is List && item.length >= 4) {
          final id = item[0].toString();
          if (existingUpaIds.add(id)) {
            _upazilas.add(
              LocationUpazilaThana(
                id: id,
                districtId: item[1].toString(),
                nameEn: item[2].toString(),
                nameBn: item[3].toString(),
              ),
            );
          }
        }
      }

      final existingUnionIds = _unionWards.map((u) => u.id).toSet();
      final unionsJson = (decoded['unions'] as List<dynamic>? ?? const []);
      for (final item in unionsJson) {
        if (item is List && item.length >= 4) {
          final id = item[0].toString();
          if (existingUnionIds.add(id)) {
            _unionWards.add(
              LocationUnionWard(
                id: id,
                upazilaThanaId: item[1].toString(),
                nameEn: item[2].toString(),
                nameBn: item[3].toString(),
                type: LocalityType.union,
              ),
            );
          }
        }
      }

      _fullDatasetLoaded = true;
      _generatedWardsCache.clear();
      notifyListeners();
    } catch (e) {
      debugPrint('Failed to load bd_locations_full.json: $e');
    }
  }

  List<LocationDivision> get divisions => List.unmodifiable(_divisions);
  List<LocationDistrict> get districts => List.unmodifiable(_districts);
  List<LocationUpazilaThana> get upazilas => List.unmodifiable(_upazilas);
  List<LocationUnionWard> get unionWards => List.unmodifiable(_unionWards);
  List<ProposedArea> get proposedAreas => List.unmodifiable(_proposedAreas);

  /// Districts filtered by division
  List<LocationDistrict> getDistrictsForDivision(String divisionId) {
    return _districts.where((d) => d.divisionId == divisionId).toList();
  }

  /// Upazilas / Thanas filtered by district
  List<LocationUpazilaThana> getUpazilasForDistrict(String districtId) {
    return _upazilas.where((u) => u.districtId == districtId).toList();
  }

  /// Unions and Wards for an Upazila / Thana.
  /// Returns all real official Unions for that Upazila alongside Municipality/City Wards
  /// so both rural union residents and pourashava/city ward residents can select accurately.
  List<LocationUnionWard> getUnionsAndWardsForUpazila(String upazilaId) {
    if (_generatedWardsCache.containsKey(upazilaId)) {
      return _generatedWardsCache[upazilaId]!;
    }

    final existing = _unionWards.where((u) => u.upazilaThanaId == upazilaId).toList();
    final hasWardsAlready = existing.any((u) => u.type == LocalityType.ward);

    final combined = <LocationUnionWard>[...existing];
    if (!hasWardsAlready) {
      const bnDigits = ['০১', '০২', '০৩', '০৪', '০৫', '০৬', '০৭', '০৮', '০৯'];
      for (var i = 0; i < bnDigits.length; i++) {
        final numEn = (i + 1).toString().padLeft(2, '0');
        combined.add(
          LocationUnionWard(
            id: '${upazilaId}_w$numEn',
            upazilaThanaId: upazilaId,
            nameEn: 'Ward No $numEn (Pourashava/City)',
            nameBn: 'ওয়ার্ড নং ${bnDigits[i]} (পৌরসভা/সিটি)',
            type: LocalityType.ward,
          ),
        );
      }
    }

    _generatedWardsCache[upazilaId] = combined;
    return combined;
  }

  /// Canonical areas / localities for an Upazila
  List<CanonicalArea> getAreasForUpazila(String upazilaId) {
    return _canonicalAreas.where((a) => a.upazilaThanaId == upazilaId).toList();
  }

  /// Loads user-learned areas from SharedPreferences so spoken/typed places persist across restarts.
  Future<void> loadSavedAreas() async {
    if (_learnedAreasLoaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefLearnedAreasKey);
      if (raw != null && raw.isNotEmpty) {
        final list = jsonDecode(raw) as List<dynamic>;
        _learnedAreas
          ..clear()
          ..addAll(
            list
                .whereType<Map<String, dynamic>>()
                .map(_LearnedAreaEntry.fromJson)
                .where((e) => e.name.isNotEmpty),
          );
      }
      _learnedAreasLoaded = true;
      notifyListeners();
    } catch (e) {
      debugPrint('[LocationRepository] loadSavedAreas notice: $e');
    }
  }

  /// Immediately learns and persists a newly spoken or typed locality name (deduplicated).
  Future<void> learnAndSaveArea({
    required String areaName,
    String? districtId,
    String? upazilaThanaId,
    String? unionWardId,
  }) async {
    final clean = areaName.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (clean.length < 2) return;

    final lower = clean.toLowerCase();
    final alreadyExists = _learnedAreas.any(
      (e) =>
          e.name.toLowerCase() == lower &&
          (e.districtId == districtId || districtId == null),
    );
    if (alreadyExists) return;

    final entry = _LearnedAreaEntry(
      name: clean,
      districtId: districtId,
      upazilaId: upazilaThanaId,
      unionWardId: unionWardId,
    );
    _learnedAreas.insert(0, entry);
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefLearnedAreasKey,
        jsonEncode(_learnedAreas.map((e) => e.toJson()).toList()),
      );
    } catch (e) {
      debugPrint('[LocationRepository] save learned area notice: $e');
    }

    final firestore = FirebaseService.firestore;
    if (firestore != null && FirebaseService.isConfigured) {
      try {
        await firestore
            .collection('learned_areas')
            .add({
              ...entry.toJson(),
              'createdAt': FieldValue.serverTimestamp(),
            })
            .timeout(const Duration(seconds: 3));
      } catch (_) {}
    }
  }

  /// Returns real-time filtered area suggestions combining:
  /// 1. Auto-saved user-spoken/typed areas
  /// 2. Canonical areas for selected Upazila
  /// 3. Rich Bangladesh city neighborhoods for selected District (or all if unspecified)
  List<AreaSuggestionItem> getAreaSuggestions({
    String query = '',
    String? districtId,
    String? upazilaId,
    String? unionWardId,
    int limit = 25,
  }) {
    final q = query.trim().toLowerCase();
    final seen = <String>{};
    final prefixMatches = <AreaSuggestionItem>[];
    final containsMatches = <AreaSuggestionItem>[];

    void consider({
      required String nameBn,
      String? nameEn,
      List<String> aliases = const [],
      bool isUserSaved = false,
    }) {
      final key = nameBn.trim().toLowerCase();
      if (key.isEmpty || seen.contains(key)) return;

      if (q.isEmpty) {
        seen.add(key);
        prefixMatches.add(
          AreaSuggestionItem(
            nameBn: nameBn.trim(),
            nameEn: nameEn,
            isUserSaved: isUserSaved,
          ),
        );
        return;
      }

      final bnLower = nameBn.toLowerCase();
      final enLower = (nameEn ?? '').toLowerCase();
      final aliasStarts = aliases.any((a) => a.toLowerCase().startsWith(q));
      final aliasContains = aliases.any((a) => a.toLowerCase().contains(q));

      if (bnLower.startsWith(q) || enLower.startsWith(q) || aliasStarts) {
        seen.add(key);
        prefixMatches.add(
          AreaSuggestionItem(
            nameBn: nameBn.trim(),
            nameEn: nameEn,
            isUserSaved: isUserSaved,
          ),
        );
      } else if (bnLower.contains(q) || enLower.contains(q) || aliasContains) {
        seen.add(key);
        containsMatches.add(
          AreaSuggestionItem(
            nameBn: nameBn.trim(),
            nameEn: nameEn,
            isUserSaved: isUserSaved,
          ),
        );
      }
    }

    // 1. User-saved / spoken areas first (matching ward/upazila/district or global)
    for (final saved in _learnedAreas) {
      final districtOk = districtId == null ||
          saved.districtId == null ||
          saved.districtId == districtId;
      final upazilaOk = upazilaId == null ||
          saved.upazilaId == null ||
          saved.upazilaId == upazilaId;
      if (districtOk && upazilaOk) {
        consider(nameBn: saved.name, isUserSaved: true);
      }
    }

    // 2. Canonical areas for the selected Upazila
    if (upazilaId != null) {
      for (final c in _canonicalAreas.where((a) => a.upazilaThanaId == upazilaId)) {
        consider(nameBn: c.nameBn, nameEn: c.nameEn, aliases: c.aliases);
      }
    }

    // 3. Popular city areas for the selected District (or all districts when user types freely)
    final popularPool = districtId != null
        ? kBangladeshPopularAreas.where((a) => a.districtId == districtId)
        : kBangladeshPopularAreas;
    for (final p in popularPool) {
      consider(nameBn: p.nameBn, nameEn: p.nameEn, aliases: p.aliases);
    }

    // 4. If user typed a query and selected a district, also include cross-district fallback matches at bottom
    if (q.isNotEmpty && districtId != null) {
      for (final p in kBangladeshPopularAreas.where((a) => a.districtId != districtId)) {
        consider(nameBn: p.nameBn, nameEn: p.nameEn, aliases: p.aliases);
      }
    }

    final combined = [...prefixMatches, ...containsMatches];
    return combined.length > limit ? combined.sublist(0, limit) : combined;
  }

  LocationDivision? getDivisionById(String id) {
    try {
      return _divisions.firstWhere((d) => d.id == id);
    } catch (_) {
      return null;
    }
  }

  LocationDistrict? getDistrictById(String id) {
    try {
      return _districts.firstWhere((d) => d.id == id);
    } catch (_) {
      return null;
    }
  }

  LocationUpazilaThana? getUpazilaById(String id) {
    try {
      return _upazilas.firstWhere((u) => u.id == id);
    } catch (_) {
      return null;
    }
  }

  /// Submit a proposed area if locality is not present in canonical dropdowns.
  Future<ProposedArea> proposeNewArea({
    required String typedAreaName,
    required String division,
    required String district,
    required String upazilaThana,
    required String submittedByUserId,
  }) async {
    final cleanName = typedAreaName.trim();
    if (cleanName.isEmpty) {
      throw const ValidationError('এরিয়ার নাম লিখুন।');
    }

    final normalized = cleanName.toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

    final proposal = ProposedArea(
      id: const Uuid().v4(),
      typedName: cleanName,
      normalizedName: normalized,
      division: division,
      district: district,
      upazilaThana: upazilaThana,
      submittedByUserId: submittedByUserId,
      status: ProposedAreaStatus.pending,
      createdAt: DateTime.now(),
    );

    _proposedAreas.add(proposal);
    notifyListeners();
    return proposal;
  }

  /// Admin workflow: Approve a proposed area and convert to canonical.
  Future<void> adminApproveProposedArea({
    required String proposalId,
    required String upazilaThanaId,
    required String approvedNameBn,
    required String approvedNameEn,
  }) async {
    final index = _proposedAreas.indexWhere((p) => p.id == proposalId);
    if (index != -1) {
      final updated = ProposedArea(
        id: _proposedAreas[index].id,
        typedName: _proposedAreas[index].typedName,
        normalizedName: _proposedAreas[index].normalizedName,
        division: _proposedAreas[index].division,
        district: _proposedAreas[index].district,
        upazilaThana: _proposedAreas[index].upazilaThana,
        submittedByUserId: _proposedAreas[index].submittedByUserId,
        status: ProposedAreaStatus.approved,
        createdAt: _proposedAreas[index].createdAt,
      );
      _proposedAreas[index] = updated;

      _canonicalAreas.add(CanonicalArea(
        id: const Uuid().v4(),
        upazilaThanaId: upazilaThanaId,
        nameEn: approvedNameEn,
        nameBn: approvedNameBn,
        aliases: [_proposedAreas[index].typedName],
      ));

      notifyListeners();
    }
  }

  /// Admin workflow: Reject or remove a duplicate proposed area.
  Future<void> adminRejectProposedArea(String proposalId) async {
    _proposedAreas.removeWhere((p) => p.id == proposalId);
    notifyListeners();
  }
}
