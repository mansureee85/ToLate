/// Individual user rating for a Shifting Van & Labor Group across 4 criteria.
class ShiftingCrewRating {
  final String id;
  final String authorUserId;
  final String authorName;
  final double behaviorRating; // টিমের আচরণ
  final double carefulHandlingRating; // মালামাল ওঠানামার যত্ন
  final double punctualityRating; // সময়ানুবর্তিতা
  final double fairPricingRating; // ভাড়ার স্বচ্ছতা
  final String comment;
  final DateTime createdAt;

  const ShiftingCrewRating({
    required this.id,
    required this.authorUserId,
    required this.authorName,
    required this.behaviorRating,
    required this.carefulHandlingRating,
    required this.punctualityRating,
    required this.fairPricingRating,
    required this.comment,
    required this.createdAt,
  });

  double get average =>
      (behaviorRating + carefulHandlingRating + punctualityRating + fairPricingRating) / 4.0;

  Map<String, dynamic> toJson() => {
        'id': id,
        'authorUserId': authorUserId,
        'authorName': authorName,
        'behaviorRating': behaviorRating,
        'carefulHandlingRating': carefulHandlingRating,
        'punctualityRating': punctualityRating,
        'fairPricingRating': fairPricingRating,
        'comment': comment,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ShiftingCrewRating.fromJson(Map<String, dynamic> json) => ShiftingCrewRating(
        id: json['id'] as String? ?? '',
        authorUserId: json['authorUserId'] as String? ?? '',
        authorName: json['authorName'] as String? ?? '',
        behaviorRating: (json['behaviorRating'] as num?)?.toDouble() ?? 5.0,
        carefulHandlingRating: (json['carefulHandlingRating'] as num?)?.toDouble() ?? 5.0,
        punctualityRating: (json['punctualityRating'] as num?)?.toDouble() ?? 5.0,
        fairPricingRating: (json['fairPricingRating'] as num?)?.toDouble() ?? 5.0,
        comment: json['comment'] as String? ?? '',
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      );
}

/// Promotional Ad model for Shifting Services (Pickup Van, Truck, WiFi, AC Shifting).
/// Includes multi-criteria crew ratings (behavior, careful handling, punctuality, fair pricing).
class ShiftingServiceAdModel {
  final String id;
  final String providerName;
  final String serviceType; // পিকআপ ভ্যান, বাসা বদল প্যাকেজ, WiFi সংযোগ, এসি শিফটিং
  final String city;
  final String phoneNumber;
  final String description;
  final String? priceHint;
  final List<ShiftingCrewRating> ratings;
  final DateTime createdAt;

  const ShiftingServiceAdModel({
    required this.id,
    required this.providerName,
    required this.serviceType,
    required this.city,
    required this.phoneNumber,
    required this.description,
    this.priceHint,
    this.ratings = const [],
    required this.createdAt,
  });

  double get avgBehavior => ratings.isEmpty
      ? 0
      : ratings.map((r) => r.behaviorRating).reduce((a, b) => a + b) / ratings.length;

  double get avgCarefulHandling => ratings.isEmpty
      ? 0
      : ratings.map((r) => r.carefulHandlingRating).reduce((a, b) => a + b) / ratings.length;

  double get avgPunctuality => ratings.isEmpty
      ? 0
      : ratings.map((r) => r.punctualityRating).reduce((a, b) => a + b) / ratings.length;

  double get avgFairPricing => ratings.isEmpty
      ? 0
      : ratings.map((r) => r.fairPricingRating).reduce((a, b) => a + b) / ratings.length;

  double get overallRating => ratings.isEmpty
      ? 0
      : ratings.map((r) => r.average).reduce((a, b) => a + b) / ratings.length;

  ShiftingServiceAdModel copyWith({List<ShiftingCrewRating>? ratings}) =>
      ShiftingServiceAdModel(
        id: id,
        providerName: providerName,
        serviceType: serviceType,
        city: city,
        phoneNumber: phoneNumber,
        description: description,
        priceHint: priceHint,
        ratings: ratings ?? this.ratings,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'providerName': providerName,
        'serviceType': serviceType,
        'city': city,
        'phoneNumber': phoneNumber,
        'description': description,
        'priceHint': priceHint,
        'ratings': ratings.map((r) => r.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory ShiftingServiceAdModel.fromJson(Map<String, dynamic> json) {
    return ShiftingServiceAdModel(
      id: json['id'] as String,
      providerName: json['providerName'] as String,
      serviceType: json['serviceType'] as String,
      city: json['city'] as String,
      phoneNumber: json['phoneNumber'] as String,
      description: json['description'] as String,
      priceHint: json['priceHint'] as String?,
      ratings: (json['ratings'] as List<dynamic>?)
              ?.map((e) => ShiftingCrewRating.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
