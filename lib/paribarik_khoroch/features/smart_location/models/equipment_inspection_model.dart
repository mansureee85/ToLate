class InspectionLogEntry {
  final String dateIso;
  final String status; // 'ok' | 'faulty'
  final int checkedUnits;
  final String note;
  final String? photoPath;
  final Map<String, String> readings;

  const InspectionLogEntry({
    required this.dateIso,
    required this.status,
    this.checkedUnits = 1,
    this.note = '',
    this.photoPath,
    this.readings = const {},
  });

  Map<String, dynamic> toMap() => {
        'dateIso': dateIso,
        'status': status,
        'checkedUnits': checkedUnits,
        'note': note,
        'photoPath': photoPath,
        'readings': readings,
      };

  factory InspectionLogEntry.fromMap(Map<String, dynamic> m) => InspectionLogEntry(
        dateIso: (m['dateIso'] ?? DateTime.now().toIso8601String()).toString(),
        status: (m['status'] ?? 'ok').toString(),
        checkedUnits: (m['checkedUnits'] is num) ? (m['checkedUnits'] as num).toInt() : 1,
        note: (m['note'] ?? '').toString(),
        photoPath: m['photoPath']?.toString(),
        readings: (m['readings'] is Map)
            ? (m['readings'] as Map).map((k, v) => MapEntry(k.toString(), v.toString()))
            : const {},
      );
}

class EquipmentItemModel {
  final String id;
  final String name;
  final String category;
  final String equipmentCode;
  final String location;
  final int totalUnits;
  final int checkedUnits;
  final String inspectionCycle; // daily | weekly | biweekly | monthly | asNeeded
  final List<String> checkPoints;
  final String? referencePhotoPath;
  final String lastStatus; // 'pending' | 'ok' | 'faulty'
  final String? lastInspectedIso;
  final String lastNote;
  final String? lastPhotoPath;
  final Map<String, String> lastReadings;
  final List<InspectionLogEntry> history;

  const EquipmentItemModel({
    required this.id,
    required this.name,
    this.category = 'Substation',
    this.equipmentCode = '',
    this.location = '',
    this.totalUnits = 1,
    this.checkedUnits = 0,
    this.inspectionCycle = 'daily',
    this.checkPoints = const [],
    this.referencePhotoPath,
    this.lastStatus = 'pending',
    this.lastInspectedIso,
    this.lastNote = '',
    this.lastPhotoPath,
    this.lastReadings = const {},
    this.history = const [],
  });

  bool get isChecked => lastStatus == 'ok' || lastStatus == 'faulty';

  String get cycleBangla => switch (inspectionCycle) {
        'daily' => 'প্রতিদিন',
        'weekly' => 'সাপ্তাহিক',
        'biweekly' => '১৫ দিন পরপর',
        'monthly' => 'মাসিক',
        _ => 'প্রয়োজন অনুযায়ী',
      };

  EquipmentItemModel copyWith({
    String? name,
    String? category,
    String? equipmentCode,
    String? location,
    int? totalUnits,
    int? checkedUnits,
    String? inspectionCycle,
    List<String>? checkPoints,
    String? referencePhotoPath,
    String? lastStatus,
    String? lastInspectedIso,
    String? lastNote,
    String? lastPhotoPath,
    Map<String, String>? lastReadings,
    List<InspectionLogEntry>? history,
  }) =>
      EquipmentItemModel(
        id: id,
        name: name ?? this.name,
        category: category ?? this.category,
        equipmentCode: equipmentCode ?? this.equipmentCode,
        location: location ?? this.location,
        totalUnits: totalUnits ?? this.totalUnits,
        checkedUnits: checkedUnits ?? this.checkedUnits,
        inspectionCycle: inspectionCycle ?? this.inspectionCycle,
        checkPoints: checkPoints ?? this.checkPoints,
        referencePhotoPath: referencePhotoPath ?? this.referencePhotoPath,
        lastStatus: lastStatus ?? this.lastStatus,
        lastInspectedIso: lastInspectedIso ?? this.lastInspectedIso,
        lastNote: lastNote ?? this.lastNote,
        lastPhotoPath: lastPhotoPath ?? this.lastPhotoPath,
        lastReadings: lastReadings ?? this.lastReadings,
        history: history ?? this.history,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'category': category,
        'equipmentCode': equipmentCode,
        'location': location,
        'totalUnits': totalUnits,
        'checkedUnits': checkedUnits,
        'inspectionCycle': inspectionCycle,
        'checkPoints': checkPoints,
        'referencePhotoPath': referencePhotoPath,
        'lastStatus': lastStatus,
        'lastInspectedIso': lastInspectedIso,
        'lastNote': lastNote,
        'lastPhotoPath': lastPhotoPath,
        'lastReadings': lastReadings,
        'history': history.map((e) => e.toMap()).toList(),
      };

  factory EquipmentItemModel.fromMap(Map<String, dynamic> m) => EquipmentItemModel(
        id: (m['id'] ?? '').toString(),
        name: (m['name'] ?? '').toString(),
        category: (m['category'] ?? 'Substation').toString(),
        equipmentCode: (m['equipmentCode'] ?? '').toString(),
        location: (m['location'] ?? '').toString(),
        totalUnits: (m['totalUnits'] is num) ? (m['totalUnits'] as num).toInt().clamp(1, 999) : 1,
        checkedUnits: (m['checkedUnits'] is num) ? (m['checkedUnits'] as num).toInt().clamp(0, 999) : 0,
        inspectionCycle: (m['inspectionCycle'] ?? 'daily').toString(),
        checkPoints: (m['checkPoints'] is List) ? (m['checkPoints'] as List).map((e) => e.toString()).toList() : const [],
        referencePhotoPath: m['referencePhotoPath']?.toString(),
        lastStatus: (m['lastStatus'] ?? 'pending').toString(),
        lastInspectedIso: m['lastInspectedIso']?.toString(),
        lastNote: (m['lastNote'] ?? '').toString(),
        lastPhotoPath: m['lastPhotoPath']?.toString(),
        lastReadings: (m['lastReadings'] is Map)
            ? (m['lastReadings'] as Map).map((k, v) => MapEntry(k.toString(), v.toString()))
            : const {},
        history: (m['history'] is List)
            ? (m['history'] as List)
                .whereType<Map>()
                .map((e) => InspectionLogEntry.fromMap(Map<String, dynamic>.from(e)))
                .toList()
            : const [],
      );
}
