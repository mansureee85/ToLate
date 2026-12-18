/// Status of a friend-request-style tenancy verification link between
/// a tenant and a property owner.
enum TenancyConnectionStatus {
  pending,
  activeTenant,
  formerTenant,
  declined;

  String get labelBn {
    switch (this) {
      case TenancyConnectionStatus.pending:
        return 'মালিকের অনুমোদনের অপেক্ষায়';
      case TenancyConnectionStatus.activeTenant:
        return 'যাচাইকৃত ভাড়াটিয়া';
      case TenancyConnectionStatus.formerTenant:
        return 'প্রাক্তন যাচাইকৃত ভাড়াটিয়া';
      case TenancyConnectionStatus.declined:
        return 'বাতিলকৃত';
    }
  }
}

/// Verified tenancy relationship linking a tenant to a specific rental listing.
/// Once accepted by the landlord, the tenant can write verified reviews both
/// while living there and after moving out (`formerTenant`).
class TenancyConnectionModel {
  final String id;
  final String listingId;
  final String listingTitle;
  final String? buildingId;
  final String? unitId;
  final String ownerUserId;
  final String ownerName;
  final String tenantUserId;
  final String tenantName;
  final String? tenantPhotoUrl;
  final TenancyConnectionStatus status;
  final DateTime requestedAt;
  final DateTime? acceptedAt;
  final DateTime? endedAt;

  const TenancyConnectionModel({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    this.buildingId,
    this.unitId,
    required this.ownerUserId,
    required this.ownerName,
    required this.tenantUserId,
    required this.tenantName,
    this.tenantPhotoUrl,
    required this.status,
    required this.requestedAt,
    this.acceptedAt,
    this.endedAt,
  });

  /// Verified tenants retain review rights while living in the property
  /// AND after moving out so they can leave honest feedback.
  bool get canWriteReview =>
      status == TenancyConnectionStatus.activeTenant ||
      status == TenancyConnectionStatus.formerTenant;

  bool get isFormerTenant => status == TenancyConnectionStatus.formerTenant;

  TenancyConnectionModel copyWith({
    TenancyConnectionStatus? status,
    DateTime? acceptedAt,
    DateTime? endedAt,
  }) {
    return TenancyConnectionModel(
      id: id,
      listingId: listingId,
      listingTitle: listingTitle,
      buildingId: buildingId,
      unitId: unitId,
      ownerUserId: ownerUserId,
      ownerName: ownerName,
      tenantUserId: tenantUserId,
      tenantName: tenantName,
      tenantPhotoUrl: tenantPhotoUrl,
      status: status ?? this.status,
      requestedAt: requestedAt,
      acceptedAt: acceptedAt ?? this.acceptedAt,
      endedAt: endedAt ?? this.endedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'listingId': listingId,
        'listingTitle': listingTitle,
        'buildingId': buildingId,
        'unitId': unitId,
        'ownerUserId': ownerUserId,
        'ownerName': ownerName,
        'tenantUserId': tenantUserId,
        'tenantName': tenantName,
        'tenantPhotoUrl': tenantPhotoUrl,
        'status': status.name,
        'requestedAt': requestedAt.toIso8601String(),
        'acceptedAt': acceptedAt?.toIso8601String(),
        'endedAt': endedAt?.toIso8601String(),
      };

  factory TenancyConnectionModel.fromJson(Map<String, dynamic> json) {
    return TenancyConnectionModel(
      id: json['id'] as String,
      listingId: json['listingId'] as String,
      listingTitle: json['listingTitle'] as String,
      buildingId: json['buildingId'] as String?,
      unitId: json['unitId'] as String?,
      ownerUserId: json['ownerUserId'] as String,
      ownerName: json['ownerName'] as String? ?? 'বাড়ির মালিক',
      tenantUserId: json['tenantUserId'] as String,
      tenantName: json['tenantName'] as String? ?? 'ভাড়াটিয়া',
      tenantPhotoUrl: json['tenantPhotoUrl'] as String?,
      status: TenancyConnectionStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => TenancyConnectionStatus.pending,
      ),
      requestedAt: DateTime.parse(json['requestedAt'] as String),
      acceptedAt: json['acceptedAt'] != null
          ? DateTime.parse(json['acceptedAt'] as String)
          : null,
      endedAt: json['endedAt'] != null
          ? DateTime.parse(json['endedAt'] as String)
          : null,
    );
  }
}
