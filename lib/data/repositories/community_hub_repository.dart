import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// Parent review/discussion entry for a local Kindergarten or Pre-School.
class KindergartenReview {
  final String id;
  final String authorUserId;
  final String authorName;
  final double rating; // 1.0 - 5.0
  final String pros; // ভালো দিক
  final String cons; // মন্দ দিক
  final DateTime createdAt;

  const KindergartenReview({
    required this.id,
    required this.authorUserId,
    required this.authorName,
    required this.rating,
    required this.pros,
    required this.cons,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'authorUserId': authorUserId,
        'authorName': authorName,
        'rating': rating,
        'pros': pros,
        'cons': cons,
        'createdAt': createdAt.toIso8601String(),
      };

  factory KindergartenReview.fromJson(Map<String, dynamic> json) => KindergartenReview(
        id: json['id'] as String? ?? '',
        authorUserId: json['authorUserId'] as String? ?? '',
        authorName: json['authorName'] as String? ?? '',
        rating: (json['rating'] as num?)?.toDouble() ?? 4.5,
        pros: json['pros'] as String? ?? '',
        cons: json['cons'] as String? ?? '',
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      );
}

/// Area-wise Kindergarten / Pre-School profile.
class KindergartenSchoolModel {
  final String id;
  final String name;
  final String district;
  final String area;
  final String? medium; // বাংলা মিডিয়াম, ইংলিশ ভার্সন, ইংলিশ মিডিয়াম
  final String? monthlyFeeHint;
  final String addedByUserId;
  final List<KindergartenReview> reviews;
  final DateTime createdAt;

  const KindergartenSchoolModel({
    required this.id,
    required this.name,
    required this.district,
    required this.area,
    this.medium,
    this.monthlyFeeHint,
    required this.addedByUserId,
    this.reviews = const [],
    required this.createdAt,
  });

  double get averageRating => reviews.isEmpty
      ? 0
      : reviews.map((r) => r.rating).reduce((a, b) => a + b) / reviews.length;

