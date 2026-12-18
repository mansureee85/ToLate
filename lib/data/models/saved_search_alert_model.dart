import '../../core/constants/property_enums.dart';

/// User's saved search alert — notifies when matching listings are posted.
class SavedSearchAlertModel {
  final String id;
  final String title;
  final PropertyIntent? intent;
  final String? district;
  final String? area;
  final double? maxPrice;
  final String? tenantPreference;
  final DateTime createdAt;

  const SavedSearchAlertModel({
    required this.id,
    required this.title,
    this.intent,
    this.district,
    this.area,
    this.maxPrice,
    this.tenantPreference,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'intent': intent?.name,
        'district': district,
        'area': area,
        'maxPrice': maxPrice,
        'tenantPreference': tenantPreference,
        'createdAt': createdAt.toIso8601String(),
      };

  factory SavedSearchAlertModel.fromJson(Map<String, dynamic> json) {
    return SavedSearchAlertModel(
      id: json['id'] as String,
      title: json['title'] as String,
      intent: json['intent'] != null
          ? PropertyIntent.values.firstWhere(
              (e) => e.name == json['intent'],
              orElse: () => PropertyIntent.flatRent,
            )
          : null,
      district: json['district'] as String?,
      area: json['area'] as String?,
      maxPrice: (json['maxPrice'] as num?)?.toDouble(),
      tenantPreference: json['tenantPreference'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
