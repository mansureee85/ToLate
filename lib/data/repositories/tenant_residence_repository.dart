import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../core/services/firebase_service.dart';
import '../models/building_model.dart';
import '../models/property_listing_model.dart';
import '../models/tenant_residence_model.dart';
import 'property_repository.dart';
import 'tenancy_repository.dart';

/// Repository storing tenants' current residence profiles (locally + Firestore)
/// and running automatic Tenant ↔ Owner matching & verification notifications.
class TenantResidenceRepository extends ChangeNotifier {
  static const String _storageKey = 'tolate_tenant_residences_v1';
  static const String _collection = 'tolate_tenant_residences';

  final List<TenantResidenceModel> _residences = [];

  TenantResidenceRepository() {
    _loadPersisted();
  }

  List<TenantResidenceModel> get residences => List.unmodifiable(_residences);

  TenantResidenceModel? getResidenceForTenant(String tenantUserId) {
    for (final r in _residences) {
      if (r.tenantUserId == tenantUserId) return r;
    }
    return null;
  }

  /// Refreshes all tenant residence records from Cloud Firestore (used after login on another phone).
  Future<void> refreshFromCloud() async {
    await _loadPersisted();
  }

  Future<void> _loadPersisted() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _residences
          ..clear()
          ..addAll(
            decoded.map((e) => TenantResidenceModel.fromJson(e as Map<String, dynamic>)),
          );
        notifyListeners();
      }
    } catch (_) {}

    // Also pull cloud residences so owners joining later can match tenants across devices
    if (FirebaseService.isConfigured) {
      try {
        final snap = await FirebaseFirestore.instance
            .collection(_collection)
            .limit(100)
            .get()
            .timeout(const Duration(seconds: 5));
        bool changed = false;
        for (final doc in snap.docs) {
          try {
            final item = TenantResidenceModel.fromJson(doc.data());
            final idx = _residences.indexWhere((r) => r.id == item.id);
            if (idx == -1) {
              _residences.add(item);
              changed = true;
            } else if (item.updatedAt.isAfter(_residences[idx].updatedAt)) {
              _residences[idx] = item;
              changed = true;
            }
          } catch (_) {}
        }
        if (changed) {
          await _savePersisted();
          notifyListeners();
        }
      } catch (_) {}
    }
  }

  Future<void> _savePersisted() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey,
        jsonEncode(_residences.map((r) => r.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<void> _syncOneToCloud(TenantResidenceModel item) async {
    if (!FirebaseService.isConfigured) return;
    try {
      await FirebaseFirestore.instance
          .collection(_collection)
          .doc(item.id)
          .set(item.toJson(), SetOptions(merge: true))
          .timeout(const Duration(seconds: 4));
    } catch (_) {}
  }

  String _norm(String? s) => (s ?? '').trim().toLowerCase();
  String _digits(String? s) => (s ?? '').replaceAll(RegExp(r'[^0-9]'), '');

  /// Core matching heuristic between a tenant's residence and an owner's building/listing.
  bool _isMatch({
    required TenantResidenceModel residence,
    required String targetTitle,
    required String targetDistrict,
    required String targetThana,
    required String targetArea,
    String? targetAddress,
    String? targetOwnerPhone,
  }) {
    final resPhone = _digits(residence.ownerPhone);
    final ownPhone = _digits(targetOwnerPhone);
    final phoneMatch = resPhone.length >= 10 &&
        ownPhone.length >= 10 &&
        resPhone.substring(resPhone.length - 10) ==
            ownPhone.substring(ownPhone.length - 10);

    final resDistrict = _norm(residence.district);
    final tgtDistrict = _norm(targetDistrict);
    final districtMatch = resDistrict.isNotEmpty &&
        tgtDistrict.isNotEmpty &&
        (tgtDistrict.contains(resDistrict) || resDistrict.contains(tgtDistrict));

    final resArea = _norm(residence.area);
    final resThana = _norm(residence.upazilaThana);
    final haystack =
        '${_norm(targetTitle)} ${_norm(targetAddress)} ${_norm(targetArea)} ${_norm(targetThana)}';

    final locationMatch = districtMatch &&
        ((resArea.length >= 2 && haystack.contains(resArea)) ||
            (resThana.length >= 2 && haystack.contains(resThana)));

    final resHouseName = _norm(residence.houseName);
    final resHouseNo = _norm(residence.houseNumber);
    final houseNameMatch = resHouseName.length >= 3 && haystack.contains(resHouseName);
    final houseNoMatch = resHouseNo.isNotEmpty && haystack.contains(resHouseNo);

    return phoneMatch || (locationMatch && (houseNameMatch || houseNoMatch));
  }

  /// Saves or updates a tenant's current residence, syncs to Firestore,
  /// and automatically sends a verification request if a matching owner/listing already exists!
  /// Returns `true` if an automatic match notification was sent to an owner right away.
  Future<bool> saveResidence({
    required String tenantUserId,
    required String tenantName,
    String? tenantPhotoUrl,
    required String houseName,
    required String houseNumber,
    required String flatOrRoomNumber,
    String buildingType = 'ফ্ল্যাট / অ্যাপার্টমেন্ট',
    int? totalBuildingFloors,
    int? floorNumber,
    int? bedrooms,
    int? bathrooms,
    int? balconies,
    double? monthlyRent,
    double? serviceCharge,
    List<String> amenities = const [],
    required String division,
    required String district,
    required String upazilaThana,
    required String area,
    required String detailedAddress,
    required String ownerName,
    String? ownerPhone,
    double? latitude,
    double? longitude,
    String? googleMapsUrl,
    required ResidencePrivacy privacy,
    required PropertyRepository propertyRepo,
    required TenancyRepository tenancyRepo,
  }) async {
    final now = DateTime.now();
    final existingIdx = _residences.indexWhere((r) => r.tenantUserId == tenantUserId);
    TenantResidenceModel model;

    if (existingIdx != -1) {
      model = _residences[existingIdx].copyWith(
        houseName: houseName.trim(),
        houseNumber: houseNumber.trim(),
        flatOrRoomNumber: flatOrRoomNumber.trim(),
        buildingType: buildingType,
        totalBuildingFloors: totalBuildingFloors,
        floorNumber: floorNumber,
        bedrooms: bedrooms,
        bathrooms: bathrooms,
        balconies: balconies,
        monthlyRent: monthlyRent,
        serviceCharge: serviceCharge,
        amenities: amenities,
        division: division.trim(),
        district: district.trim(),
        upazilaThana: upazilaThana.trim(),
        area: area.trim(),
        detailedAddress: detailedAddress.trim(),
        ownerName: ownerName.trim(),
        ownerPhone: ownerPhone?.trim(),
        latitude: latitude,
        longitude: longitude,
        googleMapsUrl: googleMapsUrl?.trim(),
        privacy: privacy,
        updatedAt: now,
      );
      _residences[existingIdx] = model;
    } else {
      model = TenantResidenceModel(
        id: const Uuid().v4(),
        tenantUserId: tenantUserId,
        tenantName: tenantName,
        tenantPhotoUrl: tenantPhotoUrl,
        houseName: houseName.trim(),
        houseNumber: houseNumber.trim(),
        flatOrRoomNumber: flatOrRoomNumber.trim(),
        buildingType: buildingType,
        totalBuildingFloors: totalBuildingFloors,
        floorNumber: floorNumber,
        bedrooms: bedrooms,
        bathrooms: bathrooms,
        balconies: balconies,
        monthlyRent: monthlyRent,
        serviceCharge: serviceCharge,
        amenities: amenities,
        division: division.trim(),
        district: district.trim(),
        upazilaThana: upazilaThana.trim(),
        area: area.trim(),
        detailedAddress: detailedAddress.trim(),
        ownerName: ownerName.trim(),
        ownerPhone: ownerPhone?.trim(),
        latitude: latitude,
        longitude: longitude,
        googleMapsUrl: googleMapsUrl?.trim(),
        privacy: privacy,
        createdAt: now,
        updatedAt: now,
      );
      _residences.insert(0, model);
    }

    // Check against existing listings and buildings for an immediate Auto-Match
    bool matchedNow = false;
    if (!model.isOwnerVerified) {
      // 1. Check published listings
      final allListings = propertyRepo.searchListings(const PropertySearchFilter());
      for (final PropertyListingModel l in allListings) {
        if (l.ownerUserId == tenantUserId || l.ownerUserId.isEmpty) continue;
        if (_isMatch(
          residence: model,
          targetTitle: l.title,
          targetDistrict: l.district,
          targetThana: l.upazilaThana,
          targetArea: l.area,
          targetAddress: l.addressText,
        )) {
          try {
            final conn = await tenancyRepo.sendTenancyRequest(
              listingId: l.id,
              listingTitle: '${model.houseName.isNotEmpty ? model.houseName : l.title} (অটো-ম্যাচ)',
              buildingId: l.buildingId,
              unitId: l.unitId,
              ownerUserId: l.ownerUserId,
              ownerName: l.ownerDisplayName ?? model.ownerName,
              tenantUserId: tenantUserId,
              tenantName: tenantName,
              tenantPhotoUrl: tenantPhotoUrl,
            );
            model = model.copyWith(
              matchNotificationSent: true,
              matchedOwnerUserId: l.ownerUserId,
              matchedListingId: l.id,
              matchedBuildingId: l.buildingId,
              matchedConnectionId: conn.id,
              updatedAt: DateTime.now(),
            );
            final i = _residences.indexWhere((r) => r.id == model.id);
            if (i != -1) _residences[i] = model;
            matchedNow = true;
            break;
          } catch (_) {}
        }
      }

      // 2. Check registered buildings if no listing matched yet
      if (!matchedNow) {
        for (final BuildingModel b in propertyRepo.buildings) {
          if (b.ownerUserId == tenantUserId || b.ownerUserId.isEmpty) continue;
          final bTitle = (b.buildingName ?? b.area).trim();
          if (_isMatch(
            residence: model,
            targetTitle: bTitle,
            targetDistrict: b.district,
            targetThana: b.upazilaThana,
            targetArea: b.area,
            targetAddress: b.addressText,
            targetOwnerPhone: b.contactPhone,
          )) {
            try {
              final conn = await tenancyRepo.sendTenancyRequest(
                listingId: b.id,
                listingTitle: '$bTitle (অটো-ম্যাচ)',
                buildingId: b.id,
                ownerUserId: b.ownerUserId,
                ownerName: model.ownerName.isNotEmpty ? model.ownerName : 'বাড়ির মালিক',
                tenantUserId: tenantUserId,
                tenantName: tenantName,
                tenantPhotoUrl: tenantPhotoUrl,
              );
              model = model.copyWith(
                matchNotificationSent: true,
                matchedOwnerUserId: b.ownerUserId,
                matchedBuildingId: b.id,
                matchedConnectionId: conn.id,
                updatedAt: DateTime.now(),
              );
              final i = _residences.indexWhere((r) => r.id == model.id);
              if (i != -1) _residences[i] = model;
              matchedNow = true;
              break;
            } catch (_) {}
          }
        }
      }
    }

    await _savePersisted();
    await _syncOneToCloud(model);
    notifyListeners();
    return matchedNow;
  }

  /// Called when an Owner logs in or adds a Building/Listing later:
  /// Scans all unverified tenant residences and auto-sends verification notifications
  /// to the owner whenever house name, house number, location, or phone matches!
  Future<int> checkAndNotifyMatchesForOwner({
    required String ownerUserId,
    required String ownerName,
    String? ownerPhone,
    required String targetId,
    required String targetTitle,
    String? buildingId,
    required String district,
    required String upazilaThana,
    required String area,
    String? addressText,
    required TenancyRepository tenancyRepo,
  }) async {
    int matchCount = 0;
    for (int i = 0; i < _residences.length; i++) {
      final res = _residences[i];
      if (res.tenantUserId == ownerUserId || res.isOwnerVerified) continue;
      if (res.matchNotificationSent && res.matchedOwnerUserId == ownerUserId) continue;

      if (_isMatch(
        residence: res,
        targetTitle: targetTitle,
        targetDistrict: district,
        targetThana: upazilaThana,
        targetArea: area,
        targetAddress: addressText,
        targetOwnerPhone: ownerPhone,
      )) {
        try {
          final conn = await tenancyRepo.sendTenancyRequest(
            listingId: targetId,
            listingTitle: '$targetTitle • ${res.houseName.isNotEmpty ? res.houseName : 'বাড়ি নং ${res.houseNumber}'} (অটো-ম্যাচ)',
            buildingId: buildingId,
            ownerUserId: ownerUserId,
            ownerName: ownerName,
            tenantUserId: res.tenantUserId,
            tenantName: res.tenantName,
            tenantPhotoUrl: res.tenantPhotoUrl,
          );
          final updated = res.copyWith(
            matchNotificationSent: true,
            matchedOwnerUserId: ownerUserId,
            matchedListingId: targetId,
            matchedBuildingId: buildingId,
            matchedConnectionId: conn.id,
            updatedAt: DateTime.now(),
          );
          _residences[i] = updated;
          await _syncOneToCloud(updated);
          matchCount++;
        } catch (_) {}
      }
    }
    if (matchCount > 0) {
      await _savePersisted();
      notifyListeners();
    }
    return matchCount;
  }

  /// Called when the Owner accepts a tenancy verification request in Notifications:
  /// Marks the tenant's current residence as permanently Verified by Owner!
  Future<void> markVerifiedByOwner({
    required String tenantUserId,
    required String ownerUserId,
    String? listingId,
    String? buildingId,
    String? connectionId,
  }) async {
    final idx = _residences.indexWhere((r) => r.tenantUserId == tenantUserId);
    if (idx == -1) return;
    final updated = _residences[idx].copyWith(
      isOwnerVerified: true,
      matchNotificationSent: true,
      matchedOwnerUserId: ownerUserId,
      matchedListingId: listingId,
      matchedBuildingId: buildingId,
      matchedConnectionId: connectionId,
      updatedAt: DateTime.now(),
    );
    _residences[idx] = updated;
    await _savePersisted();
    await _syncOneToCloud(updated);
    notifyListeners();
  }
}
