enum LocationZoneType { office, home, mosque, custom }

extension LocationZoneTypeX on LocationZoneType {
  String get labelBn {
    switch (this) {
      case LocationZoneType.office:
        return 'অফিস';
      case LocationZoneType.home:
        return 'বাসা';
      case LocationZoneType.mosque:
        return 'মসজিদ';
      case LocationZoneType.custom:
        return 'অন্যান্য';
    }
  }

  String get labelEn {
    switch (this) {
      case LocationZoneType.office:
        return 'Office';
      case LocationZoneType.home:
        return 'Home';
      case LocationZoneType.mosque:
        return 'Mosque';
      case LocationZoneType.custom:
        return 'Other';
    }
  }
}

/// A saved GPS Geofence Zone (Office, Home, Mosque, or Custom).
class LocationZoneModel {
  final String id;
  final String name;
  final LocationZoneType type;
  final double latitude;
  final double longitude;
  final double radiusMeters; // Default 60m for high precision
  final bool isActive;
  final bool autoSilentEnabled; // Mainly for Mosque zones
  final String silentMode; // 'silent' or 'vibrate'
  final bool isCurrentlyInside;
  final DateTime createdAt;

  const LocationZoneModel({
    required this.id,
    required this.name,
    required this.type,
    required this.latitude,
    required this.longitude,
    this.radiusMeters = 60,
    this.isActive = true,
    this.autoSilentEnabled = false,
    this.silentMode = 'silent',
    this.isCurrentlyInside = false,
    required this.createdAt,
  });

  LocationZoneModel copyWith({
    String? name,
    LocationZoneType? type,
    double? latitude,
    double? longitude,
    double? radiusMeters,
    bool? isActive,
    bool? autoSilentEnabled,
    String? silentMode,
    bool? isCurrentlyInside,
  }) {
    return LocationZoneModel(
      id: id,
      name: name ?? this.name,
      type: type ?? this.type,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      radiusMeters: radiusMeters ?? this.radiusMeters,
      isActive: isActive ?? this.isActive,
      autoSilentEnabled: autoSilentEnabled ?? this.autoSilentEnabled,
      silentMode: silentMode ?? this.silentMode,
      isCurrentlyInside: isCurrentlyInside ?? this.isCurrentlyInside,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type.name,
        'latitude': latitude,
        'longitude': longitude,
        'radiusMeters': radiusMeters,
        'isActive': isActive,
        'autoSilentEnabled': autoSilentEnabled,
        'silentMode': silentMode,
        'isCurrentlyInside': isCurrentlyInside,
        'createdAt': createdAt.toIso8601String(),
      };

  factory LocationZoneModel.fromJson(Map<String, dynamic> json) {
    final typeStr = (json['type'] ?? 'office').toString();
    final type = LocationZoneType.values.firstWhere(
      (t) => t.name == typeStr,
      orElse: () => LocationZoneType.office,
    );
    return LocationZoneModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      type: type,
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      radiusMeters: (json['radiusMeters'] as num?)?.toDouble() ?? 60.0,
      isActive: json['isActive'] as bool? ?? true,
      autoSilentEnabled: json['autoSilentEnabled'] as bool? ?? (type == LocationZoneType.mosque),
      silentMode: (json['silentMode'] ?? 'silent').toString(),
      isCurrentlyInside: json['isCurrentlyInside'] as bool? ?? false,
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ?? DateTime.now(),
    );
  }
}

/// A checklist task tied to a specific Location Zone (Office / Home)
/// with adjustable target quantity (`+` / `-`), progress counter, and hourly alarm interval.
class LocationTaskModel {
  final String id;
  final String zoneId;
  final LocationZoneType zoneType;
  final String title;
  final String? note;
  final int targetQuantity; // Total units of work (can be increased or decreased anytime)
  final int completedQuantity; // Completed units (0..targetQuantity)
  final int repeatIntervalMinutes; // Default 60 (hourly)
  final bool isCompleted;
  final bool isUrgent;
  final DateTime? snoozedUntil;
  final DateTime? lastNotifiedAt;
  final DateTime createdAt;
  final DateTime? completedAt;

