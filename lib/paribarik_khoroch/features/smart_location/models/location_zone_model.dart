enum ZoneType { quick, office, home, mosque }

enum TaskPriority { urgent, important, normal }

enum TaskRepeatType { once, daily, weekly, monthly, yearly }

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
        LocationZoneModel(id: 'quick_alarm', name: 'কুইক অ্যালার্ম', type: ZoneType.quick, radiusMeters: 0, dwellSeconds: 0, alarmIntervalMinutes: 30),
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
  final TaskPriority priority;
  final int? customIntervalMinutes; // Custom repeat interval in minutes (e.g. 15, 30, 60, 120, 180, 600)
  final TaskRepeatType repeatType;
  final int? repeatWeekday; // 1=Mon .. 7=Sun
  final int? repeatDayOfMonth; // 1..31
  final bool isCompleted;
  final String? scheduledDateIso; // YYYY-MM-DD
  final String? scheduledTime; // Primary HH:mm 24h (backward compat)
  final List<String> scheduledTimes; // Multiple HH:mm clock times
  final String? timeWindowStart; // Phase start HH:mm (e.g. "21:00")
  final String? timeWindowEnd; // Phase end HH:mm (e.g. "23:00")
  final String? snoozedUntilIso;
  final int reminderCount;
  final String? handoverTo;
  final String? handoverNote;
  final String? handoverAtIso;
  final String? completedDateIso;
  final String createdAtIso;

  const LocationTaskModel({
    required this.id,
    required this.zoneId,
    required this.title,
    this.quantity = 1,
    this.priority = TaskPriority.normal,
    this.customIntervalMinutes,
    this.repeatType = TaskRepeatType.once,
    this.repeatWeekday,
    this.repeatDayOfMonth,
    this.isCompleted = false,
    this.scheduledDateIso,
    this.scheduledTime,
    this.scheduledTimes = const [],
    this.timeWindowStart,
    this.timeWindowEnd,
    this.snoozedUntilIso,
    this.reminderCount = 0,
    this.handoverTo,
    this.handoverNote,
    this.handoverAtIso,
    this.completedDateIso,
    required this.createdAtIso,
  });

  bool get isDailyRepeat => repeatType == TaskRepeatType.daily;
  bool get isEscalated => !isCompleted && !isHandedOver && reminderCount >= 2;
  bool get isHandedOver => (handoverTo ?? '').trim().isNotEmpty;
  bool get hasTimeWindow => (timeWindowStart ?? '').contains(':') && (timeWindowEnd ?? '').contains(':');

  List<String> get allClockTimes {
    if (scheduledTimes.isNotEmpty) return scheduledTimes;
    if (scheduledTime != null && scheduledTime!.contains(':')) return [scheduledTime!];
    return const [];
  }

  bool get isSnoozedActive {
    if (snoozedUntilIso == null || snoozedUntilIso!.isEmpty) return false;
    final dt = DateTime.tryParse(snoozedUntilIso!);
    return dt != null && dt.isAfter(DateTime.now());
  }

  int get effectiveIntervalMinutes {
    if (customIntervalMinutes != null && customIntervalMinutes! > 0) {
      return customIntervalMinutes!;
    }
    if (priority == TaskPriority.urgent || isEscalated) return 15;
    if (priority == TaskPriority.important) return 30;
    return 60;
  }

  LocationTaskModel copyWith({
    String? title,
    int? quantity,
    TaskPriority? priority,
    int? customIntervalMinutes,
    bool clearCustomInterval = false,
    TaskRepeatType? repeatType,
    int? repeatWeekday,
    int? repeatDayOfMonth,
    bool? isCompleted,
    String? scheduledDateIso,
    bool clearScheduledDate = false,
    String? scheduledTime,
    bool clearScheduledTime = false,
    List<String>? scheduledTimes,
    String? timeWindowStart,
    String? timeWindowEnd,
    bool clearTimeWindow = false,
    String? snoozedUntilIso,
    bool clearSnooze = false,
    int? reminderCount,
    String? handoverTo,
    String? handoverNote,
    String? handoverAtIso,
    bool clearHandover = false,
    String? completedDateIso,
  }) =>
      LocationTaskModel(
        id: id,
        zoneId: zoneId,
        title: title ?? this.title,
        quantity: quantity ?? this.quantity,
        priority: priority ?? this.priority,
        customIntervalMinutes: clearCustomInterval ? null : (customIntervalMinutes ?? this.customIntervalMinutes),
        repeatType: repeatType ?? this.repeatType,
        repeatWeekday: repeatWeekday ?? this.repeatWeekday,
        repeatDayOfMonth: repeatDayOfMonth ?? this.repeatDayOfMonth,
        isCompleted: isCompleted ?? this.isCompleted,
        scheduledDateIso: clearScheduledDate ? null : (scheduledDateIso ?? this.scheduledDateIso),
        scheduledTime: clearScheduledTime ? null : (scheduledTime ?? this.scheduledTime),
        scheduledTimes: scheduledTimes ?? this.scheduledTimes,
        timeWindowStart: clearTimeWindow ? null : (timeWindowStart ?? this.timeWindowStart),
        timeWindowEnd: clearTimeWindow ? null : (timeWindowEnd ?? this.timeWindowEnd),
        snoozedUntilIso: clearSnooze ? null : (snoozedUntilIso ?? this.snoozedUntilIso),
        reminderCount: reminderCount ?? this.reminderCount,
        handoverTo: clearHandover ? null : (handoverTo ?? this.handoverTo),
        handoverNote: clearHandover ? null : (handoverNote ?? this.handoverNote),
        handoverAtIso: clearHandover ? null : (handoverAtIso ?? this.handoverAtIso),
        completedDateIso: completedDateIso ?? this.completedDateIso,
        createdAtIso: createdAtIso,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'zoneId': zoneId,
        'title': title,
        'quantity': quantity,
        'priority': priority.name,
        'customIntervalMinutes': customIntervalMinutes,
        'repeatType': repeatType.name,
        'repeatWeekday': repeatWeekday,
        'repeatDayOfMonth': repeatDayOfMonth,
        'isDailyRepeat': isDailyRepeat,
        'isCompleted': isCompleted,
        'scheduledDateIso': scheduledDateIso,
        'scheduledTime': scheduledTime ?? (scheduledTimes.isNotEmpty ? scheduledTimes.first : null),
        'scheduledTimes': scheduledTimes,
        'timeWindowStart': timeWindowStart,
        'timeWindowEnd': timeWindowEnd,
        'snoozedUntilIso': snoozedUntilIso,
        'reminderCount': reminderCount,
        'handoverTo': handoverTo,
        'handoverNote': handoverNote,
        'handoverAtIso': handoverAtIso,
        'completedDateIso': completedDateIso,
        'createdAtIso': createdAtIso,
      };

  factory LocationTaskModel.fromMap(Map<String, dynamic> m) {
    final pStr = (m['priority'] ?? 'normal').toString();
    final pri = TaskPriority.values.firstWhere((e) => e.name == pStr, orElse: () => TaskPriority.normal);
    final rStr = m['repeatType']?.toString();
    final rep = rStr != null
        ? TaskRepeatType.values.firstWhere((e) => e.name == rStr, orElse: () => TaskRepeatType.once)
        : (m['isDailyRepeat'] == true ? TaskRepeatType.daily : TaskRepeatType.once);
    final rawTimes = (m['scheduledTimes'] is List)
        ? (m['scheduledTimes'] as List).map((e) => e.toString()).where((s) => s.contains(':')).toList()
        : <String>[];
    final singleTime = m['scheduledTime']?.toString();
    if (rawTimes.isEmpty && singleTime != null && singleTime.contains(':')) {
      rawTimes.add(singleTime);
    }
    return LocationTaskModel(
      id: (m['id'] ?? '').toString(),
      zoneId: (m['zoneId'] ?? '').toString(),
      title: (m['title'] ?? '').toString(),
      quantity: (m['quantity'] is num) ? (m['quantity'] as num).toInt().clamp(1, 999) : 1,
      priority: pri,
      customIntervalMinutes: (m['customIntervalMinutes'] is num) ? (m['customIntervalMinutes'] as num).toInt() : null,
      repeatType: rep,
      repeatWeekday: (m['repeatWeekday'] is num) ? (m['repeatWeekday'] as num).toInt() : null,
      repeatDayOfMonth: (m['repeatDayOfMonth'] is num) ? (m['repeatDayOfMonth'] as num).toInt() : null,
      isCompleted: m['isCompleted'] == true,
      scheduledDateIso: m['scheduledDateIso']?.toString(),
      scheduledTime: singleTime,
      scheduledTimes: rawTimes,
      timeWindowStart: m['timeWindowStart']?.toString(),
      timeWindowEnd: m['timeWindowEnd']?.toString(),
      snoozedUntilIso: m['snoozedUntilIso']?.toString(),
      reminderCount: (m['reminderCount'] is num) ? (m['reminderCount'] as num).toInt() : 0,
      handoverTo: m['handoverTo']?.toString(),
      handoverNote: m['handoverNote']?.toString(),
      handoverAtIso: m['handoverAtIso']?.toString(),
      completedDateIso: m['completedDateIso']?.toString(),
      createdAtIso: (m['createdAtIso'] ?? DateTime.now().toIso8601String()).toString(),
    );
  }
}
