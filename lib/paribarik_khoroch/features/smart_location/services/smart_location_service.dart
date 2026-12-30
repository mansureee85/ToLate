import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../../core/services/cloud_sync_service.dart';
import '../models/equipment_inspection_model.dart';
import '../models/location_zone_model.dart';
import 'voice_reminder_parser.dart';

class GpsFix {
  final double latitude;
  final double longitude;
  final double accuracyMeters;
  final String? errorCode;

  const GpsFix({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    this.errorCode,
  });

  bool get hasError => errorCode != null;
}

class SmartLocationService extends ChangeNotifier {
  static final SmartLocationService instance = SmartLocationService._();
  SmartLocationService._();

  static const _channel = MethodChannel('com.paribarikkhoroch/smart_location');
  static const _prefZonesKey = 'smart_location_zones_v1';
  static const _prefTasksKey = 'smart_location_tasks_v1';
  static const _prefEquipmentKey = 'smart_location_equipment_v1';
  static const _prefLastBackupKey = 'smart_location_last_backup_iso_v1';
  static const _prefSavedTitlesKey = 'smart_location_saved_titles_v1';

  List<LocationZoneModel> _zones = [];
  List<LocationTaskModel> _tasks = [];
  List<EquipmentItemModel> _equipments = [];
  Map<String, List<String>> _savedTitlesByType = {};
  Set<String> _activeZoneIds = {};
  String? _lastBackupIso;
  bool _loaded = false;

  List<LocationZoneModel> get zones => List.unmodifiable(_zones);
  List<LocationTaskModel> get tasks => List.unmodifiable(_tasks);
  List<EquipmentItemModel> get equipments => List.unmodifiable(_equipments);
  Set<String> get activeZoneIds => Set.unmodifiable(_activeZoneIds);
  String? get lastBackupIso => _lastBackupIso;

  /// Badge count for bottom nav: ONLY pending Quick Alarms + pending tasks in the zone you are currently inside!
  int get activeBadgePendingCount => _tasks.where((t) {
        if (t.isCompleted || t.isHandedOver) return false;
        if (t.zoneId == 'quick_alarm') return true;
        return _activeZoneIds.contains(t.zoneId);
      }).length;

  List<LocationTaskModel> tasksForZone(String zoneId) =>
      _tasks.where((t) => t.zoneId == zoneId).toList();

  List<LocationTaskModel> pendingTasksForZone(String zoneId) =>
      _tasks.where((t) => t.zoneId == zoneId && !t.isCompleted && !t.isHandedOver).toList();

  Future<void> init() async {
    if (_loaded) return;
    await reloadFromDisk();
    _loaded = true;
    await refreshActiveZones();
    await syncGeofences();
    await syncTaskAlarms();
    await scheduleBriefingNotifications();
  }

