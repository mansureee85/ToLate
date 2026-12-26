import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/location_zone_model.dart';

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

  List<LocationZoneModel> _zones = [];
  List<LocationTaskModel> _tasks = [];
  bool _loaded = false;

  List<LocationZoneModel> get zones => List.unmodifiable(_zones);
  List<LocationTaskModel> get tasks => List.unmodifiable(_tasks);

  List<LocationTaskModel> tasksForZone(String zoneId) =>
      _tasks.where((t) => t.zoneId == zoneId).toList();

  List<LocationTaskModel> pendingTasksForZone(String zoneId) =>
      _tasks.where((t) => t.zoneId == zoneId && !t.isCompleted).toList();

  Future<void> init() async {
    if (_loaded) return;
    await reloadFromDisk();
    _loaded = true;
    await syncGeofences();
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
    }

    final rawTasks = prefs.getString(_prefTasksKey);
    if (rawTasks != null && rawTasks.isNotEmpty) {
      try {
        final list = jsonDecode(rawTasks) as List;
        _tasks = list.whereType<Map>().map((e) => LocationTaskModel.fromMap(Map<String, dynamic>.from(e))).toList();
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> _saveZones() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefZonesKey, jsonEncode(_zones.map((e) => e.toMap()).toList()));
    notifyListeners();
    await syncGeofences();
  }

  Future<void> _saveTasks() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefTasksKey, jsonEncode(_tasks.map((e) => e.toMap()).toList()));
    notifyListeners();
    await syncTaskAlarms();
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
    bool isDailyRepeat = false,
    String? scheduledDateIso,
    String? scheduledTime,
  }) async {
    final clean = title.trim();
    if (clean.isEmpty) return;
    _tasks.insert(
      0,
      LocationTaskModel(
        id: const Uuid().v4(),
        zoneId: zoneId,
        title: clean,
        quantity: quantity.clamp(1, 999),
        isDailyRepeat: isDailyRepeat,
        scheduledDateIso: scheduledDateIso,
        scheduledTime: scheduledTime,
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
      completedDateIso: nextDone ? DateTime.now().toIso8601String() : null,
    );
    await _saveTasks();
    if (nextDone && pendingTasksForZone(old.zoneId).isEmpty) {
      await cancelZoneAlarm(old.zoneId);
    }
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
    required bool isDailyRepeat,
    required int quantity,
    String? scheduledDateIso,
    String? scheduledTime,
  }) async {
    final idx = _tasks.indexWhere((t) => t.id == taskId);
    if (idx == -1) return;
    _tasks[idx] = _tasks[idx].copyWith(
      title: title.trim(),
      isDailyRepeat: isDailyRepeat,
      quantity: quantity.clamp(1, 999),
      scheduledDateIso: scheduledDateIso,
      clearScheduledDate: scheduledDateIso == null,
      scheduledTime: scheduledTime,
      clearScheduledTime: scheduledTime == null,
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

  /// Detects Bengali/English voice reminder phrases and automatically adds them to Office/Home checklist.
  static bool isVoiceReminderPhrase(String rawText) {
    final l = rawText.toLowerCase();
    const triggerWords = [
      'রিমাইন্ডার', 'reminder', 'মনে করিয়ে', 'মনে করিয়ে', 'মনে করে দি', 'অ্যালার্ম দাও',
      'এলার্ম দাও', 'চেকলিস্টে', 'কাজ যোগ', 'মসজিদ সাইলেন্ট', 'মসজিদে গেলে',
    ];
    return triggerWords.any(l.contains);
  }

  Future<({String zoneName, String taskTitle})?> addFromVoiceText(String rawText) async {
    await init();
    final clean = rawText.trim();
    if (clean.isEmpty) return null;
    final l = clean.toLowerCase();

    final isHome = l.contains('বাসা') || l.contains('বাড়ি') || l.contains('বাড়ি') || l.contains('home');
    final isDaily = l.contains('প্রতিদিন') || l.contains('রোজ') || l.contains('daily');

    final targetZone = _zones.firstWhere(
      (z) => z.type == (isHome ? ZoneType.home : ZoneType.office),
      orElse: () => _zones.first,
    );

    var taskTitle = clean
        .replaceAll(RegExp(r'[।\.!?]+$'), '')
        .replaceAll(RegExp(r'(রিমাইন্ডার\s*(দাও|সেট কর|সেট করো|যোগ কর|যোগ করো|রাখো)?|মনে\s*করি[য়েয়ে]\s*(দিও|দাও|দেন)?|অ্যালার্ম\s*দাও|এলার্ম\s*দাও|reminder)', caseSensitive: false), '')
        .replaceAll(RegExp(r'^(অফিসে\s*গি[য়েয়ে]|অফিসের\s*জন্য|অফিসে|বাসায়\s*গি[য়েয়ে]|বাসায়\s*গি[য়েয়ে]|বাসার\s*জন্য|বাসায়|বাসায়|প্রতিদিন)\s*', caseSensitive: false), '')
        .trim();
    if (taskTitle.isEmpty) taskTitle = clean;

    await addTask(zoneId: targetZone.id, title: taskTitle, isDailyRepeat: isDaily);
    return (zoneName: targetZone.name, taskTitle: taskTitle);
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

  Future<bool> setSilentMode(bool silent) async {
    if (kIsWeb) return false;
    try {
      return (await _channel.invokeMethod<bool>('setSilentMode', {'silent': silent})) == true;
    } catch (_) {
      return false;
    }
  }
}
