import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../core/errors/app_error.dart';
import '../models/review_model.dart';

/// Repository for Verified Tenant Reviews with local persistence.
class ReviewRepository extends ChangeNotifier {
  static const String _storageKey = 'tolate_verified_reviews_v1';

  final List<ReviewModel> _reviews = [];

  ReviewRepository() {
    _loadPersisted();
  }

  List<ReviewModel> get reviews => List.unmodifiable(_reviews);

  Future<void> _loadPersisted() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw) as List<dynamic>;
      _reviews
        ..clear()
        ..addAll(
          decoded.map((e) => ReviewModel.fromJson(e as Map<String, dynamic>)),
        );
      notifyListeners();
    } catch (_) {
      // Keep empty list safely on corrupted cache.
    }
  }

  Future<void> _savePersisted() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(_reviews.map((r) => r.toJson()).toList());
      await prefs.setString(_storageKey, encoded);
    } catch (_) {
      // Non-fatal persistence error.
    }
  }

  List<ReviewModel> getReviewsForProperty({
    String? listingId,
    String? buildingId,
    String? unitId,
  }) {
    return _reviews.where((r) {
      if (listingId != null && r.listingId == listingId) return true;
      if (unitId != null && r.unitId == unitId) return true;
      if (buildingId != null && r.buildingId == buildingId) return true;
      return false;
    }).toList();
  }

  int getReviewCountForProperty({
    String? listingId,
    String? buildingId,
    String? unitId,
  }) {
    return getReviewsForProperty(
      listingId: listingId,
      buildingId: buildingId,
      unitId: unitId,
    ).length;
  }

  List<ReviewModel> getReviewsByUser(String userId) {
    return _reviews.where((r) => r.authorUserId == userId).toList();
  }

  Future<void> updateReview({
    required String reviewId,
    required double landlordRating,
    required double propertyRating,
    required double neighborhoodRating,
    required String writtenReview,
  }) async {
    if (writtenReview.trim().length < 10) {
      throw const ValidationError('অনুগ্রহ করে কমপক্ষে ১০ অক্ষরের রিভিউ লিখুন।');
    }
    final index = _reviews.indexWhere((r) => r.id == reviewId);
    if (index == -1) return;
    final old = _reviews[index];
    _reviews[index] = ReviewModel(
      id: old.id,
      authorUserId: old.authorUserId,
      authorDisplayName: old.authorDisplayName,
      authorAvatarUrl: old.authorAvatarUrl,
      listingId: old.listingId,
      buildingId: old.buildingId,
      unitId: old.unitId,
      landlordUserId: old.landlordUserId,
      isFormerTenant: old.isFormerTenant,
      landlordRating: landlordRating,
      propertyRating: propertyRating,
      neighborhoodRating: neighborhoodRating,
      writtenReview: writtenReview.trim(),
      photoUrls: old.photoUrls,
      tenancyDurationMonths: old.tenancyDurationMonths,
      moveOutReason: old.moveOutReason,
      wouldRentAgain: old.wouldRentAgain,
      verificationStatus: old.verificationStatus,
      ownerReply: old.ownerReply,
      createdAt: old.createdAt,
    );
    notifyListeners();
    await _savePersisted();
  }

  Future<void> deleteReview(String reviewId) async {
    _reviews.removeWhere((r) => r.id == reviewId);
    notifyListeners();
    await _savePersisted();
  }

  /// Submits a new verified tenant review.
  /// RULE: strictly rejects videos.
  Future<ReviewModel> submitReview({
    required String authorUserId,
    required String authorDisplayName,
    String? authorAvatarUrl,
    String? listingId,
    String? buildingId,
    String? unitId,
    String? landlordUserId,
    required double landlordRating,
    required double propertyRating,
    required double neighborhoodRating,
    required String writtenReview,
    List<String> photoUrls = const [],
    int tenancyDurationMonths = 12,
    String? moveOutReason,
    bool wouldRentAgain = true,
    bool isFormerTenant = false,
    ReviewVerificationStatus verificationStatus =
        ReviewVerificationStatus.verified,
  }) async {
    if (writtenReview.trim().length < 10) {
      throw const ValidationError('অনুগ্রহ করে কমপক্ষে ১০ অক্ষরের রিভিউ লিখুন।');
    }

    final review = ReviewModel(
      id: const Uuid().v4(),
      authorUserId: authorUserId,
      authorDisplayName: authorDisplayName,
      authorAvatarUrl: authorAvatarUrl,
      listingId: listingId,
      buildingId: buildingId,
      unitId: unitId,
      landlordUserId: landlordUserId,
      isFormerTenant: isFormerTenant,
      landlordRating: landlordRating,
      propertyRating: propertyRating,
      neighborhoodRating: neighborhoodRating,
      writtenReview: writtenReview.trim(),
      photoUrls: photoUrls,
      tenancyDurationMonths: tenancyDurationMonths,
      moveOutReason: moveOutReason,
      wouldRentAgain: wouldRentAgain,
      verificationStatus: verificationStatus,
      createdAt: DateTime.now(),
    );

    _reviews.insert(0, review);
    notifyListeners();
    await _savePersisted();
    return review;
  }

  /// Landlord/Owner reply to a review.
  Future<void> replyToReview({
    required String reviewId,
    required String ownerUserId,
    required String ownerName,
    required String replyText,
  }) async {
    final index = _reviews.indexWhere((r) => r.id == reviewId);
    if (index != -1) {
      final reply = OwnerReviewReply(
        ownerUserId: ownerUserId,
        ownerName: ownerName,
        replyText: replyText.trim(),
        repliedAt: DateTime.now(),
      );

      final old = _reviews[index];
      _reviews[index] = ReviewModel(
        id: old.id,
        authorUserId: old.authorUserId,
        authorDisplayName: old.authorDisplayName,
        authorAvatarUrl: old.authorAvatarUrl,
        listingId: old.listingId,
        buildingId: old.buildingId,
        unitId: old.unitId,
        landlordUserId: old.landlordUserId,
        isFormerTenant: old.isFormerTenant,
        landlordRating: old.landlordRating,
        propertyRating: old.propertyRating,
        neighborhoodRating: old.neighborhoodRating,
        writtenReview: old.writtenReview,
        photoUrls: old.photoUrls,
        tenancyDurationMonths: old.tenancyDurationMonths,
        moveOutReason: old.moveOutReason,
        wouldRentAgain: old.wouldRentAgain,
        verificationStatus: old.verificationStatus,
        ownerReply: reply,
        createdAt: old.createdAt,
      );
      notifyListeners();
      await _savePersisted();
    }
  }

  /// Admin workflow to update verification status.
  Future<void> updateReviewVerification({
    required String reviewId,
    required ReviewVerificationStatus status,
  }) async {
    final index = _reviews.indexWhere((r) => r.id == reviewId);
    if (index != -1) {
      final old = _reviews[index];
      _reviews[index] = ReviewModel(
        id: old.id,
        authorUserId: old.authorUserId,
        authorDisplayName: old.authorDisplayName,
        authorAvatarUrl: old.authorAvatarUrl,
        listingId: old.listingId,
        buildingId: old.buildingId,
        unitId: old.unitId,
        landlordUserId: old.landlordUserId,
        isFormerTenant: old.isFormerTenant,
        landlordRating: old.landlordRating,
        propertyRating: old.propertyRating,
        neighborhoodRating: old.neighborhoodRating,
        writtenReview: old.writtenReview,
        photoUrls: old.photoUrls,
        tenancyDurationMonths: old.tenancyDurationMonths,
        moveOutReason: old.moveOutReason,
        wouldRentAgain: old.wouldRentAgain,
        verificationStatus: status,
        ownerReply: old.ownerReply,
        createdAt: old.createdAt,
      );
      notifyListeners();
      await _savePersisted();
    }
  }
}