  Future<void> refreshActiveZones() async {
    if (kIsWeb) return;
    try {
      final list = await _channel.invokeListMethod<String>('getActiveZoneIds');
      _activeZoneIds = (list ?? const <String>[]).toSet();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> reloadFromDisk() async {
    final prefs = await SharedPreferences.getInstance();
    final rawZones = prefs.getString(_prefZonesKey);
    if (rawZones != null && rawZones.isNotEmpty) {
      try {
        final list = jsonDecode(rawZones) as List;
        _zones = list.whereType<Map>().map((e) => LocationZoneModel.fromMap(Map<String, dynamic>.from(e))).toList();
      } catch (_) {}
    }
    if (_zones.isEmpty) {
      _zones = LocationZoneModel.defaultZones();
      await prefs.setString(_prefZonesKey, jsonEncode(_zones.map((e) => e.toMap()).toList()));
    } else if (!_zones.any((z) => z.id == 'quick_alarm')) {
      _zones.insert(
        0,
        const LocationZoneModel(
          id: 'quick_alarm',
          name: 'কুইক অ্যালার্ম',
          type: ZoneType.quick,
          radiusMeters: 0,
          dwellSeconds: 0,
          alarmIntervalMinutes: 30,
        ),
      );
      await prefs.setString(_prefZonesKey, jsonEncode(_zones.map((e) => e.toMap()).toList()));
    }

    final rawTasks = prefs.getString(_prefTasksKey);
    if (rawTasks != null && rawTasks.isNotEmpty) {
      try {
        final list = jsonDecode(rawTasks) as List;
        _tasks = list.whereType<Map>().map((e) => LocationTaskModel.fromMap(Map<String, dynamic>.from(e))).toList();
      } catch (_) {}
    }

    final rawEq = prefs.getString(_prefEquipmentKey);
    if (rawEq != null && rawEq.isNotEmpty) {
      try {
        final list = jsonDecode(rawEq) as List;
        _equipments = list.whereType<Map>().map((e) => EquipmentItemModel.fromMap(Map<String, dynamic>.from(e))).toList();
      } catch (_) {}
    }
    _lastBackupIso = prefs.getString(_prefLastBackupKey);
    final rawTitles = prefs.getString(_prefSavedTitlesKey);
    if (rawTitles != null && rawTitles.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawTitles) as Map;
        _savedTitlesByType = decoded.map((k, v) => MapEntry(
              k.toString(),
              (v is List) ? v.map((e) => e.toString()).where((s) => s.trim().isNotEmpty).toList() : <String>[],
            ));
      } catch (_) {}
    }
    notifyListeners();
  }

  List<String> savedTitlesForZoneType(ZoneType type) {
    final defaults = switch (type) {
      ZoneType.quick => const ['ব্লেড ও পেস্ট কেনা', 'ওষুধ কেনা', 'বাজার থেকে সবজি আনা', 'ফোন কল করা', 'বিল পরিশোধ'],
      ZoneType.office => const ['ব্যাটারি ভোল্টেজ চেক', 'ফাইল সাইন করা', 'বিল চেক করা', 'স্যারের সাথে মিটিং', 'চিঠি পাঠানো'],
      _ => const ['বিদ্যুৎ বিল দেওয়া', 'গ্যাস সিলিন্ডার চেক', 'ওষুধ খাওয়া', 'পানির ফিল্টার চেক', 'বাজার মিলানো'],
    };
    final custom = _savedTitlesByType[type.name] ?? const <String>[];
    final fromTasks = _tasks
        .where((t) {
          final z = _zones.where((e) => e.id == t.zoneId).firstOrNull;
          return z?.type == type;
        })
        .map((t) => t.title.trim())
        .where((s) => s.isNotEmpty);
    return <String>{...custom, ...fromTasks, ...defaults}.toList();
  }

