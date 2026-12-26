import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../core/constants/property_enums.dart';
import '../../core/services/firebase_service.dart';
import '../models/building_model.dart';
import '../models/property_listing_model.dart';
import '../models/property_unit_model.dart';
import '../models/saved_search_alert_model.dart';

/// Filter criteria for querying property listings.
class PropertySearchFilter {
  final PropertyIntent? intent;
  final String? division;
  final String? district;
  final String? upazilaThana;
  final String? unionWard;
  final String? area;
  final double? minPrice;
  final double? maxPrice;
  final int? minBedrooms;
  final int? minBathrooms;
  final int? floorNumber;
  final double? minAreaSqFt;
  final double? maxAreaSqFt;
  final String? tenantPreference;
  final List<String>? requiredAmenities;

  const PropertySearchFilter({
    this.intent,
    this.division,
    this.district,
    this.upazilaThana,
    this.unionWard,
    this.area,
    this.minPrice,
    this.maxPrice,
    this.minBedrooms,
    this.minBathrooms,
    this.floorNumber,
    this.minAreaSqFt,
    this.maxAreaSqFt,
    this.tenantPreference,
    this.requiredAmenities,
  });
}

/// Property, Building, and Unit Repository.
class PropertyRepository extends ChangeNotifier {
  static const String _listingsStorageKey = 'tolate_listings_v1';
  static const String _buildingsStorageKey = 'tolate_buildings_v1';
  static const String _alertsStorageKey = 'tolate_saved_alerts_v1';

  // Pure database collections (Zero dummy data seeded in production!)
  final List<BuildingModel> _buildings = [];
  final List<PropertyUnitModel> _units = [];
  final List<PropertyListingModel> _listings = [];
  final Set<String> _favoriteListingIds = {};
  final List<String> _compareListingIds = [];
  final List<SavedSearchAlertModel> _savedAlerts = [];

  final bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isOfflineCachedMode = false;
  DateTime? _lastSyncedAt;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _listingsSub;

  bool get isOfflineCachedMode => _isOfflineCachedMode;
  DateTime? get lastSyncedAt => _lastSyncedAt;

  static const int availabilityReminderDays = 7;
  static const int maxCompareCount = 3;

  PropertyRepository() {
    _loadPersistedData();
    _startRealtimeListingsListener();
  }

  /// Real-time Firestore listener so any listing posted/edited/deleted on one device
  /// appears immediately on Web and all other phones.
  void _startRealtimeListingsListener() {
    try {
      final firestore = FirebaseService.firestore;
      if (firestore == null || !FirebaseService.isConfigured) return;
      _listingsSub?.cancel();
      _listingsSub = firestore
          .collection('listings')
          .where('status', isEqualTo: 'published')
          .snapshots()
          .listen(
        (snapshot) {
          final cloudIds = <String>{};
          for (final doc in snapshot.docs) {
            try {
              final data = Map<String, dynamic>.from(doc.data());
              data['id'] ??= doc.id;
              final listing = PropertyListingModel.fromJson(data);
              cloudIds.add(listing.id);
              final idx = _listings.indexWhere((l) => l.id == listing.id);
              if (idx == -1) {
                _listings.add(listing);
              } else {
                _listings[idx] = listing;
              }
            } catch (_) {}
          }
          // Backfill any locally cached published listings not yet in cloud
          for (final local in List<PropertyListingModel>.from(_listings)) {
            if (local.status == ListingStatus.published &&
                !cloudIds.contains(local.id)) {
              final json = local.toJson();
              json['photoUrls'] = local.photoUrls
                  .where((u) => !u.startsWith('data:') || u.length <= 280000)
                  .toList();
              firestore
                  .collection('listings')
                  .doc(local.id)
                  .set(json, SetOptions(merge: true))
                  .catchError((_) {});
            }
          }
          _isOfflineCachedMode = false;
          _lastSyncedAt = DateTime.now();
          _savePersistedListings();
          notifyListeners();
        },
        onError: (e) {
          debugPrint('[PropertyRepository] Realtime listener error: $e');
        },
      );
    } catch (e) {
      debugPrint('[PropertyRepository] Could not start realtime listener: $e');
    }
  }

  @override
  void dispose() {
    _listingsSub?.cancel();
    super.dispose();
  }

  List<SavedSearchAlertModel> get savedAlerts => List.unmodifiable(_savedAlerts);

