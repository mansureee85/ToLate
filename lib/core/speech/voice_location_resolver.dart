import '../../data/models/location_models.dart';
import '../../data/repositories/location_repository.dart';

/// Resolved administrative location hierarchy mapped from spoken Bangla/English terms.
class ResolvedVoiceLocation {
  final LocationDivision? division;
  final LocationDistrict? district;
  final LocationUpazilaThana? upazila;
  final LocationUnionWard? unionWard;
  final String? canonicalAreaName;
  final String? customAreaText;

  const ResolvedVoiceLocation({
    this.division,
    this.district,
    this.upazila,
    this.unionWard,
    this.canonicalAreaName,
    this.customAreaText,
  });
}

/// Automatically resolves Bangladesh administrative hierarchy (Division -> District -> Upazila -> Union/Ward -> Area)
/// even when the user only mentions a partial place name (e.g., "রাজশাহী" -> Division: রাজশাহী + District: রাজশাহী).
class VoiceLocationResolver {
  static String _normalize(String? raw) {
    if (raw == null) return '';
    return raw
        .trim()
        .toLowerCase()
        .replaceAll('বিভাগ', '')
        .replaceAll('জেলা', '')
        .replaceAll('উপজেলা', '')
        .replaceAll('থানা', '')
        .replaceAll('এলাকায়', '')
        .replaceAll('এলাকা', '')
        .replaceAll('division', '')
        .replaceAll('district', '')
        .replaceAll('upazila', '')
        .replaceAll('thana', '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static bool _matches(String query, String nameBn, String nameEn) {
    if (query.isEmpty) return false;
    final bn = _normalize(nameBn);
    final en = _normalize(nameEn);
    return bn == query ||
        en == query ||
        (query.length >= 3 && (bn.contains(query) || en.contains(query))) ||
        (bn.length >= 3 && query.contains(bn)) ||
        (en.length >= 3 && query.contains(en));
  }

  static ResolvedVoiceLocation resolve({
    required LocationRepository repo,
    String? divisionText,
    String? districtText,
    String? upazilaText,
    String? unionWardText,
    String? areaText,
  }) {
    final divQ = _normalize(divisionText);
    final distQ = _normalize(districtText);
    final upaQ = _normalize(upazilaText);
    final unionQ = _normalize(unionWardText);
    final areaQ = _normalize(areaText);

    LocationDivision? division;
    LocationDistrict? district;
    LocationUpazilaThana? upazila;
    LocationUnionWard? unionWard;
    String? canonicalAreaName;
    String? customAreaText = areaText?.trim().isNotEmpty == true ? areaText!.trim() : null;

    // 1. Try matching District first (if provided)
    if (distQ.isNotEmpty) {
      for (final d in repo.districts) {
        if (_matches(distQ, d.nameBn, d.nameEn)) {
          district = d;
          division = repo.getDivisionById(d.divisionId);
          break;
        }
      }
    }

    // 2. Try matching Division if still null
    if (division == null && divQ.isNotEmpty) {
      for (final dv in repo.divisions) {
        if (_matches(divQ, dv.nameBn, dv.nameEn)) {
          division = dv;
          break;
        }
      }
    }

    // 3. Try matching Upazila / Thana (prefer within resolved District if available, else search all)
    final candidateUpazilaQueries = [
      if (upaQ.isNotEmpty) upaQ,
      if (upaQ.isEmpty && areaQ.isNotEmpty) areaQ,
    ];

    for (final q in candidateUpazilaQueries) {
      final pool = district != null
          ? repo.getUpazilasForDistrict(district.id)
          : repo.upazilas;

      for (final u in pool) {
        if (_matches(q, u.nameBn, u.nameEn)) {
          upazila = u;
          district ??= repo.getDistrictById(u.districtId);
          if (district != null) {
            division ??= repo.getDivisionById(district.divisionId);
          }
          // If areaText was actually the upazila name itself, don't duplicate in customAreaText
          if (upaQ.isEmpty && areaQ == q) {
            customAreaText = null;
          }
          break;
        }
      }
      if (upazila != null) break;
    }

    // 4. If user only spoke a Division name that is also a major District (e.g., "রাজশাহী", "ঢাকা", "সিলেট")
    if (district == null && division != null && distQ.isEmpty && upazila == null) {
      final divDistricts = repo.getDistrictsForDivision(division.id);
      for (final d in divDistricts) {
        if (_normalize(d.nameBn) == _normalize(division.nameBn)) {
          district = d;
          break;
        }
      }
    }

    // 5. Match Union / Ward under resolved Upazila
    if (upazila != null && unionQ.isNotEmpty) {
      final wards = repo.getUnionsAndWardsForUpazila(upazila.id);
      for (final w in wards) {
        if (_matches(unionQ, w.nameBn, w.nameEn)) {
          unionWard = w;
          break;
        }
      }
    }

    // 6. Match Canonical Area under resolved Upazila
    if (upazila != null && areaQ.isNotEmpty) {
      final areas = repo.getAreasForUpazila(upazila.id);
      for (final a in areas) {
        if (_matches(areaQ, a.nameBn, a.nameEn)) {
          canonicalAreaName = a.nameBn;
          customAreaText = null;
          break;
        }
      }
    }

    return ResolvedVoiceLocation(
      division: division,
      district: district,
      upazila: upazila,
      unionWard: unionWard,
      canonicalAreaName: canonicalAreaName,
      customAreaText: customAreaText,
    );
  }
}