  Future<void> rememberTaskTitle(ZoneType type, String title) async {
    final clean = title.trim();
    if (clean.isEmpty) return;
    final list = List<String>.from(_savedTitlesByType[type.name] ?? const []);
    list.remove(clean);
    list.insert(0, clean);
    _savedTitlesByType[type.name] = list;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefSavedTitlesKey, jsonEncode(_savedTitlesByType));
  }

  Future<void> _saveZones() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefZonesKey, jsonEncode(_zones.map((e) => e.toMap()).toList()));
    notifyListeners();
    await syncGeofences();
    backupToCloud();
  }

  Future<void> _saveTasks() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefTasksKey, jsonEncode(_tasks.map((e) => e.toMap()).toList()));
    notifyListeners();
    await syncTaskAlarms();
    await refreshHomeWidget();
    backupToCloud();
  }

  Future<void> _saveEquipments() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefEquipmentKey, jsonEncode(_equipments.map((e) => e.toMap()).toList()));
    notifyListeners();
    backupToCloud();
  }

  Future<void> updateZone(LocationZoneModel updated) async {
    final idx = _zones.indexWhere((z) => z.id == updated.id);
    if (idx != -1) {
      _zones[idx] = updated;
    } else {
      _zones.add(updated);
    }
    await _saveZones();
  }

  Future<LocationZoneModel> addZone({required String name, required ZoneType type}) async {
    final z = LocationZoneModel(
      id: '${type.name}_${const Uuid().v4().substring(0, 6)}',
      name: name.trim(),
      type: type,
      radiusMeters: type == ZoneType.mosque ? 50 : 75,
      dwellSeconds: type == ZoneType.mosque ? 45 : 120,
      alarmIntervalMinutes: 60,
    );
    _zones.add(z);
    await _saveZones();
    return z;
  }

  Future<void> deleteZone(String zoneId) async {
    _zones.removeWhere((z) => z.id == zoneId);
    _tasks.removeWhere((t) => t.zoneId == zoneId);
    await _saveTasks();
    await _saveZones();
  }

  Future<void> addTask({
    required String zoneId,
    required String title,
    int quantity = 1,
    TaskPriority priority = TaskPriority.normal,
    int? customIntervalMinutes,
    TaskRepeatType repeatType = TaskRepeatType.once,
    int? repeatWeekday,
    int? repeatDayOfMonth,
    bool isDailyRepeat = false,
    String? scheduledDateIso,
    String? scheduledTime,
    List<String> scheduledTimes = const [],
    String? timeWindowStart,
    String? timeWindowEnd,
  }) async {
    final clean = title.trim();
    if (clean.isEmpty) return;
    final zone = _zones.where((z) => z.id == zoneId).firstOrNull;
    if (zone != null) {
      await rememberTaskTitle(zone.type, clean);
    }
    final effectiveRepeat = isDailyRepeat && repeatType == TaskRepeatType.once ? TaskRepeatType.daily : repeatType;
    final effectiveTimes = scheduledTimes.isNotEmpty
        ? scheduledTimes
        : (scheduledTime != null && scheduledTime.contains(':') ? [scheduledTime] : const <String>[]);
    _tasks.insert(
      0,
      LocationTaskModel(
        id: const Uuid().v4(),
        zoneId: zoneId,
        title: clean,
        quantity: quantity.clamp(1, 999),
        priority: priority,
        customIntervalMinutes: customIntervalMinutes,
        repeatType: effectiveRepeat,
        repeatWeekday: repeatWeekday,
        repeatDayOfMonth: repeatDayOfMonth,
        scheduledDateIso: scheduledDateIso,
        scheduledTime: effectiveTimes.isNotEmpty ? effectiveTimes.first : scheduledTime,
        scheduledTimes: effectiveTimes,
        timeWindowStart: timeWindowStart,
        timeWindowEnd: timeWindowEnd,
        createdAtIso: DateTime.now().toIso8601String(),
      ),
    );
    await _saveTasks();
  }

  Future<void> toggleTask(String taskId) async {
    final idx = _tasks.indexWhere((t) => t.id == taskId);
    if (idx == -1) return;
    final old = _tasks[idx];
    final nextDone = !old.isCompleted;
    _tasks[idx] = old.copyWith(
      isCompleted: nextDone,
      clearSnooze: nextDone,
      completedDateIso: nextDone ? DateTime.now().toIso8601String() : null,
    );
    await _saveTasks();
    if (nextDone && pendingTasksForZone(old.zoneId).isEmpty) {
      await cancelZoneAlarm(old.zoneId);
    }
  }

  Future<void> snoozeTask(String taskId, DateTime until) async {
    final idx = _tasks.indexWhere((t) => t.id == taskId);
    if (idx == -1) return;
    _tasks[idx] = _tasks[idx].copyWith(snoozedUntilIso: until.toIso8601String());
    await _saveTasks();
  }

  Future<void> handoverTask(String taskId, {required String colleagueName, required String note}) async {
    final idx = _tasks.indexWhere((t) => t.id == taskId);
    if (idx == -1) return;
    _tasks[idx] = _tasks[idx].copyWith(
      handoverTo: colleagueName.trim(),
      handoverNote: note.trim(),
      handoverAtIso: DateTime.now().toIso8601String(),
      clearSnooze: true,
    );
    await _saveTasks();
    if (pendingTasksForZone(_tasks[idx].zoneId).isEmpty) {
      await cancelZoneAlarm(_tasks[idx].zoneId);
    }
  }

  Future<void> reclaimHandover(String taskId) async {
    final idx = _tasks.indexWhere((t) => t.id == taskId);
    if (idx == -1) return;
    _tasks[idx] = _tasks[idx].copyWith(clearHandover: true);
    await _saveTasks();
  }

  Future<void> postponeToTomorrow(String taskId) async {
    final idx = _tasks.indexWhere((t) => t.id == taskId);
    if (idx == -1) return;
    final tm = DateTime.now().add(const Duration(days: 1));
    final iso = '${tm.year}-${tm.month.toString().padLeft(2, '0')}-${tm.day.toString().padLeft(2, '0')}';
    _tasks[idx] = _tasks[idx].copyWith(scheduledDateIso: iso, clearSnooze: true);
    await _saveTasks();
  }

  Future<void> updateTaskQuantity(String taskId, int delta) async {
    final idx = _tasks.indexWhere((t) => t.id == taskId);
    if (idx == -1) return;
    final nextQty = (_tasks[idx].quantity + delta).clamp(1, 999);
    _tasks[idx] = _tasks[idx].copyWith(quantity: nextQty);
    await _saveTasks();
  }

  Future<void> editTask(
    String taskId, {
    required String title,
    required int quantity,
    TaskPriority priority = TaskPriority.normal,
    int? customIntervalMinutes,
    TaskRepeatType repeatType = TaskRepeatType.once,
    int? repeatWeekday,
    int? repeatDayOfMonth,
    String? scheduledDateIso,
    String? scheduledTime,
    List<String> scheduledTimes = const [],
    String? timeWindowStart,
    String? timeWindowEnd,
  }) async {
    final idx = _tasks.indexWhere((t) => t.id == taskId);
    if (idx == -1) return;
    final zone = _zones.where((z) => z.id == _tasks[idx].zoneId).firstOrNull;
    if (zone != null) {
      await rememberTaskTitle(zone.type, title.trim());
    }
    final effectiveTimes = scheduledTimes.isNotEmpty
        ? scheduledTimes
        : (scheduledTime != null && scheduledTime.contains(':') ? [scheduledTime] : const <String>[]);
    _tasks[idx] = _tasks[idx].copyWith(
      title: title.trim(),
      quantity: quantity.clamp(1, 999),
      priority: priority,
      customIntervalMinutes: customIntervalMinutes,
      clearCustomInterval: customIntervalMinutes == null,
      repeatType: repeatType,
      repeatWeekday: repeatWeekday,
      repeatDayOfMonth: repeatDayOfMonth,
      scheduledDateIso: scheduledDateIso,
      clearScheduledDate: scheduledDateIso == null,
      scheduledTime: effectiveTimes.isNotEmpty ? effectiveTimes.first : scheduledTime,
      clearScheduledTime: effectiveTimes.isEmpty && scheduledTime == null,
      scheduledTimes: effectiveTimes,
      timeWindowStart: timeWindowStart,
      timeWindowEnd: timeWindowEnd,
      clearTimeWindow: timeWindowStart == null || timeWindowEnd == null,
    );
    await _saveTasks();
  }

  Future<void> deleteTask(String taskId) async {
    final idx = _tasks.indexWhere((t) => t.id == taskId);
    if (idx == -1) return;
    final zoneId = _tasks[idx].zoneId;
    _tasks.removeAt(idx);
    await _saveTasks();
    if (pendingTasksForZone(zoneId).isEmpty) {
      await cancelZoneAlarm(zoneId);
    }
  }

  // Equipment Inspection Tracker CRUD
  List<String> get savedEquipmentLocations => _equipments
      .map((e) => e.location.trim())
      .where((e) => e.isNotEmpty)
      .toSet()
      .toList();

  List<String> get savedEquipmentCategories {
    const base = ['Substation', 'Battery / DC', 'Generator', 'Switchgear', 'Motor / Pump', 'Office / IT'];
    final set = <String>{...base};
    for (final e in _equipments) {
      if (e.category.trim().isNotEmpty) set.add(e.category.trim());
    }
    return set.toList();
  }

  Future<void> addEquipment({
    required String name,
    String category = 'Substation',
    String equipmentCode = '',
    String location = '',
    int totalUnits = 1,
    String inspectionCycle = 'daily',
    List<String> checkPoints = const [],
    String? referencePhotoPath,
  }) async {
    final clean = name.trim();
    if (clean.isEmpty) return;
    _equipments.insert(
      0,
      EquipmentItemModel(
        id: const Uuid().v4(),
        name: clean,
        category: category.trim().isEmpty ? 'Substation' : category.trim(),
        equipmentCode: equipmentCode.trim(),
        location: location.trim(),
        totalUnits: totalUnits.clamp(1, 999),
        inspectionCycle: inspectionCycle,
        checkPoints: checkPoints,
        referencePhotoPath: referencePhotoPath,
      ),
    );
    await _saveEquipments();
  }

  Future<void> updateEquipment(EquipmentItemModel updated) async {
    final idx = _equipments.indexWhere((e) => e.id == updated.id);
    if (idx == -1) return;
    _equipments[idx] = updated;
    await _saveEquipments();
  }

  Future<void> recordInspection({
    required String equipmentId,
    required String status, // 'ok' | 'faulty'
    required String note,
    int? checkedUnits,
    Map<String, String> readings = const {},
    String? photoPath,
  }) async {
    final idx = _equipments.indexWhere((e) => e.id == equipmentId);
    if (idx == -1) return;
    final nowIso = DateTime.now().toIso8601String();
    final old = _equipments[idx];
    final units = (checkedUnits ?? old.totalUnits).clamp(0, old.totalUnits);
    final entry = InspectionLogEntry(
      dateIso: nowIso,
      status: status,
      checkedUnits: units,
      note: note.trim(),
      photoPath: photoPath,
      readings: readings,
    );
    _equipments[idx] = old.copyWith(
      lastStatus: status,
      checkedUnits: units,
      lastInspectedIso: nowIso,
      lastNote: note.trim(),
      lastPhotoPath: photoPath ?? old.lastPhotoPath,
      lastReadings: readings,
      history: [entry, ...old.history],
    );
    await _saveEquipments();
  }

  Future<void> resetAllEquipmentChecks() async {
    _equipments = _equipments.map((e) => e.copyWith(lastStatus: 'pending', checkedUnits: 0)).toList();
    await _saveEquipments();
  }

  Future<void> deleteEquipment(String id) async {
    _equipments.removeWhere((e) => e.id == id);
    await _saveEquipments();
  }

  // Smart Voice Reminder
  static bool isVoiceReminderPhrase(String rawText) => VoiceReminderParser.isVoiceReminderPhrase(rawText);

  Future<({String zoneName, String taskTitle})?> addFromVoiceText(String rawText) async {
    await init();
    final parsed = VoiceReminderParser.parse(rawText);
    final targetZone = _zones.firstWhere((z) => z.type == parsed.zoneType, orElse: () => _zones.first);
    await addTask(
      zoneId: targetZone.id,
      title: parsed.title,
      priority: parsed.priority,
      repeatType: parsed.repeatType,
      repeatDayOfMonth: parsed.repeatDayOfMonth,
      scheduledDateIso: parsed.scheduledDateIso,
      scheduledTime: parsed.scheduledTime,
    );
    return (zoneName: targetZone.name, taskTitle: parsed.title);
  }

  // Export/Import JSON for Google Drive / File Backup
  String exportBackupJson() => jsonEncode({
        'app': 'Paribarik Khoroch Smart Backup',
        'exportedAtIso': DateTime.now().toIso8601String(),
        'zones': _zones.map((e) => e.toMap()).toList(),
        'tasks': _tasks.map((e) => e.toMap()).toList(),
        'equipments': _equipments.map((e) => e.toMap()).toList(),
      });

  Future<bool> importBackupJson(String rawJson) async {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map) return false;
      final d = Map<String, dynamic>.from(decoded);
      final prefs = await SharedPreferences.getInstance();
      if (d['zones'] is List) {
        _zones = (d['zones'] as List).whereType<Map>().map((e) => LocationZoneModel.fromMap(Map<String, dynamic>.from(e))).toList();
        await prefs.setString(_prefZonesKey, jsonEncode(_zones.map((e) => e.toMap()).toList()));
      }
      if (d['tasks'] is List) {
        _tasks = (d['tasks'] as List).whereType<Map>().map((e) => LocationTaskModel.fromMap(Map<String, dynamic>.from(e))).toList();
        await prefs.setString(_prefTasksKey, jsonEncode(_tasks.map((e) => e.toMap()).toList()));
      }
      if (d['equipments'] is List) {
        _equipments = (d['equipments'] as List).whereType<Map>().map((e) => EquipmentItemModel.fromMap(Map<String, dynamic>.from(e))).toList();
        await prefs.setString(_prefEquipmentKey, jsonEncode(_equipments.map((e) => e.toMap()).toList()));
      }
      notifyListeners();
      await syncGeofences();
      await syncTaskAlarms();
      await refreshHomeWidget();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> markBackupTimestamp() async {
    _lastBackupIso = DateTime.now().toIso8601String();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefLastBackupKey, _lastBackupIso!);
    notifyListeners();
  }

  // Smart Cloud Backup & Restore (Firestore)
  Future<bool> backupToCloud() async {
    try {
      if (Firebase.apps.isEmpty) return false;
      final familyCode = CloudSyncService.instance.familyCode;
      await FirebaseFirestore.instance
          .collection('families')
          .doc(familyCode)
          .collection('smart_location_backup')
          .doc('snapshot')
          .set({
        'zones': _zones.map((e) => e.toMap()).toList(),
        'tasks': _tasks.map((e) => e.toMap()).toList(),
        'equipments': _equipments.map((e) => e.toMap()).toList(),
        'updatedAtIso': DateTime.now().toIso8601String(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await markBackupTimestamp();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> restoreFromCloud() async {
    try {
      if (Firebase.apps.isEmpty) return false;
      final familyCode = CloudSyncService.instance.familyCode;
      final doc = await FirebaseFirestore.instance
          .collection('families')
          .doc(familyCode)
          .collection('smart_location_backup')
          .doc('snapshot')
          .get();
      if (!doc.exists || doc.data() == null) return false;
      final d = doc.data()!;
      final prefs = await SharedPreferences.getInstance();
      if (d['zones'] is List) {
        _zones = (d['zones'] as List).whereType<Map>().map((e) => LocationZoneModel.fromMap(Map<String, dynamic>.from(e))).toList();
        await prefs.setString(_prefZonesKey, jsonEncode(_zones.map((e) => e.toMap()).toList()));
      }
      if (d['tasks'] is List) {
        _tasks = (d['tasks'] as List).whereType<Map>().map((e) => LocationTaskModel.fromMap(Map<String, dynamic>.from(e))).toList();
        await prefs.setString(_prefTasksKey, jsonEncode(_tasks.map((e) => e.toMap()).toList()));
      }
      if (d['equipments'] is List) {
        _equipments = (d['equipments'] as List).whereType<Map>().map((e) => EquipmentItemModel.fromMap(Map<String, dynamic>.from(e))).toList();
        await prefs.setString(_prefEquipmentKey, jsonEncode(_equipments.map((e) => e.toMap()).toList()));
      }
      notifyListeners();
      await syncGeofences();
      await syncTaskAlarms();
      await refreshHomeWidget();
      return true;
    } catch (_) {
      return false;
    }
  }

  // Native Android MethodChannel Bridges
  Future<Map<String, bool>> getPermissionStatus() async {
    if (kIsWeb) {
      return {'fineLocation': false, 'backgroundLocation': false, 'dndAccess': false, 'batteryExempt': false};
    }
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('getPermissionStatus');
      return {
        'fineLocation': res?['fineLocation'] == true,
        'backgroundLocation': res?['backgroundLocation'] == true,
        'dndAccess': res?['dndAccess'] == true,
        'batteryExempt': res?['batteryExempt'] == true,
      };
    } catch (_) {
      return {'fineLocation': false, 'backgroundLocation': false, 'dndAccess': false, 'batteryExempt': false};
    }
  }

  Future<void> requestLocationPermission() async {
    if (kIsWeb) return;
    try { await _channel.invokeMethod('requestLocationPermission'); } catch (_) {}
  }

  Future<void> requestBackgroundLocation() async {
    if (kIsWeb) return;
    try { await _channel.invokeMethod('requestBackgroundLocation'); } catch (_) {}
  }

  Future<void> openDndSettings() async {
    if (kIsWeb) return;
    try { await _channel.invokeMethod('openDndSettings'); } catch (_) {}
  }

  Future<void> openBatterySettings() async {
    if (kIsWeb) return;
    try { await _channel.invokeMethod('openBatterySettings'); } catch (_) {}
  }

  Future<GpsFix?> getCurrentHighAccuracyLocation() async {
    if (kIsWeb) return null;
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('getCurrentLocation');
      if (res == null) return null;
      if (res['error'] != null) {
        return GpsFix(latitude: 0, longitude: 0, accuracyMeters: 0, errorCode: res['error'].toString());
      }
      return GpsFix(
        latitude: (res['latitude'] as num).toDouble(),
        longitude: (res['longitude'] as num).toDouble(),
        accuracyMeters: (res['accuracy'] as num).toDouble(),
      );
    } catch (_) {
      return null;
    }
  }

  Future<({bool ok, String message})> syncGeofences() async {
    if (kIsWeb) return (ok: false, message: 'ওয়েবে জিওফেন্স সাপোর্ট করে না');
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('syncGeofences');
      return (ok: res?['ok'] == true, message: (res?['message'] ?? '').toString());
    } catch (e) {
      return (ok: false, message: e.toString());
    }
  }

  Future<void> cancelZoneAlarm(String zoneId) async {
    if (kIsWeb) return;
    try { await _channel.invokeMethod('cancelZoneAlarm', {'zoneId': zoneId}); } catch (_) {}
  }

  Future<void> syncTaskAlarms() async {
    if (kIsWeb) return;
    try { await _channel.invokeMethod('syncTaskAlarms'); } catch (_) {}
  }

  Future<void> scheduleBriefingNotifications({int morningHour = 8, int morningMinute = 30, int eveningHour = 19, int eveningMinute = 30}) async {
    if (kIsWeb) return;
    try {
      await _channel.invokeMethod('scheduleBriefingAlarms', {
        'morningHour': morningHour,
        'morningMinute': morningMinute,
        'eveningHour': eveningHour,
        'eveningMinute': eveningMinute,
      });
    } catch (_) {}
  }

  Future<void> refreshHomeWidget() async {
    if (kIsWeb) return;
    try { await _channel.invokeMethod('refreshHomeWidget'); } catch (_) {}
  }

  Future<bool> setSilentMode(bool silent) async {
    if (kIsWeb) return false;
    try {
      return (await _channel.invokeMethod<bool>('setSilentMode', {'silent': silent})) == true;
    } catch (_) {
      return false;
    }
  }
}
