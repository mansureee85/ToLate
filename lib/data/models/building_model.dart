/// Blueprint of a single flat, apartment unit, or mess/hostel room inside a building.
class BuildingUnitTemplate {
  final String id;
  final int floorNumber; // 0 = নিচতলা, 1..25
  final String unitLabel; // e.g. 'ফ্ল্যাট ২-এ', 'রুম ৩০১'
  final int bedrooms;
  final int bathrooms;
  final int balconies;
  final double areaSqFt;
  final int? seatCount; // Used for Mess / Hostel rooms (1, 2, 3, 4+)
  final double? defaultRent;

  const BuildingUnitTemplate({
    required this.id,
    required this.floorNumber,
    required this.unitLabel,
    this.bedrooms = 2,
    this.bathrooms = 1,
    this.balconies = 1,
    this.areaSqFt = 0,
    this.seatCount,
    this.defaultRent,
  });

  String get floorLabelBn => floorNumber == 0 ? 'নিচতলা' : '$floorNumber তলা';

  Map<String, dynamic> toJson() => {
        'id': id,
        'floorNumber': floorNumber,
        'unitLabel': unitLabel,
        'bedrooms': bedrooms,
        'bathrooms': bathrooms,
        'balconies': balconies,
        'areaSqFt': areaSqFt,
        'seatCount': seatCount,
        'defaultRent': defaultRent,
      };

  factory BuildingUnitTemplate.fromJson(Map<String, dynamic> json) {
    return BuildingUnitTemplate(
      id: json['id'] as String,
      floorNumber: (json['floorNumber'] as num?)?.toInt() ?? 1,
      unitLabel: json['unitLabel'] as String? ?? 'ইউনিট',
      bedrooms: (json['bedrooms'] as num?)?.toInt() ?? 0,
      bathrooms: (json['bathrooms'] as num?)?.toInt() ?? 1,
      balconies: (json['balconies'] as num?)?.toInt() ?? 0,
      areaSqFt: (json['areaSqFt'] as num?)?.toDouble() ?? 0,
      seatCount: (json['seatCount'] as num?)?.toInt(),
      defaultRent: (json['defaultRent'] as num?)?.toDouble(),
    );
  }
}

/// Building entity representing an apartment complex, house, mess, or hostel
/// with its full floor-by-floor unit blueprint.
class BuildingModel {
  static const List<String> buildingTypesBn = [
    'ফ্ল্যাট / অ্যাপার্টমেন্ট ভবন',
    'স্বতন্ত্র বাড়ি',
    'ছাত্র মেস',
    'ছাত্রী মেস',
    'ছাত্র হোস্টেল',
    'ছাত্রী হোস্টেল',
    'বাণিজ্যিক / অফিস ভবন',
  ];

  final String id;
  final String ownerUserId;
  final String? managerUserId;
  final String? buildingName;
  final String division;
  final String district;
  final String upazilaThana;
  final String? unionWard;
  final String area;
  final String addressText;
  final double? latitude;
  final double? longitude;
  final String? googleMapsUrl;
  final String? contactPhone;
  final String? gasType;
  final bool hideExactCoordinates;
  final int totalFloors;
  final String buildingType;
  final List<String> commonAmenities;
  final List<BuildingUnitTemplate> unitTemplates;
  final List<String> photoUrls;
  final String? videoUrl;
  final DateTime createdAt;
  final DateTime updatedAt;

  const BuildingModel({
    required this.id,
    required this.ownerUserId,
    this.managerUserId,
    this.buildingName,
    required this.division,
    required this.district,
    required this.upazilaThana,
    this.unionWard,
    required this.area,
    required this.addressText,
    this.latitude,
    this.longitude,
    this.googleMapsUrl,
    this.contactPhone,
    this.gasType,
    this.hideExactCoordinates = true,
    required this.totalFloors,
    this.buildingType = 'ফ্ল্যাট / অ্যাপার্টমেন্ট ভবন',
    this.commonAmenities = const [],
    this.unitTemplates = const [],
    this.photoUrls = const [],
    this.videoUrl,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isMessOrHostel =>
      buildingType.contains('মেস') ||
      buildingType.contains('হোস্টেল') ||
      buildingType.toLowerCase().contains('mess') ||
      buildingType.toLowerCase().contains('hostel');

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'ownerUserId': ownerUserId,
      'managerUserId': managerUserId,
      'buildingName': buildingName,
      'division': division,
      'district': district,
      'upazilaThana': upazilaThana,
      'unionWard': unionWard,
      'area': area,
      'addressText': addressText,
      'latitude': latitude,
      'longitude': longitude,
      'googleMapsUrl': googleMapsUrl,
      'contactPhone': contactPhone,
      'gasType': gasType,
      'hideExactCoordinates': hideExactCoordinates,
      'totalFloors': totalFloors,
      'buildingType': buildingType,
      'commonAmenities': commonAmenities,
      'unitTemplates': unitTemplates.map((u) => u.toJson()).toList(),
      'photoUrls': photoUrls,
      'videoUrl': videoUrl,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory BuildingModel.fromJson(Map<String, dynamic> json) {
    return BuildingModel(
      id: json['id'] as String,
      ownerUserId: json['ownerUserId'] as String,
      managerUserId: json['managerUserId'] as String?,
      buildingName: json['buildingName'] as String?,
      division: json['division'] as String,
      district: json['district'] as String,
      upazilaThana: json['upazilaThana'] as String,
      unionWard: json['unionWard'] as String?,
      area: json['area'] as String,
      addressText: json['addressText'] as String,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      googleMapsUrl: json['googleMapsUrl'] as String?,
      contactPhone: json['contactPhone'] as String?,
      gasType: json['gasType'] as String?,
      hideExactCoordinates: json['hideExactCoordinates'] as bool? ?? true,
      totalFloors: (json['totalFloors'] as num?)?.toInt() ?? 1,
      buildingType: json['buildingType'] as String? ?? 'ফ্ল্যাট / অ্যাপার্টমেন্ট ভবন',
      commonAmenities: (json['commonAmenities'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      unitTemplates: (json['unitTemplates'] as List<dynamic>?)
              ?.map((e) => BuildingUnitTemplate.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      photoUrls: (json['photoUrls'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      videoUrl: json['videoUrl'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }
}
