import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../core/services/firebase_service.dart';

/// A parent or student review for a Home Tutor or Coaching Center.
class TutorCoachingReview {
  final String id;
  final String listingId;
  final String reviewerUid;
  final String reviewerName;
  /// 'parent' (অভিভাবক) or 'student' (শিক্ষার্থী)
  final String reviewerType;
  final double rating; // 1.0 .. 5.0
  final String favoriteTeacher; // Optional specific coaching teacher praised
  final List<String> tags; // বোঝানোর মান, সময়ানুবর্তিতা, ব্যবহার, রেজাল্ট
  final String comment;
  final DateTime createdAt;

  const TutorCoachingReview({
    required this.id,
    required this.listingId,
    required this.reviewerUid,
    required this.reviewerName,
    required this.reviewerType,
    required this.rating,
    this.favoriteTeacher = '',
    this.tags = const [],
    required this.comment,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'listingId': listingId,
        'reviewerUid': reviewerUid,
        'reviewerName': reviewerName,
        'reviewerType': reviewerType,
        'rating': rating,
        'favoriteTeacher': favoriteTeacher,
        'tags': tags,
        'comment': comment,
        'createdAt': createdAt.toIso8601String(),
      };

  factory TutorCoachingReview.fromJson(Map<String, dynamic> json) =>
      TutorCoachingReview(
        id: (json['id'] ?? '').toString(),
        listingId: (json['listingId'] ?? '').toString(),
        reviewerUid: (json['reviewerUid'] ?? '').toString(),
        reviewerName: (json['reviewerName'] ?? 'অভিভাবক').toString(),
        reviewerType: (json['reviewerType'] ?? 'parent').toString(),
        rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
        favoriteTeacher: (json['favoriteTeacher'] ?? '').toString(),
        tags: (json['tags'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList(),
        comment: (json['comment'] ?? '').toString(),
        createdAt:
            DateTime.tryParse((json['createdAt'] ?? '').toString()) ?? DateTime.now(),
      );
}

/// A Home Tutor or Coaching Center listing with subjects, teachers, fee & reviews.
class TutorCoachingListing {
  final String id;
  /// 'tutor' (হোম টিউটর) or 'coaching' (কোচিং সেন্টার)
  final String type;
  final String name;
  final String qualificationOrTagline;
  final String area;
  final String district;
  final String address;
  final List<String> subjects;
  final String classesRange;
  final String feeRange;
  final String phone;
  final String? photoUrl;
  final List<String> teachers; // For coaching centers (e.g. "রফিক স্যার — পদার্থবিজ্ঞান")
  final String description;
  final String createdByUid;
  final bool isVerified;
  final List<TutorCoachingReview> reviews;
  final DateTime createdAt;

  const TutorCoachingListing({
    required this.id,
    required this.type,
    required this.name,
    required this.qualificationOrTagline,
    required this.area,
    required this.district,
    this.address = '',
    this.subjects = const [],
    this.classesRange = '',
    this.feeRange = '',
    required this.phone,
    this.photoUrl,
    this.teachers = const [],
    this.description = '',
    required this.createdByUid,
    this.isVerified = false,
    this.reviews = const [],
    required this.createdAt,
  });

  double get averageRating {
    if (reviews.isEmpty) return 0;
    final total = reviews.fold(0.0, (acc, r) => acc + r.rating);
    return total / reviews.length;
  }

  TutorCoachingListing copyWith({
    List<TutorCoachingReview>? reviews,
    bool? isVerified,
  }) =>
      TutorCoachingListing(
        id: id,
        type: type,
        name: name,
        qualificationOrTagline: qualificationOrTagline,
        area: area,
        district: district,
        address: address,
        subjects: subjects,
        classesRange: classesRange,
        feeRange: feeRange,
        phone: phone,
        photoUrl: photoUrl,
        teachers: teachers,
        description: description,
        createdByUid: createdByUid,
        isVerified: isVerified ?? this.isVerified,
        reviews: reviews ?? this.reviews,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'name': name,
        'qualificationOrTagline': qualificationOrTagline,
        'area': area,
        'district': district,
        'address': address,
        'subjects': subjects,
        'classesRange': classesRange,
        'feeRange': feeRange,
        'phone': phone,
        if (photoUrl != null) 'photoUrl': photoUrl,
        'teachers': teachers,
        'description': description,
        'createdByUid': createdByUid,
        'isVerified': isVerified,
        'reviews': reviews.map((r) => r.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory TutorCoachingListing.fromJson(Map<String, dynamic> json) =>
      TutorCoachingListing(
        id: (json['id'] ?? '').toString(),
        type: (json['type'] ?? 'tutor').toString(),
        name: (json['name'] ?? '').toString(),
        qualificationOrTagline: (json['qualificationOrTagline'] ?? '').toString(),
        area: (json['area'] ?? '').toString(),
        district: (json['district'] ?? '').toString(),
        address: (json['address'] ?? '').toString(),
        subjects: (json['subjects'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList(),
        classesRange: (json['classesRange'] ?? '').toString(),
        feeRange: (json['feeRange'] ?? '').toString(),
        phone: (json['phone'] ?? '').toString(),
        photoUrl: json['photoUrl']?.toString(),
        teachers: (json['teachers'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList(),
        description: (json['description'] ?? '').toString(),
        createdByUid: (json['createdByUid'] ?? '').toString(),
        isVerified: json['isVerified'] == true,
        reviews: (json['reviews'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map((e) => TutorCoachingReview.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        createdAt:
            DateTime.tryParse((json['createdAt'] ?? '').toString()) ?? DateTime.now(),
      );
}

/// Manages Home Tutor & Coaching Center listings + Parent/Student reviews
/// with offline SharedPreferences persistence and real-time Cloud Firestore sync.
class TutorCoachingRepository extends ChangeNotifier {
  static const String _storageKey = 'tolate_tutor_coaching_v1';
  static const Uuid _uuid = Uuid();

  static const List<String> subjectOptions = [
    'গণিত',
    'পদার্থবিজ্ঞান',
    'রসায়ন',
    'জীববিজ্ঞান',
    'ইংরেজি',
    'ICT',
    'হিসাববিজ্ঞান',
    'সকল বিষয়',
    'SSC / HSC',
    'মেডিকেল / ভার্সিটি ভর্তি',
  ];

  static const List<String> reviewTagOptions = [
    'বোঝানোর মান দারুণ',
    'সময়ানুবর্তিতা',
    'ভালো ব্যবহার',
    'নিয়মিত পরীক্ষা ও ফিডব্যাক',
    'রেজাল্ট উন্নতি হয়েছে',
  ];

  final List<TutorCoachingListing> _listings = [];
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _cloudSub;
  bool _initialized = false;

  List<TutorCoachingListing> get allListings => List.unmodifiable(_listings);

  List<TutorCoachingListing> get tutors =>
      _listings.where((l) => l.type == 'tutor').toList();

  List<TutorCoachingListing> get coachings =>
      _listings.where((l) => l.type == 'coaching').toList();

  TutorCoachingListing? getById(String id) {
    for (final l in _listings) {
      if (l.id == id) return l;
    }
    return null;
  }

  Future<void> ensureInitialized() async {
    if (_initialized) return;
    _initialized = true;
    await _loadLocal();
    notifyListeners();
    _listenCloud();
  }

  Future<void> _loadLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _listings
          ..clear()
          ..addAll(decoded.map((e) =>
              TutorCoachingListing.fromJson(Map<String, dynamic>.from(e as Map))));
      }
    } catch (_) {}
  }

  Future<void> _saveLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey,
        jsonEncode(_listings.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  void _listenCloud() {
    final firestore = FirebaseService.firestore;
    if (firestore == null || !FirebaseService.isConfigured) return;
    try {
      _cloudSub = firestore
          .collection('tutor_coaching_listings')
          .snapshots()
          .listen((snap) {
        if (snap.docs.isEmpty) return;
        final byId = <String, TutorCoachingListing>{
          for (final l in _listings) l.id: l,
        };
        for (final doc in snap.docs) {
          final data = doc.data();
          data['id'] ??= doc.id;
          final parsed = TutorCoachingListing.fromJson(data);
          if (parsed.id.isNotEmpty) byId[parsed.id] = parsed;
        }
        _listings
          ..clear()
          ..addAll(byId.values);
        _listings.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        unawaited(_saveLocal());
        notifyListeners();
      }, onError: (_) {});
    } catch (_) {}
  }

  Future<TutorCoachingListing> addListing({
    required String type,
    required String name,
    required String qualificationOrTagline,
    required String area,
    required String district,
    String address = '',
    required List<String> subjects,
    String classesRange = '',
    String feeRange = '',
    required String phone,
    String? photoUrl,
    List<String> teachers = const [],
    String description = '',
    required String createdByUid,
  }) async {
    final listing = TutorCoachingListing(
      id: _uuid.v4(),
      type: type,
      name: name.trim(),
      qualificationOrTagline: qualificationOrTagline.trim(),
      area: area.trim(),
      district: district.trim(),
      address: address.trim(),
      subjects: subjects,
      classesRange: classesRange.trim(),
      feeRange: feeRange.trim(),
      phone: phone.trim(),
      photoUrl: photoUrl,
      teachers: teachers.where((t) => t.trim().isNotEmpty).toList(),
      description: description.trim(),
      createdByUid: createdByUid,
      createdAt: DateTime.now(),
    );
    _listings.insert(0, listing);
    await _saveLocal();
    notifyListeners();

    final firestore = FirebaseService.firestore;
    if (firestore != null && FirebaseService.isConfigured) {
      unawaited(
        firestore
            .collection('tutor_coaching_listings')
            .doc(listing.id)
            .set(listing.toJson(), SetOptions(merge: true))
            .catchError((_) {}),
      );
    }
    return listing;
  }

  Future<void> addReview({
    required String listingId,
    required String reviewerUid,
    required String reviewerName,
    required String reviewerType,
    required double rating,
    String favoriteTeacher = '',
    List<String> tags = const [],
    required String comment,
  }) async {
    final idx = _listings.indexWhere((l) => l.id == listingId);
    if (idx == -1) return;

    final review = TutorCoachingReview(
      id: _uuid.v4(),
      listingId: listingId,
      reviewerUid: reviewerUid,
      reviewerName: reviewerName.trim().isEmpty ? 'অভিভাবক' : reviewerName.trim(),
      reviewerType: reviewerType,
      rating: rating.clamp(1.0, 5.0),
      favoriteTeacher: favoriteTeacher.trim(),
      tags: tags,
      comment: comment.trim(),
      createdAt: DateTime.now(),
    );

    final updatedReviews = [review, ..._listings[idx].reviews];
    final updated = _listings[idx].copyWith(reviews: updatedReviews);
    _listings[idx] = updated;
    await _saveLocal();
    notifyListeners();

    final firestore = FirebaseService.firestore;
    if (firestore != null && FirebaseService.isConfigured) {
      unawaited(
        firestore
            .collection('tutor_coaching_listings')
            .doc(listingId)
            .set(updated.toJson(), SetOptions(merge: true))
            .catchError((_) {}),
      );
    }
  }

  @override
  void dispose() {
    _cloudSub?.cancel();
    super.dispose();
  }
}
