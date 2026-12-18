import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../core/services/firebase_service.dart';
import '../models/shifting_service_ad_model.dart';

/// Repository for collected Pickup Van / House Shifting / WiFi / AC Service Ads.
class ShiftingServiceRepository extends ChangeNotifier {
  static const String _storageKey = 'tolate_shifting_service_ads_v1';

  final List<ShiftingServiceAdModel> _ads = [];

  ShiftingServiceRepository() {
    _load();
  }

  List<ShiftingServiceAdModel> get ads => List.unmodifiable(_ads);

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _ads
          ..clear()
          ..addAll(
            decoded.map((e) => ShiftingServiceAdModel.fromJson(e as Map<String, dynamic>)),
          );
        notifyListeners();
      }
    } catch (_) {}
    _fetchFromCloud();
  }

  Future<void> _fetchFromCloud() async {
    try {
      final firestore = FirebaseService.firestore;
      if (firestore == null || !FirebaseService.isConfigured) return;
      final snap = await firestore
          .collection('shifting_service_ads')
          .get()
          .timeout(const Duration(seconds: 4));
      for (final doc in snap.docs) {
        final ad = ShiftingServiceAdModel.fromJson(doc.data());
        if (_ads.indexWhere((a) => a.id == ad.id) == -1) {
          _ads.add(ad);
        }
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey,
        jsonEncode(_ads.map((a) => a.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<ShiftingServiceAdModel> addServiceAd({
    required String providerName,
    required String serviceType,
    required String city,
    required String phoneNumber,
    required String description,
    String? priceHint,
  }) async {
    final ad = ShiftingServiceAdModel(
      id: const Uuid().v4(),
      providerName: providerName.trim(),
      serviceType: serviceType.trim(),
      city: city.trim(),
      phoneNumber: phoneNumber.trim(),
      description: description.trim(),
      priceHint: priceHint?.trim().isNotEmpty == true ? priceHint!.trim() : null,
      createdAt: DateTime.now(),
    );
    _ads.insert(0, ad);
    notifyListeners();
    await _save();

    try {
      final firestore = FirebaseService.firestore;
      if (firestore != null && FirebaseService.isConfigured) {
        await firestore
            .collection('shifting_service_ads')
            .doc(ad.id)
            .set(ad.toJson())
            .timeout(const Duration(seconds: 4));
      }
    } catch (_) {}

    return ad;
  }

  Future<void> addCrewRating({
    required String serviceAdId,
    required String authorUserId,
    required String authorName,
    required double behaviorRating,
    required double carefulHandlingRating,
    required double punctualityRating,
    required double fairPricingRating,
    required String comment,
  }) async {
    final idx = _ads.indexWhere((a) => a.id == serviceAdId);
    if (idx == -1) return;
    final rating = ShiftingCrewRating(
      id: const Uuid().v4(),
      authorUserId: authorUserId,
      authorName: authorName.trim(),
      behaviorRating: behaviorRating,
      carefulHandlingRating: carefulHandlingRating,
      punctualityRating: punctualityRating,
      fairPricingRating: fairPricingRating,
      comment: comment.trim(),
      createdAt: DateTime.now(),
    );
    _ads[idx] = _ads[idx].copyWith(ratings: [rating, ..._ads[idx].ratings]);
    notifyListeners();
    await _save();
  }

  Future<void> removeServiceAd(String id) async {
    _ads.removeWhere((a) => a.id == id);
    notifyListeners();
    await _save();
  }
}