  const LocationTaskModel({
    required this.id,
    required this.zoneId,
    required this.zoneType,
    required this.title,
    this.note,
    this.targetQuantity = 1,
    this.completedQuantity = 0,
    this.repeatIntervalMinutes = 60,
    this.isCompleted = false,
    this.isUrgent = false,
    this.snoozedUntil,
    this.lastNotifiedAt,
    required this.createdAt,
    this.completedAt,
  });

  double get progress =>
      targetQuantity <= 0 ? (isCompleted ? 1.0 : 0.0) : (completedQuantity / targetQuantity).clamp(0.0, 1.0);

  LocationTaskModel copyWith({
    String? zoneId,
    LocationZoneType? zoneType,
    String? title,
    String? note,
    int? targetQuantity,
    int? completedQuantity,
    int? repeatIntervalMinutes,
    bool? isCompleted,
    bool? isUrgent,
    DateTime? snoozedUntil,
    bool clearSnooze = false,
    DateTime? lastNotifiedAt,
    DateTime? completedAt,
    bool clearCompletedAt = false,
  }) {
    return LocationTaskModel(
      id: id,
      zoneId: zoneId ?? this.zoneId,
      zoneType: zoneType ?? this.zoneType,
      title: title ?? this.title,
      note: note ?? this.note,
      targetQuantity: targetQuantity ?? this.targetQuantity,
      completedQuantity: completedQuantity ?? this.completedQuantity,
      repeatIntervalMinutes: repeatIntervalMinutes ?? this.repeatIntervalMinutes,
      isCompleted: isCompleted ?? this.isCompleted,
      isUrgent: isUrgent ?? this.isUrgent,
      snoozedUntil: clearSnooze ? null : (snoozedUntil ?? this.snoozedUntil),
      lastNotifiedAt: lastNotifiedAt ?? this.lastNotifiedAt,
      createdAt: createdAt,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'zoneId': zoneId,
        'zoneType': zoneType.name,
        'title': title,
        'note': note,
        'targetQuantity': targetQuantity,
        'completedQuantity': completedQuantity,
        'repeatIntervalMinutes': repeatIntervalMinutes,
        'isCompleted': isCompleted,
        'isUrgent': isUrgent,
        'snoozedUntil': snoozedUntil?.toIso8601String(),
        'lastNotifiedAt': lastNotifiedAt?.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        'completedAt': completedAt?.toIso8601String(),
      };

  factory LocationTaskModel.fromJson(Map<String, dynamic> json) {
    final ztStr = (json['zoneType'] ?? 'office').toString();
    final zt = LocationZoneType.values.firstWhere(
      (t) => t.name == ztStr,
      orElse: () => LocationZoneType.office,
    );
    final target = ((json['targetQuantity'] as num?)?.toInt() ?? 1).clamp(1, 999);
    final done = ((json['completedQuantity'] as num?)?.toInt() ?? 0).clamp(0, target);
    return LocationTaskModel(
      id: (json['id'] ?? '').toString(),
      zoneId: (json['zoneId'] ?? '').toString(),
      zoneType: zt,
      title: (json['title'] ?? '').toString(),
      note: json['note']?.toString(),
      targetQuantity: target,
      completedQuantity: done,
      repeatIntervalMinutes: ((json['repeatIntervalMinutes'] as num?)?.toInt() ?? 60).clamp(10, 720),
      isCompleted: json['isCompleted'] as bool? ?? false,
      isUrgent: json['isUrgent'] as bool? ?? false,
      snoozedUntil: DateTime.tryParse((json['snoozedUntil'] ?? '').toString()),
      lastNotifiedAt: DateTime.tryParse((json['lastNotifiedAt'] ?? '').toString()),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ?? DateTime.now(),
      completedAt: DateTime.tryParse((json['completedAt'] ?? '').toString()),
    );
  }
}
