enum ZoneType { office, home, mosque }

class LocationZoneModel {
  final String id;
  final String name;
  final ZoneType type;
  final double latitude;
  final double longitude;
  final double radiusMeters;
  final int dwellSeconds;
  final int alarmIntervalMinutes;
  final bool isEnabled;

  const LocationZoneModel({
    required this.id,
    required this.name,
    required this.type,
    this.latitude = 0.0,
    this.longitude = 0.0,
    this.radiusMeters = 75.0,
    this.dwellSeconds = 120,
    this.alarmIntervalMinutes = 60,
    this.isEnabled = true,
  });

  bool get hasLocation => latitude != 0.0 || longitude != 0.0;

  LocationZoneModel copyWith({
    String? name,
    ZoneType? type,
    double? latitude,
    double? longitude,
    double? radiusMeters,
    int? dwellSeconds,
    int? alarmIntervalMinutes,
    bool? isEnabled,
  }) =>
      LocationZoneModel(
        id: id,
        name: name ?? this.name,
        type: type ?? this.type,
        latitude: latitude ?? this.latitude,
        longitude: longitude ?? this.longitude,
        radiusMeters: radiusMeters ?? this.radiusMeters,
        dwellSeconds: dwellSeconds ?? this.dwellSeconds,
        alarmIntervalMinutes: alarmIntervalMinutes ?? this.alarmIntervalMinutes,
        isEnabled: isEnabled ?? this.isEnabled,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'type': type.name,
        'latitude': latitude,
        'longitude': longitude,
        'radiusMeters': radiusMeters,
        'dwellSeconds': dwellSeconds,
        'alarmIntervalMinutes': alarmIntervalMinutes,
        'isEnabled': isEnabled,
      };

  factory LocationZoneModel.fromMap(Map<String, dynamic> m) {
    final tStr = (m['type'] ?? 'office').toString();
    final t = ZoneType.values.firstWhere((e) => e.name == tStr, orElse: () => ZoneType.office);
    return LocationZoneModel(
      id: (m['id'] ?? '').toString(),
      name: (m['name'] ?? '').toString(),
      type: t,
      latitude: (m['latitude'] is num) ? (m['latitude'] as num).toDouble() : 0.0,
      longitude: (m['longitude'] is num) ? (m['longitude'] as num).toDouble() : 0.0,
      radiusMeters: (m['radiusMeters'] is num) ? (m['radiusMeters'] as num).toDouble() : 75.0,
      dwellSeconds: (m['dwellSeconds'] is num) ? (m['dwellSeconds'] as num).toInt() : (t == ZoneType.mosque ? 45 : 120),
      alarmIntervalMinutes: (m['alarmIntervalMinutes'] is num) ? (m['alarmIntervalMinutes'] as num).toInt() : 60,
      isEnabled: m['isEnabled'] != false,
    );
  }

  static List<LocationZoneModel> defaultZones() => const [
        LocationZoneModel(id: 'office_main', name: 'অফিস (Office)', type: ZoneType.office, radiusMeters: 75, dwellSeconds: 120, alarmIntervalMinutes: 60),
        LocationZoneModel(id: 'home_main', name: 'বাসা (Home)', type: ZoneType.home, radiusMeters: 75, dwellSeconds: 120, alarmIntervalMinutes: 60),
        LocationZoneModel(id: 'mosque_main', name: 'মসজিদ (Mosque)', type: ZoneType.mosque, radiusMeters: 50, dwellSeconds: 45, alarmIntervalMinutes: 60),
      ];
}

class LocationTaskModel {
  final String id;
  final String zoneId;
  final String title;
  final int quantity;
  final bool isDailyRepeat;
  final bool isCompleted;
  final String? scheduledDateIso; // YYYY-MM-DD (optional)
  final String? scheduledTime; // HH:mm 24h (optional)
  final String? completedDateIso;
  final String createdAtIso;

  const LocationTaskModel({
    required this.id,
    required this.zoneId,
    required this.title,
    this.quantity = 1,
    this.isDailyRepeat = false,
    this.isCompleted = false,
    this.scheduledDateIso,
    this.scheduledTime,
    this.completedDateIso,
    required this.createdAtIso,
  });

  LocationTaskModel copyWith({
    String? title,
    int? quantity,
    bool? isDailyRepeat,
    bool? isCompleted,
    String? scheduledDateIso,
    bool clearScheduledDate = false,
    String? scheduledTime,
    bool clearScheduledTime = false,
    String? completedDateIso,
  }) =>
      LocationTaskModel(
        id: id,
        zoneId: zoneId,
        title: title ?? this.title,
        quantity: quantity ?? this.quantity,
        isDailyRepeat: isDailyRepeat ?? this.isDailyRepeat,
        isCompleted: isCompleted ?? this.isCompleted,
        scheduledDateIso: clearScheduledDate ? null : (scheduledDateIso ?? this.scheduledDateIso),
        scheduledTime: clearScheduledTime ? null : (scheduledTime ?? this.scheduledTime),
        completedDateIso: completedDateIso ?? this.completedDateIso,
        createdAtIso: createdAtIso,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'zoneId': zoneId,
        'title': title,
        'quantity': quantity,
        'isDailyRepeat': isDailyRepeat,
        'isCompleted': isCompleted,
        'scheduledDateIso': scheduledDateIso,
        'scheduledTime': scheduledTime,
        'completedDateIso': completedDateIso,
        'createdAtIso': createdAtIso,
      };

  factory LocationTaskModel.fromMap(Map<String, dynamic> m) => LocationTaskModel(
        id: (m['id'] ?? '').toString(),
        zoneId: (m['zoneId'] ?? '').toString(),
        title: (m['title'] ?? '').toString(),
        quantity: (m['quantity'] is num) ? (m['quantity'] as num).toInt().clamp(1, 999) : 1,
        isDailyRepeat: m['isDailyRepeat'] == true,
        isCompleted: m['isCompleted'] == true,
        scheduledDateIso: m['scheduledDateIso']?.toString(),
        scheduledTime: m['scheduledTime']?.toString(),
        completedDateIso: m['completedDateIso']?.toString(),
        createdAtIso: (m['createdAtIso'] ?? DateTime.now().toIso8601String()).toString(),
      );
}
