/// Facebook-style 3-level privacy visibility for a tenant's current residence.
enum ResidencePrivacy {
  public,
  friends,
  private;

  String get labelBn {
    switch (this) {
      case ResidencePrivacy.public:
        return 'পাবলিক (সবাই দেখতে পাবে)';
      case ResidencePrivacy.friends:
        return 'বন্ধু / কানেকশন';
      case ResidencePrivacy.private:
        return 'ব্যক্তিগত (শুধু আমি ও মালিক)';
    }
  }

  String get shortLabelBn {
    switch (this) {
      case ResidencePrivacy.public:
        return 'পাবলিক';
      case ResidencePrivacy.friends:
        return 'বন্ধুরা';
      case ResidencePrivacy.private:
        return 'ব্যক্তিগত';
    }
  }

  String get labelEn {
    switch (this) {
      case ResidencePrivacy.public:
        return 'Public (Everyone)';
      case ResidencePrivacy.friends:
        return 'Friends / Connections';
      case ResidencePrivacy.private:
        return 'Only Me & Owner';
    }
  }
}

/// Stores a tenant's current residence details on their profile and supports
/// automatic owner matching & verification notifications when the landlord joins.
class TenantResidenceModel {
  final String id;
  final String tenantUserId;
  final String tenantName;
  final String? tenantPhotoUrl;

  final String houseName;
  final String houseNumber;
  final String flatOrRoomNumber;

  // Building & Flat / Unit Specs (optional — mirrors Owner listing specs)
  final String buildingType;
  final int? totalBuildingFloors;
  final int? floorNumber; // 0 = নিচতলা, 1..25
  final int? bedrooms;
  final int? bathrooms;
  final int? balconies;
  final double? monthlyRent;
  final double? serviceCharge;
  final List<String> amenities;

  final String division;
  final String district;
  final String upazilaThana;
  final String area;
  final String detailedAddress;

  final String ownerName;
  final String? ownerPhone;

  final double? latitude;
  final double? longitude;
  final String? googleMapsUrl;

  final ResidencePrivacy privacy;

  // Owner Auto-Match & Verification State
  final bool isOwnerVerified;
  final bool matchNotificationSent;
  final String? matchedOwnerUserId;
  final String? matchedListingId;
  final String? matchedBuildingId;
  final String? matchedConnectionId;

  final DateTime createdAt;
  final DateTime updatedAt;

  const TenantResidenceModel({
    required this.id,
    required this.tenantUserId,
    required this.tenantName,
    this.tenantPhotoUrl,
    required this.houseName,
    required this.houseNumber,
    this.flatOrRoomNumber = '',
    this.buildingType = 'ফ্ল্যাট / অ্যাপার্টমেন্ট',
    this.totalBuildingFloors,
    this.floorNumber,
    this.bedrooms,
    this.bathrooms,
    this.balconies,
    this.monthlyRent,
    this.serviceCharge,
    this.amenities = const [],
    required this.division,
    required this.district,
    required this.upazilaThana,
    required this.area,
    this.detailedAddress = '',
    required this.ownerName,
    this.ownerPhone,
    this.latitude,
    this.longitude,
    this.googleMapsUrl,
    this.privacy = ResidencePrivacy.friends,
    this.isOwnerVerified = false,
    this.matchNotificationSent = false,
    this.matchedOwnerUserId,
    this.matchedListingId,
    this.matchedBuildingId,
    this.matchedConnectionId,
    required this.createdAt,
    required this.updatedAt,
  });

  String get shortSummary {
    final parts = <String>[];
    if (houseName.trim().isNotEmpty) parts.add(houseName.trim());
    if (houseNumber.trim().isNotEmpty) parts.add('বাড়ি নং ${houseNumber.trim()}');
    if (area.trim().isNotEmpty) parts.add(area.trim());
    if (upazilaThana.trim().isNotEmpty) parts.add(upazilaThana.trim());
    if (district.trim().isNotEmpty) parts.add(district.trim());
    return parts.join(', ');
  }