  Future<void> _loadPersistedData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawListings = prefs.getString(_listingsStorageKey);
      if (rawListings != null && rawListings.isNotEmpty) {
        final decoded = jsonDecode(rawListings) as List<dynamic>;
        for (final item in decoded) {
          final parsed = PropertyListingModel.fromJson(item as Map<String, dynamic>);
          if (_listings.indexWhere((l) => l.id == parsed.id) == -1) {
            _listings.add(parsed);
          }
        }
      }
      final rawBuildings = prefs.getString(_buildingsStorageKey);
      if (rawBuildings != null && rawBuildings.isNotEmpty) {
        final decoded = jsonDecode(rawBuildings) as List<dynamic>;
        for (final item in decoded) {
          final parsed = BuildingModel.fromJson(item as Map<String, dynamic>);
          if (_buildings.indexWhere((b) => b.id == parsed.id) == -1) {
            _buildings.add(parsed);
          }
        }
      }
      final rawAlerts = prefs.getString(_alertsStorageKey);
      if (rawAlerts != null && rawAlerts.isNotEmpty) {
        final decoded = jsonDecode(rawAlerts) as List<dynamic>;
        _savedAlerts
          ..clear()
          ..addAll(
            decoded.map((e) => SavedSearchAlertModel.fromJson(e as Map<String, dynamic>)),
          );
      }
      notifyListeners();
    } catch (_) {
      // Safe fallback in test or fresh environments.
    }
    fetchListingsFromCloud();
  }

  Future<void> _savePersistedListings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _listingsStorageKey,
        jsonEncode(_listings.map((l) => l.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<void> _savePersistedBuildings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _buildingsStorageKey,
        jsonEncode(_buildings.map((b) => b.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<void> _savePersistedAlerts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _alertsStorageKey,
        jsonEncode(_savedAlerts.map((a) => a.toJson()).toList()),
      );
    } catch (_) {}
  }

  List<PropertyListingModel> get publishedListings => _listings
      .where((item) => item.status == ListingStatus.published)
      .toList();

  List<BuildingModel> get buildings => List.unmodifiable(_buildings);
  List<PropertyUnitModel> get units => List.unmodifiable(_units);
  Set<String> get favoriteListingIds => Set.unmodifiable(_favoriteListingIds);

  // ---------------------------------------------------------------------------
  // BUILDING MANAGEMENT
  // ---------------------------------------------------------------------------

  Future<BuildingModel> createBuilding({
    required String ownerUserId,
    String? buildingName,
    required String division,
    required String district,
    required String upazilaThana,
    String? unionWard,
    required String area,
    required String addressText,
    double? latitude,
    double? longitude,
    String? googleMapsUrl,
    String? contactPhone,
    String? gasType,
    required int totalFloors,
    String buildingType = 'ফ্ল্যাট / অ্যাপার্টমেন্ট ভবন',
    List<String> commonAmenities = const [],
    List<BuildingUnitTemplate> unitTemplates = const [],
    List<String> photoUrls = const [],
    String? videoUrl,
  }) async {
    final building = BuildingModel(
      id: const Uuid().v4(),
      ownerUserId: ownerUserId,
      buildingName: buildingName,
      division: division,
      district: district,
      upazilaThana: upazilaThana,
      unionWard: unionWard,
      area: area,
      addressText: addressText,
      latitude: latitude,
      longitude: longitude,
      googleMapsUrl: googleMapsUrl,
      contactPhone: contactPhone,
      gasType: gasType,
      totalFloors: totalFloors,
      buildingType: buildingType,
      commonAmenities: commonAmenities,
      unitTemplates: unitTemplates,
      photoUrls: photoUrls,
      videoUrl: videoUrl,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    _buildings.insert(0, building);
    notifyListeners();
    await _savePersistedBuildings();

    // Sync to Cloud Firestore if connected
    try {
      final firestore = FirebaseService.firestore;
      if (firestore != null && FirebaseService.isConfigured) {
        await firestore
            .collection('buildings')
            .doc(building.id)
            .set(building.toJson())
            .timeout(const Duration(seconds: 4));
      }
    } catch (e) {
      debugPrint('[PropertyRepository] Firestore building sync: $e');
    }

    return building;
  }

  BuildingModel? getBuildingById(String id) {
    try {
      return _buildings.firstWhere((b) => b.id == id);
    } catch (_) {
      return null;
    }
  }

  List<BuildingModel> getBuildingsForOwner(String ownerUserId) {
    return _buildings.where((b) => b.ownerUserId == ownerUserId).toList();
  }

  // ---------------------------------------------------------------------------
  // UNIT MANAGEMENT (Independent multi-unit model)
  // ---------------------------------------------------------------------------

  Future<PropertyUnitModel> createUnit({
    String? buildingId,
    String? unitNumber,
    int? floorNumber,
    required PropertyIntent propertyIntent,
    int bedrooms = 1,
    int bathrooms = 1,
    int balconies = 0,
    required double areaSqFt,
    required double rentOrSalePrice,
    double? advanceDepositAmount,
    double? serviceCharge,
    List<String> unitAmenities = const [],
    List<String> photoUrls = const [],
    String? videoUrl,
    required DateTime availableFromDate,
    required String createdByUserId,
  }) async {
    final unit = PropertyUnitModel(
      id: const Uuid().v4(),
      buildingId: buildingId,
      unitNumber: unitNumber,
      floorNumber: floorNumber,
      propertyIntent: propertyIntent,
      bedrooms: bedrooms,
      bathrooms: bathrooms,
      balconies: balconies,
      areaSqFt: areaSqFt,
      rentOrSalePrice: rentOrSalePrice,
      advanceDepositAmount: advanceDepositAmount,
      serviceCharge: serviceCharge,
      unitAmenities: unitAmenities,
      photoUrls: photoUrls,
      videoUrl: videoUrl,
      availableFromDate: availableFromDate,
      createdByUserId: createdByUserId,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    _units.add(unit);

    // Sync to Cloud Firestore in background (non-blocking, with timeout)
    try {
      final firestore = FirebaseService.firestore;
      if (firestore != null && FirebaseService.isConfigured) {
        await firestore
            .collection('units')
            .doc(unit.id)
            .set(unit.toJson())
            .timeout(const Duration(seconds: 4));
      }
    } catch (e) {
      debugPrint('[PropertyRepository] Firestore unit sync: $e');
    }

    notifyListeners();
    return unit;
  }

  List<PropertyUnitModel> getUnitsForBuilding(String buildingId) {
    return _units.where((u) => u.buildingId == buildingId).toList();
  }

  Future<void> updateUnitStatus({
    required String unitId,
    required UnitAvailabilityStatus newStatus,
  }) async {
    final index = _units.indexWhere((u) => u.id == unitId);
    if (index != -1) {
      _units[index] = _units[index].copyWith(
        availabilityStatus: newStatus,
        updatedAt: DateTime.now(),
      );
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // LISTING MANAGEMENT
  // ---------------------------------------------------------------------------

  Future<PropertyListingModel> createListing(PropertyListingModel listing) async {
    _listings.insert(0, listing);
    notifyListeners();
    await _savePersistedListings();

    // Best-effort sync to Cloud Firestore (skip oversized data-URI photos)
    try {
      final firestore = FirebaseService.firestore;
      if (firestore != null && FirebaseService.isConfigured) {
        final json = listing.toJson();
        final cloudPhotos = listing.photoUrls.where((p) => p.startsWith('http')).toList();
        json['photoUrls'] = cloudPhotos;
        await firestore
            .collection('listings')
            .doc(listing.id)
            .set(json)
            .timeout(const Duration(seconds: 4));
      }
    } catch (e) {
      debugPrint('[PropertyRepository] Firestore listing sync: $e');
    }

    return listing;
  }

  /// Updates a listing's title, description, price, phone, or negotiable flag locally & in Firestore.
  Future<void> updateListing({
    required String listingId,
    required String title,
    required String description,
    required double price,
    double? serviceCharge,
    String? contactPhone,
    bool? isPriceNegotiable,
  }) async {
    final index = _listings.indexWhere((l) => l.id == listingId);
    if (index == -1) return;
    final updated = _listings[index].copyWith(
      title: title.trim(),
      description: description.trim(),
      price: price,
      serviceCharge: serviceCharge,
      contactPhone: contactPhone,
      isPriceNegotiable: isPriceNegotiable,
      updatedAt: DateTime.now(),
    );
    _listings[index] = updated;
    notifyListeners();
    await _savePersistedListings();
    try {
      final firestore = FirebaseService.firestore;
      if (firestore != null && FirebaseService.isConfigured) {
        await firestore
            .collection('listings')
            .doc(listingId)
            .update({
              'title': updated.title,
              'description': updated.description,
              'price': updated.price,
              'serviceCharge': updated.serviceCharge,
              'contactPhone': updated.contactPhone,
              'isPriceNegotiable': updated.isPriceNegotiable,
              'updatedAt': updated.updatedAt.toIso8601String(),
            })
            .timeout(const Duration(seconds: 4));
      }
    } catch (_) {}
  }

  /// Attaches an auto-generated poster image as the cover photo of an existing listing.
  Future<void> attachPosterPhoto(String listingId, String posterUrl) async {
    final index = _listings.indexWhere((l) => l.id == listingId);
    if (index == -1) return;
    final current = _listings[index];
    final updatedPhotos = [
      posterUrl,
      ...current.photoUrls.where((u) => u != posterUrl),
    ];
    final nowIso = DateTime.now().toIso8601String();
    final updated = PropertyListingModel.fromJson({
      ...current.toJson(),
      'photoUrls': updatedPhotos,
      'updatedAt': nowIso,
    });
    _listings[index] = updated;
    notifyListeners();
    await _savePersistedListings();
    try {
      final firestore = FirebaseService.firestore;
      if (firestore != null && FirebaseService.isConfigured) {
        await firestore.collection('listings').doc(listingId).update({
          'photoUrls': updatedPhotos,
          'updatedAt': updated.updatedAt.toIso8601String(),
        }).timeout(const Duration(seconds: 5));
      }
    } catch (_) {}
  }

  /// Permanently deletes a listing locally & from Firestore.
  Future<void> deleteListing(String listingId) async {
    _listings.removeWhere((l) => l.id == listingId);
    _favoriteListingIds.remove(listingId);
    _compareListingIds.remove(listingId);
    notifyListeners();
    await _savePersistedListings();
    try {
      final firestore = FirebaseService.firestore;
      if (firestore != null && FirebaseService.isConfigured) {
        await firestore
            .collection('listings')
            .doc(listingId)
            .delete()
            .timeout(const Duration(seconds: 4));
      }
    } catch (_) {}
  }

  /// Permanently deletes a saved building locally & from Firestore.
  Future<void> deleteBuilding(String buildingId) async {
    _buildings.removeWhere((b) => b.id == buildingId);
    notifyListeners();
    await _savePersistedBuildings();
    try {
      final firestore = FirebaseService.firestore;
      if (firestore != null && FirebaseService.isConfigured) {
        await firestore
            .collection('buildings')
            .doc(buildingId)
            .delete()
            .timeout(const Duration(seconds: 4));
      }
    } catch (_) {}
  }

  /// Increments the real view count when a user opens a property listing.
  Future<void> incrementViewCount(String listingId) async {
    final index = _listings.indexWhere((l) => l.id == listingId);
    if (index == -1) return;
    final updated = _listings[index].copyWith(
      viewCount: _listings[index].viewCount + 1,
    );
    _listings[index] = updated;
    notifyListeners();
    await _savePersistedListings();
  }

  /// Toggle "ভাড়া হয়ে গেছে / বিক্রি হয়ে গেছে" status for owner's listing.
  Future<void> toggleOccupiedOrSold(String listingId) async {
    final index = _listings.indexWhere((l) => l.id == listingId);
    if (index == -1) return;
    final updated = _listings[index].copyWith(
      isOccupiedOrSold: !_listings[index].isOccupiedOrSold,
      updatedAt: DateTime.now(),
    );
    _listings[index] = updated;
    notifyListeners();
    await _savePersistedListings();
    try {
      final firestore = FirebaseService.firestore;
      if (firestore != null && FirebaseService.isConfigured) {
        await firestore
            .collection('listings')
            .doc(listingId)
            .update({'isOccupiedOrSold': updated.isOccupiedOrSold})
            .timeout(const Duration(seconds: 4));
      }
    } catch (_) {}
  }

  /// Toggle Featured / Boosted status so listing appears pinned at top of feed.
  Future<void> toggleFeaturedBoost(String listingId) async {
    final index = _listings.indexWhere((l) => l.id == listingId);
    if (index == -1) return;
    final updated = _listings[index].copyWith(
      isFeatured: !_listings[index].isFeatured,
      updatedAt: DateTime.now(),
    );
    _listings[index] = updated;
    notifyListeners();
    await _savePersistedListings();
    try {
      final firestore = FirebaseService.firestore;
      if (firestore != null && FirebaseService.isConfigured) {
        await firestore
            .collection('listings')
            .doc(listingId)
            .update({'isFeatured': updated.isFeatured})
            .timeout(const Duration(seconds: 4));
      }
    } catch (_) {}
  }

  /// Pull listings from Cloud Firestore with offline/slow-network cache fallback.
  Future<void> fetchListingsFromCloud() async {
    try {
      final firestore = FirebaseService.firestore;
      if (firestore != null && FirebaseService.isConfigured) {
        final snapshot = await firestore
            .collection('listings')
            .where('status', isEqualTo: 'published')
            .get()
            .timeout(const Duration(seconds: 5));
        for (final doc in snapshot.docs) {
          final listing = PropertyListingModel.fromJson(doc.data());
          final idx = _listings.indexWhere((l) => l.id == listing.id);
          if (idx == -1) {
            _listings.add(listing);
          } else {
            _listings[idx] = listing;
          }
        }
        _isOfflineCachedMode = false;
        _lastSyncedAt = DateTime.now();
        await _savePersistedListings();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('[PropertyRepository] Offline/slow-network cache active: $e');
      if (_listings.isNotEmpty) {
        _isOfflineCachedMode = true;
        notifyListeners();
      }
    }
  }

  /// Owner's active listings that haven't been re-confirmed for 7+ days.
  List<PropertyListingModel> getListingsNeedingAvailabilityCheck(
    String ownerUserId, {
    DateTime? now,
  }) {
    final ref = now ?? DateTime.now();
    return _listings.where((l) {
      if (l.ownerUserId != ownerUserId) return false;
      if (l.status != ListingStatus.published || l.isOccupiedOrSold) return false;
      return ref.difference(l.lastConfirmedAt).inDays >= availabilityReminderDays;
    }).toList();
  }

  /// Owner confirms "হ্যাঁ, এখনো খালি আছে" -> refreshes [lastConfirmedAt].
  Future<void> confirmStillAvailable(String listingId) async {
    final index = _listings.indexWhere((l) => l.id == listingId);
    if (index == -1) return;
    final now = DateTime.now();
    _listings[index] = _listings[index].copyWith(
      lastConfirmedAt: now,
      isOccupiedOrSold: false,
      updatedAt: now,
    );
    notifyListeners();
    await _savePersistedListings();
    try {
      final firestore = FirebaseService.firestore;
      if (firestore != null && FirebaseService.isConfigured) {
        await firestore.collection('listings').doc(listingId).update({
          'lastConfirmedAt': now.toIso8601String(),
          'isOccupiedOrSold': false,
          'updatedAt': now.toIso8601String(),
        }).timeout(const Duration(seconds: 4));
      }
    } catch (_) {}
  }

  Future<void> updateListingStatus({
    required String listingId,
    required ListingStatus status,
    String? rejectionReason,
  }) async {
    final index = _listings.indexWhere((l) => l.id == listingId);
    if (index != -1) {
      _listings[index] = _listings[index].copyWith(
        status: status,
        rejectionReason: rejectionReason,
        publishedAt: status == ListingStatus.published ? DateTime.now() : _listings[index].publishedAt,
        updatedAt: DateTime.now(),
      );
      notifyListeners();
    }
  }

  List<PropertyListingModel> getListingsForOwner(String ownerUserId) {
    return _listings.where((l) => l.ownerUserId == ownerUserId).toList();
  }

  PropertyListingModel? getListingById(String id) {
    try {
      return _listings.firstWhere((l) => l.id == id);
    } catch (_) {
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // SEARCH & FILTERING (Real-time Backend Matching)
  // ---------------------------------------------------------------------------

  List<PropertyListingModel> searchListings(PropertySearchFilter filter) {
    return publishedListings.where((listing) {
      if (filter.intent != null && listing.propertyIntent != filter.intent) {
        return false;
      }
      if (filter.division != null &&
          filter.division!.isNotEmpty &&
          listing.division != filter.division) {
        return false;
      }
      if (filter.district != null &&
          filter.district!.isNotEmpty &&
          listing.district != filter.district) {
        return false;
      }
      if (filter.upazilaThana != null &&
          filter.upazilaThana!.isNotEmpty &&
          listing.upazilaThana != filter.upazilaThana) {
        return false;
      }
      if (filter.unionWard != null &&
          filter.unionWard!.isNotEmpty &&
          listing.unionWard != null &&
          !listing.unionWard!.toLowerCase().contains(filter.unionWard!.toLowerCase())) {
        return false;
      }
      if (filter.area != null &&
          filter.area!.isNotEmpty &&
          !listing.area.toLowerCase().contains(filter.area!.toLowerCase())) {
        return false;
      }
      if (filter.minPrice != null && listing.price < filter.minPrice!) {
        return false;
      }
      if (filter.maxPrice != null && listing.price > filter.maxPrice!) {
        return false;
      }
      if (filter.minBedrooms != null && listing.bedrooms < filter.minBedrooms!) {
        return false;
      }
      if (filter.minBathrooms != null && listing.bathrooms < filter.minBathrooms!) {
        return false;
      }
      if (filter.floorNumber != null && listing.floorNumber != filter.floorNumber) {
        return false;
      }
      if (filter.minAreaSqFt != null && listing.areaSqFt < filter.minAreaSqFt!) {
        return false;
      }
      if (filter.maxAreaSqFt != null && listing.areaSqFt > filter.maxAreaSqFt!) {
        return false;
      }
      if (filter.tenantPreference != null &&
          filter.tenantPreference!.isNotEmpty &&
          filter.tenantPreference != 'যেকোনো' &&
          listing.tenantPreference != null &&
          listing.tenantPreference != 'যেকোনো' &&
          listing.tenantPreference != filter.tenantPreference) {
        return false;
      }
      if (filter.requiredAmenities != null && filter.requiredAmenities!.isNotEmpty) {
        for (final amenity in filter.requiredAmenities!) {
          if (!listing.amenities.contains(amenity)) {
            return false;
          }
        }
      }
      return true;
    }).toList()
      ..sort((a, b) {
        // Featured listings always appear first, then non-occupied, then newest.
        if (a.isFeatured != b.isFeatured) return a.isFeatured ? -1 : 1;
        if (a.isOccupiedOrSold != b.isOccupiedOrSold) {
          return a.isOccupiedOrSold ? 1 : -1;
        }
        return b.createdAt.compareTo(a.createdAt);
      });
  }

  // ---------------------------------------------------------------------------
  // SAVED SEARCH ALERTS
  // ---------------------------------------------------------------------------

  Future<SavedSearchAlertModel> saveSearchAlert({
    required String title,
    PropertyIntent? intent,
    String? district,
    String? area,
    double? maxPrice,
    String? tenantPreference,
  }) async {
    final alert = SavedSearchAlertModel(
      id: const Uuid().v4(),
      title: title.trim(),
      intent: intent,
      district: district,
      area: area,
      maxPrice: maxPrice,
      tenantPreference: tenantPreference,
      createdAt: DateTime.now(),
    );
    _savedAlerts.insert(0, alert);
    notifyListeners();
    await _savePersistedAlerts();
    return alert;
  }

  Future<void> deleteSearchAlert(String alertId) async {
    _savedAlerts.removeWhere((a) => a.id == alertId);
    notifyListeners();
    await _savePersistedAlerts();
  }

  List<PropertyListingModel> getMatchingListingsForAlert(
    SavedSearchAlertModel alert,
  ) {
    return searchListings(
      PropertySearchFilter(
        intent: alert.intent,
        district: alert.district,
        area: alert.area,
        maxPrice: alert.maxPrice,
        tenantPreference: alert.tenantPreference,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // FAVORITES
  // ---------------------------------------------------------------------------

  void toggleFavorite(String listingId) {
    if (_favoriteListingIds.contains(listingId)) {
      _favoriteListingIds.remove(listingId);
    } else {
      _favoriteListingIds.add(listingId);
    }
    notifyListeners();
  }

  bool isFavorite(String listingId) => _favoriteListingIds.contains(listingId);

  List<PropertyListingModel> get favoriteListings {
    return publishedListings
        .where((l) => _favoriteListingIds.contains(l.id))
        .toList();
  }

  // ---------------------------------------------------------------------------
  // COMPARE PROPERTIES (UP TO 3 SIDE-BY-SIDE)
  // ---------------------------------------------------------------------------

  List<String> get compareListingIds => List.unmodifiable(_compareListingIds);

  bool isInCompare(String listingId) => _compareListingIds.contains(listingId);

  /// Adds or removes [listingId] from comparison list.
  /// Returns `false` if already at [maxCompareCount] (3) when trying to add.
  bool toggleCompare(String listingId) {
    if (_compareListingIds.contains(listingId)) {
      _compareListingIds.remove(listingId);
      notifyListeners();
      return true;
    }
    if (_compareListingIds.length >= maxCompareCount) {
      return false;
    }
    _compareListingIds.add(listingId);
    notifyListeners();
    return true;
  }

  void clearCompare() {
    _compareListingIds.clear();
    notifyListeners();
  }

  List<PropertyListingModel> get compareListings {
    return _compareListingIds
        .map(getListingById)
        .whereType<PropertyListingModel>()
        .toList();
  }
}