  KindergartenSchoolModel copyWith({List<KindergartenReview>? reviews}) =>
      KindergartenSchoolModel(
        id: id,
        name: name,
        district: district,
        area: area,
        medium: medium,
        monthlyFeeHint: monthlyFeeHint,
        addedByUserId: addedByUserId,
        reviews: reviews ?? this.reviews,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'district': district,
        'area': area,
        'medium': medium,
        'monthlyFeeHint': monthlyFeeHint,
        'addedByUserId': addedByUserId,
        'reviews': reviews.map((r) => r.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory KindergartenSchoolModel.fromJson(Map<String, dynamic> json) =>
      KindergartenSchoolModel(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        district: json['district'] as String? ?? '',
        area: json['area'] as String? ?? '',
        medium: json['medium'] as String?,
        monthlyFeeHint: json['monthlyFeeHint'] as String?,
        addedByUserId: json['addedByUserId'] as String? ?? '',
        reviews: (json['reviews'] as List<dynamic>?)
                ?.map((e) => KindergartenReview.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      );
}

/// User rating for a local WiFi / ISP Provider across 3 criteria.
class WifiIspReview {
  final String id;
  final String authorUserId;
  final String authorName;
  final double speedRating; // ইন্টারনেট গতি ও স্থায়িত্ব
  final double supportRating; // সমস্যা হলে দ্রুত সাপোর্ট
  final double valueRating; // মাসিক বিলের মান
  final String comment;
  final DateTime createdAt;

  const WifiIspReview({
    required this.id,
    required this.authorUserId,
    required this.authorName,
    required this.speedRating,
    required this.supportRating,
    required this.valueRating,
    required this.comment,
    required this.createdAt,
  });

  double get average => (speedRating + supportRating + valueRating) / 3.0;

  Map<String, dynamic> toJson() => {
        'id': id,
        'authorUserId': authorUserId,
        'authorName': authorName,
        'speedRating': speedRating,
        'supportRating': supportRating,
        'valueRating': valueRating,
        'comment': comment,
        'createdAt': createdAt.toIso8601String(),
      };

  factory WifiIspReview.fromJson(Map<String, dynamic> json) => WifiIspReview(
        id: json['id'] as String? ?? '',
        authorUserId: json['authorUserId'] as String? ?? '',
        authorName: json['authorName'] as String? ?? '',
        speedRating: (json['speedRating'] as num?)?.toDouble() ?? 4.0,
        supportRating: (json['supportRating'] as num?)?.toDouble() ?? 4.0,
        valueRating: (json['valueRating'] as num?)?.toDouble() ?? 4.0,
        comment: json['comment'] as String? ?? '',
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      );
}

/// Local WiFi / ISP Provider Account Profile.
class WifiIspProviderModel {
  final String id;
  final String ownerUserId;
  final String companyName;
  final String district;
  final String coverageArea;
  final String packageSummary; // e.g., "10 Mbps — ৳500, 20 Mbps — ৳800"
  final String phoneNumber;
  final List<WifiIspReview> reviews;
  final DateTime createdAt;

  const WifiIspProviderModel({
    required this.id,
    required this.ownerUserId,
    required this.companyName,
    required this.district,
    required this.coverageArea,
    required this.packageSummary,
    required this.phoneNumber,
    this.reviews = const [],
    required this.createdAt,
  });

  double get avgSpeed => reviews.isEmpty
      ? 0
      : reviews.map((r) => r.speedRating).reduce((a, b) => a + b) / reviews.length;

  double get avgSupport => reviews.isEmpty
      ? 0
      : reviews.map((r) => r.supportRating).reduce((a, b) => a + b) / reviews.length;

  double get avgValue => reviews.isEmpty
      ? 0
      : reviews.map((r) => r.valueRating).reduce((a, b) => a + b) / reviews.length;

  double get overallRating => reviews.isEmpty
      ? 0
      : reviews.map((r) => r.average).reduce((a, b) => a + b) / reviews.length;

  WifiIspProviderModel copyWith({List<WifiIspReview>? reviews}) =>
      WifiIspProviderModel(
        id: id,
        ownerUserId: ownerUserId,
        companyName: companyName,
        district: district,
        coverageArea: coverageArea,
        packageSummary: packageSummary,
        phoneNumber: phoneNumber,
        reviews: reviews ?? this.reviews,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'ownerUserId': ownerUserId,
        'companyName': companyName,
        'district': district,
        'coverageArea': coverageArea,
        'packageSummary': packageSummary,
        'phoneNumber': phoneNumber,
        'reviews': reviews.map((r) => r.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory WifiIspProviderModel.fromJson(Map<String, dynamic> json) =>
      WifiIspProviderModel(
        id: json['id'] as String? ?? '',
        ownerUserId: json['ownerUserId'] as String? ?? '',
        companyName: json['companyName'] as String? ?? '',
        district: json['district'] as String? ?? '',
        coverageArea: json['coverageArea'] as String? ?? '',
        packageSummary: json['packageSummary'] as String? ?? '',
        phoneNumber: json['phoneNumber'] as String? ?? '',
        reviews: (json['reviews'] as List<dynamic>?)
                ?.map((e) => WifiIspReview.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      );
}

/// Manages Area-wise Kindergarten Discussions & Local WiFi/ISP Provider Accounts/Ratings.
class CommunityHubRepository extends ChangeNotifier {
  static const String _kgKey = 'tolate_kindergartens_v1';
  static const String _wifiKey = 'tolate_wifi_providers_v1';

  final List<KindergartenSchoolModel> _kindergartens = [];
  final List<WifiIspProviderModel> _wifiProviders = [];

  CommunityHubRepository() {
    _load();
  }

  List<KindergartenSchoolModel> get kindergartens => List.unmodifiable(_kindergartens);
  List<WifiIspProviderModel> get wifiProviders => List.unmodifiable(_wifiProviders);

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawKg = prefs.getString(_kgKey);
      if (rawKg != null && rawKg.isNotEmpty) {
        final decoded = jsonDecode(rawKg) as List<dynamic>;
        _kindergartens
          ..clear()
          ..addAll(decoded.map((e) => KindergartenSchoolModel.fromJson(e as Map<String, dynamic>)));
      }
      final rawWifi = prefs.getString(_wifiKey);
      if (rawWifi != null && rawWifi.isNotEmpty) {
        final decoded = jsonDecode(rawWifi) as List<dynamic>;
        _wifiProviders
          ..clear()
          ..addAll(decoded.map((e) => WifiIspProviderModel.fromJson(e as Map<String, dynamic>)));
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kgKey, jsonEncode(_kindergartens.map((e) => e.toJson()).toList()));
      await prefs.setString(_wifiKey, jsonEncode(_wifiProviders.map((e) => e.toJson()).toList()));
    } catch (_) {}
  }

  // --- Kindergartens ---

  Future<KindergartenSchoolModel> addKindergarten({
    required String name,
    required String district,
    required String area,
    String? medium,
    String? monthlyFeeHint,
    required String addedByUserId,
  }) async {
    final kg = KindergartenSchoolModel(
      id: const Uuid().v4(),
      name: name.trim(),
      district: district.trim(),
      area: area.trim(),
      medium: medium?.trim().isNotEmpty == true ? medium!.trim() : null,
      monthlyFeeHint: monthlyFeeHint?.trim().isNotEmpty == true ? monthlyFeeHint!.trim() : null,
      addedByUserId: addedByUserId,
      createdAt: DateTime.now(),
    );
    _kindergartens.insert(0, kg);
    notifyListeners();
    await _save();
    return kg;
  }

  Future<void> addKindergartenReview({
    required String kindergartenId,
    required String authorUserId,
    required String authorName,
    required double rating,
    required String pros,
    required String cons,
  }) async {
    final idx = _kindergartens.indexWhere((k) => k.id == kindergartenId);
    if (idx == -1) return;
    final review = KindergartenReview(
      id: const Uuid().v4(),
      authorUserId: authorUserId,
      authorName: authorName.trim(),
      rating: rating,
      pros: pros.trim(),
      cons: cons.trim(),
      createdAt: DateTime.now(),
    );
    _kindergartens[idx] = _kindergartens[idx].copyWith(
      reviews: [review, ..._kindergartens[idx].reviews],
    );
    notifyListeners();
    await _save();
  }

  // --- WiFi / ISP Providers ---

  Future<WifiIspProviderModel> registerWifiProvider({
    required String ownerUserId,
    required String companyName,
    required String district,
    required String coverageArea,
    required String packageSummary,
    required String phoneNumber,
  }) async {
    final isp = WifiIspProviderModel(
      id: const Uuid().v4(),
      ownerUserId: ownerUserId,
      companyName: companyName.trim(),
      district: district.trim(),
      coverageArea: coverageArea.trim(),
      packageSummary: packageSummary.trim(),
      phoneNumber: phoneNumber.trim(),
      createdAt: DateTime.now(),
    );
    _wifiProviders.insert(0, isp);
    notifyListeners();
    await _save();
    return isp;
  }

  Future<void> addWifiReview({
    required String providerId,
    required String authorUserId,
    required String authorName,
    required double speedRating,
    required double supportRating,
    required double valueRating,
    required String comment,
  }) async {
    final idx = _wifiProviders.indexWhere((w) => w.id == providerId);
    if (idx == -1) return;
    final review = WifiIspReview(
      id: const Uuid().v4(),
      authorUserId: authorUserId,
      authorName: authorName.trim(),
      speedRating: speedRating,
      supportRating: supportRating,
      valueRating: valueRating,
      comment: comment.trim(),
      createdAt: DateTime.now(),
    );
    _wifiProviders[idx] = _wifiProviders[idx].copyWith(
      reviews: [review, ..._wifiProviders[idx].reviews],
    );
    notifyListeners();
    await _save();
  }
}