  TenantResidenceModel copyWith({
    String? houseName,
    String? houseNumber,
    String? flatOrRoomNumber,
    String? buildingType,
    int? totalBuildingFloors,
    int? floorNumber,
    int? bedrooms,
    int? bathrooms,
    int? balconies,
    double? monthlyRent,
    double? serviceCharge,
    List<String>? amenities,
    String? division,
    String? district,
    String? upazilaThana,
    String? area,
    String? detailedAddress,
    String? ownerName,
    String? ownerPhone,
    double? latitude,
    double? longitude,
    String? googleMapsUrl,
    ResidencePrivacy? privacy,
    bool? isOwnerVerified,
    bool? matchNotificationSent,
    String? matchedOwnerUserId,
    String? matchedListingId,
    String? matchedBuildingId,
    String? matchedConnectionId,
    DateTime? updatedAt,
  }) {
    return TenantResidenceModel(
      id: id,
      tenantUserId: tenantUserId,
      tenantName: tenantName,
      tenantPhotoUrl: tenantPhotoUrl,
      houseName: houseName ?? this.houseName,
      houseNumber: houseNumber ?? this.houseNumber,
      flatOrRoomNumber: flatOrRoomNumber ?? this.flatOrRoomNumber,
      buildingType: buildingType ?? this.buildingType,
      totalBuildingFloors: totalBuildingFloors ?? this.totalBuildingFloors,
      floorNumber: floorNumber ?? this.floorNumber,
      bedrooms: bedrooms ?? this.bedrooms,
      bathrooms: bathrooms ?? this.bathrooms,
      balconies: balconies ?? this.balconies,
      monthlyRent: monthlyRent ?? this.monthlyRent,
      serviceCharge: serviceCharge ?? this.serviceCharge,
      amenities: amenities ?? this.amenities,
      division: division ?? this.division,
      district: district ?? this.district,
      upazilaThana: upazilaThana ?? this.upazilaThana,
      area: area ?? this.area,
      detailedAddress: detailedAddress ?? this.detailedAddress,
      ownerName: ownerName ?? this.ownerName,
      ownerPhone: ownerPhone ?? this.ownerPhone,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      googleMapsUrl: googleMapsUrl ?? this.googleMapsUrl,
      privacy: privacy ?? this.privacy,
      isOwnerVerified: isOwnerVerified ?? this.isOwnerVerified,
      matchNotificationSent: matchNotificationSent ?? this.matchNotificationSent,
      matchedOwnerUserId: matchedOwnerUserId ?? this.matchedOwnerUserId,
      matchedListingId: matchedListingId ?? this.matchedListingId,
      matchedBuildingId: matchedBuildingId ?? this.matchedBuildingId,
      matchedConnectionId: matchedConnectionId ?? this.matchedConnectionId,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'tenantUserId': tenantUserId,
        'tenantName': tenantName,
        'tenantPhotoUrl': tenantPhotoUrl,
        'houseName': houseName,
        'houseNumber': houseNumber,
        'flatOrRoomNumber': flatOrRoomNumber,
        'buildingType': buildingType,
        'totalBuildingFloors': totalBuildingFloors,
        'floorNumber': floorNumber,
        'bedrooms': bedrooms,
        'bathrooms': bathrooms,
        'balconies': balconies,
        'monthlyRent': monthlyRent,
        'serviceCharge': serviceCharge,
        'amenities': amenities,
        'division': division,
        'district': district,
        'upazilaThana': upazilaThana,
        'area': area,
        'detailedAddress': detailedAddress,
        'ownerName': ownerName,
        'ownerPhone': ownerPhone,
        'latitude': latitude,
        'longitude': longitude,
        'googleMapsUrl': googleMapsUrl,
        'privacy': privacy.name,
        'isOwnerVerified': isOwnerVerified,
        'matchNotificationSent': matchNotificationSent,
        'matchedOwnerUserId': matchedOwnerUserId,
        'matchedListingId': matchedListingId,
        'matchedBuildingId': matchedBuildingId,
        'matchedConnectionId': matchedConnectionId,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory TenantResidenceModel.fromJson(Map<String, dynamic> json) =>
      TenantResidenceModel(
        id: json['id'] as String,
        tenantUserId: json['tenantUserId'] as String,
        tenantName: (json['tenantName'] as String?) ?? 'ভাড়াটিয়া',
        tenantPhotoUrl: json['tenantPhotoUrl'] as String?,
        houseName: (json['houseName'] as String?) ?? '',
        houseNumber: (json['houseNumber'] as String?) ?? '',
        flatOrRoomNumber: (json['flatOrRoomNumber'] as String?) ?? '',
        buildingType: (json['buildingType'] as String?) ?? 'ফ্ল্যাট / অ্যাপার্টমেন্ট',
        totalBuildingFloors: (json['totalBuildingFloors'] as num?)?.toInt(),
        floorNumber: (json['floorNumber'] as num?)?.toInt(),
        bedrooms: (json['bedrooms'] as num?)?.toInt(),
        bathrooms: (json['bathrooms'] as num?)?.toInt(),
        balconies: (json['balconies'] as num?)?.toInt(),
        monthlyRent: (json['monthlyRent'] as num?)?.toDouble(),
        serviceCharge: (json['serviceCharge'] as num?)?.toDouble(),
        amenities: (json['amenities'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        division: (json['division'] as String?) ?? '',
        district: (json['district'] as String?) ?? '',
        upazilaThana: (json['upazilaThana'] as String?) ?? '',
        area: (json['area'] as String?) ?? '',
        detailedAddress: (json['detailedAddress'] as String?) ?? '',
        ownerName: (json['ownerName'] as String?) ?? '',
        ownerPhone: json['ownerPhone'] as String?,
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
        googleMapsUrl: json['googleMapsUrl'] as String?,
        privacy: ResidencePrivacy.values.firstWhere(
          (e) => e.name == json['privacy'],
          orElse: () => ResidencePrivacy.friends,
        ),
        isOwnerVerified: json['isOwnerVerified'] as bool? ?? false,
        matchNotificationSent: json['matchNotificationSent'] as bool? ?? false,
        matchedOwnerUserId: json['matchedOwnerUserId'] as String?,
        matchedListingId: json['matchedListingId'] as String?,
        matchedBuildingId: json['matchedBuildingId'] as String?,
        matchedConnectionId: json['matchedConnectionId'] as String?,
        createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
            DateTime.now(),
        updatedAt: DateTime.tryParse((json['updatedAt'] as String?) ?? '') ??
            DateTime.now(),
      );
}
