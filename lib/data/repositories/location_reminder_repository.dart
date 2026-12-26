import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../core/services/phone_ringer_service.dart';
import '../models/location_reminder_models.dart';

/// Smart Location Geofence Reminder & Mosque Auto-Silent Repository.
/// - Monitors GPS position with High Accuracy (Geolocator)
/// - Auto-triggers Office / Home checklist hourly alarms when INSIDE the zone
/// - Auto-pauses alarms when EXITING the zone
/// - Auto-silences phone when ENTERING a saved Mosque zone and restores previous ring mode on EXIT
class LocationReminderRepository extends ChangeNotifier {
  static const String _storageKey = 'tolate_location_reminders_v1';
  static final FlutterLocalNotificationsPlugin _notifPlugin =
      FlutterLocalNotificationsPlugin();
  static bool _notifInitialized = false;

  final List<LocationZoneModel> _zones = [];
  final List<LocationTaskModel> _tasks = [];

  bool _isMonitoring = false;
  Position? _lastPosition;
  String? _savedRingerModeBeforeMosque;
  bool _mosqueSilentActive = false;
  StreamSubscription<Position>? _positionSub;
  Timer? _hourlyCheckTimer;

  LocationReminderRepository() {
    _load();
  }

  List<LocationZoneModel> get zones => List.unmodifiable(_zones);
  List<LocationTaskModel> get tasks => List.unmodifiable(_tasks);
  bool get isMonitoring => _isMonitoring;
  Position? get lastPosition => _lastPosition;
  bool get mosqueSilentActive => _mosqueSilentActive;

  List<LocationZoneModel> zonesByType(LocationZoneType type) =>
      _zones.where((z) => z.type == type).toList();

  List<LocationTaskModel> pendingTasksByType(LocationZoneType type) =>
      _tasks.where((t) => t.zoneType == type && !t.isCompleted).toList();

  List<LocationTaskModel> get completedTasks =>
      _tasks.where((t) => t.isCompleted).toList();

  double? distanceToZone(LocationZoneModel zone) {
    final pos = _lastPosition;
    if (pos == null) return null;
    return Geolocator.distanceBetween(
      pos.latitude,
      pos.longitude,
      zone.latitude,
      zone.longitude,
    );
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    _hourlyCheckTimer?.cancel();
    super.dispose();
  }

  Future<void> _ensureNotifications() async {
    if (_notifInitialized || kIsWeb) return;
    try {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      await _notifPlugin.initialize(
        settings: const InitializationSettings(android: androidInit),
      );
      _notifInitialized = true;
    } catch (_) {}
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        _zones
          ..clear()
          ..addAll((decoded['zones'] as List<dynamic>? ?? [])
              .map((e) => LocationZoneModel.fromJson(e as Map<String, dynamic>)));
        _tasks
          ..clear()
          ..addAll((decoded['tasks'] as List<dynamic>? ?? [])
              .map((e) => LocationTaskModel.fromJson(e as Map<String, dynamic>)));
        _isMonitoring = decoded['isMonitoring'] as bool? ?? false;
        notifyListeners();
        if (_isMonitoring && _zones.isNotEmpty) {
          startMonitoring();
        }
      }
    } catch (_) {}
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey,
        jsonEncode({
          'zones': _zones.map((z) => z.toJson()).toList(),
          'tasks': _tasks.map((t) => t.toJson()).toList(),
          'isMonitoring': _isMonitoring,
        }),
      );
    } catch (_) {}
  }

  // ---------------------------------------------------------------------------
  // ZONE CRUD
  // ---------------------------------------------------------------------------

  Future<LocationZoneModel> addOrUpdateZone({
    String? existingId,
    required String name,
    required LocationZoneType type,
    required double latitude,
    required double longitude,
    double radiusMeters = 60,
    bool autoSilentEnabled = false,
    String silentMode = 'silent',
  }) async {
    final idx = existingId != null
        ? _zones.indexWhere((z) => z.id == existingId)
        : -1;
    LocationZoneModel saved;
    if (idx != -1) {
      saved = _zones[idx].copyWith(
        name: name.trim(),
        type: type,
        latitude: latitude,
        longitude: longitude,
        radiusMeters: radiusMeters.clamp(25, 500),
        autoSilentEnabled: autoSilentEnabled,
        silentMode: silentMode,
      );
      _zones[idx] = saved;
    } else {
      saved = LocationZoneModel(
        id: const Uuid().v4(),
        name: name.trim(),
        type: type,
        latitude: latitude,
        longitude: longitude,
        radiusMeters: radiusMeters.clamp(25, 500),
        autoSilentEnabled: autoSilentEnabled || type == LocationZoneType.mosque,
        silentMode: silentMode,
        createdAt: DateTime.now(),
      );
      _zones.insert(0, saved);
    }
    notifyListeners();
    await _save();
    if (!_isMonitoring) {
      await startMonitoring();
    } else {
      await checkLocationNow();
    }
    return saved;
  }

  Future<void> toggleZoneActive(String zoneId) async {
    final idx = _zones.indexWhere((z) => z.id == zoneId);
    if (idx == -1) return;
    _zones[idx] = _zones[idx].copyWith(isActive: !_zones[idx].isActive);
    notifyListeners();
    await _save();
  }

  Future<void> updateZoneRadius(String zoneId, double radiusMeters) async {
    final idx = _zones.indexWhere((z) => z.id == zoneId);
    if (idx == -1) return;
    _zones[idx] = _zones[idx].copyWith(radiusMeters: radiusMeters.clamp(25, 500));
    notifyListeners();
    await _save();
  }

  Future<void> updateZoneSilentMode(String zoneId, String silentMode) async {
    final idx = _zones.indexWhere((z) => z.id == zoneId);
    if (idx == -1) return;
    _zones[idx] = _zones[idx].copyWith(silentMode: silentMode);
    notifyListeners();
    await _save();
  }

  Future<void> deleteZone(String zoneId) async {
    _zones.removeWhere((z) => z.id == zoneId);
    notifyListeners();
    await _save();
  }

  // ---------------------------------------------------------------------------
  // TASK CRUD + QUANTITY (+/-) + SNOOZE + COMPLETE
  // ---------------------------------------------------------------------------

  Future<LocationTaskModel> addTask({
    required LocationZoneType zoneType,
    String? zoneId,
    required String title,
    String? note,
    int targetQuantity = 1,
    int repeatIntervalMinutes = 60,
    bool isUrgent = false,
  }) async {
    final resolvedZoneId = zoneId ??
        (_zones.any((z) => z.type == zoneType)
            ? _zones.firstWhere((z) => z.type == zoneType).id
            : zoneType.name);

    final task = LocationTaskModel(
      id: const Uuid().v4(),
      zoneId: resolvedZoneId,
      zoneType: zoneType,
      title: title.trim(),
      note: note?.trim().isNotEmpty == true ? note!.trim() : null,
      targetQuantity: targetQuantity.clamp(1, 999),
      completedQuantity: 0,
      repeatIntervalMinutes: repeatIntervalMinutes.clamp(10, 720),
      isUrgent: isUrgent,
      createdAt: DateTime.now(),
    );
    _tasks.insert(0, task);
    notifyListeners();
    await _save();
    return task;
  }

  Future<void> adjustTargetQuantity(String taskId, int delta) async {
    final idx = _tasks.indexWhere((t) => t.id == taskId);
    if (idx == -1) return;
    final old = _tasks[idx];
    final newTarget = (old.targetQuantity + delta).clamp(1, 999);
    final newCompleted = old.completedQuantity.clamp(0, newTarget);
    final completedNow = newCompleted >= newTarget;
    _tasks[idx] = old.copyWith(
      targetQuantity: newTarget,
      completedQuantity: newCompleted,
      isCompleted: completedNow,
      completedAt: completedNow ? DateTime.now() : null,
      clearCompletedAt: !completedNow,
    );
    notifyListeners();
    await _save();
  }

  Future<void> adjustCompletedQuantity(String taskId, int delta) async {
    final idx = _tasks.indexWhere((t) => t.id == taskId);
    if (idx == -1) return;
    final old = _tasks[idx];
    final newCompleted = (old.completedQuantity + delta).clamp(0, old.targetQuantity);
    final completedNow = newCompleted >= old.targetQuantity;
    _tasks[idx] = old.copyWith(
      completedQuantity: newCompleted,
      isCompleted: completedNow,
      completedAt: completedNow ? DateTime.now() : null,
      clearCompletedAt: !completedNow,
    );
    notifyListeners();
    await _save();
  }

  Future<void> toggleTaskCompleted(String taskId) async {
    final idx = _tasks.indexWhere((t) => t.id == taskId);
    if (idx == -1) return;
    final old = _tasks[idx];
    final next = !old.isCompleted;
    _tasks[idx] = old.copyWith(
      isCompleted: next,
      completedQuantity: next ? old.targetQuantity : 0,
      completedAt: next ? DateTime.now() : null,
      clearCompletedAt: !next,
      clearSnooze: true,
    );
    notifyListeners();
    await _save();
  }

  Future<void> snoozeTask(String taskId, {int minutes = 60}) async {
    final idx = _tasks.indexWhere((t) => t.id == taskId);
    if (idx == -1) return;
    _tasks[idx] = _tasks[idx].copyWith(
      snoozedUntil: DateTime.now().add(Duration(minutes: minutes)),
    );
    notifyListeners();
    await _save();
  }

  Future<void> deleteTask(String taskId) async {
    _tasks.removeWhere((t) => t.id == taskId);
    notifyListeners();
    await _save();
  }

  // ---------------------------------------------------------------------------
  // LIVE GPS GEOFENCE MONITOR + HOURLY ALARM + MOSQUE AUTO-SILENT
  // ---------------------------------------------------------------------------

  Future<bool> startMonitoring() async {
    if (kIsWeb) return false;
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return false;

    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied ||
        perm == LocationPermission.deniedForever) {
      return false;
    }

    await _ensureNotifications();
    _isMonitoring = true;
    await _save();

    await _positionSub?.cancel();
    _positionSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 12,
      ),
    ).listen(
      (pos) => _evaluatePosition(pos),
      onError: (_) {},
    );

    _hourlyCheckTimer?.cancel();
    _hourlyCheckTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => _checkDueHourlyAlarms(),
    );

    await checkLocationNow();
    notifyListeners();
    return true;
  }

  Future<void> stopMonitoring() async {
    await _positionSub?.cancel();
    _positionSub = null;
    _hourlyCheckTimer?.cancel();
    _hourlyCheckTimer = null;
    _isMonitoring = false;
    notifyListeners();
    await _save();
  }

  Future<Position?> checkLocationNow() async {
    if (kIsWeb) return null;
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
      await _evaluatePosition(pos);
      return pos;
    } catch (_) {
      return null;
    }
  }

  Future<void> _evaluatePosition(Position pos) async {
    _lastPosition = pos;
    bool anyInsideMosque = false;
    String activeMosqueSilentMode = 'silent';
    String activeMosqueName = 'মসজিদ';
    bool changed = false;

    for (int i = 0; i < _zones.length; i++) {
      final z = _zones[i];
      if (!z.isActive) continue;
      final dist = Geolocator.distanceBetween(
        pos.latitude,
        pos.longitude,
        z.latitude,
        z.longitude,
      );
      final nowInside = dist <= z.radiusMeters;
      final wasInside = z.isCurrentlyInside;

      if (nowInside != wasInside) {
        _zones[i] = z.copyWith(isCurrentlyInside: nowInside);
        changed = true;
        if (nowInside && z.type != LocationZoneType.mosque) {
          // Just entered Office or Home -> immediately fire pending checklist alarm!
          await _fireZoneReminderNotification(
            zone: _zones[i],
            justEntered: true,
          );
        }
      }

      if (nowInside && z.type == LocationZoneType.mosque && z.autoSilentEnabled) {
        anyInsideMosque = true;
        activeMosqueSilentMode = z.silentMode;
        activeMosqueName = z.name;
      }
    }

    // Handle Mosque Auto-Silent entry & exit
    if (anyInsideMosque && !_mosqueSilentActive) {
      _savedRingerModeBeforeMosque = await PhoneRingerService.getRingerMode();
      await PhoneRingerService.setRingerMode(activeMosqueSilentMode);
      _mosqueSilentActive = true;
      changed = true;
      await _showNotification(
        id: 99101,
        title: '🕌 $activeMosqueName — ফোন সাইলেন্ট করা হয়েছে',
        body: 'আপনি মসজিদের এরিয়ায় প্রবেশ করেছেন। বের হলেই ফোন আবার নরমাল মোডে ফিরে যাবে।',
        silent: true,
      );
    } else if (!anyInsideMosque && _mosqueSilentActive) {
      final restoreMode = _savedRingerModeBeforeMosque ?? 'normal';
      await PhoneRingerService.setRingerMode(restoreMode);
      _mosqueSilentActive = false;
      changed = true;
      await _showNotification(
        id: 99102,
        title: '🔊 মসজিদ মোড বন্ধ হয়েছে',
        body: 'আপনি মসজিদ এলাকা থেকে বের হয়েছেন। ফোন আগের নরমাল মোডে ফিরেছে।',
        silent: false,
      );
    }

    await _checkDueHourlyAlarms();
    if (changed) {
      await _save();
    }
    notifyListeners();
  }

  Future<void> _checkDueHourlyAlarms() async {
    final now = DateTime.now();
    bool updated = false;

    for (final zone in _zones) {
      if (!zone.isActive || !zone.isCurrentlyInside) continue;
      if (zone.type == LocationZoneType.mosque) continue;

      final dueTasks = <LocationTaskModel>[];
      for (int i = 0; i < _tasks.length; i++) {
        final t = _tasks[i];
        if (t.isCompleted || t.zoneType != zone.type) continue;
        if (t.snoozedUntil != null && now.isBefore(t.snoozedUntil!)) continue;

        final last = t.lastNotifiedAt;
        if (last == null ||
            now.difference(last).inMinutes >= t.repeatIntervalMinutes) {
          dueTasks.add(t);
          _tasks[i] = t.copyWith(lastNotifiedAt: now);
          updated = true;
        }
      }

      if (dueTasks.isNotEmpty) {
        await _fireZoneReminderNotification(
          zone: zone,
          justEntered: false,
          overrideTasks: dueTasks,
        );
      }
    }

    if (updated) {
      await _save();
      notifyListeners();
    }
  }

  Future<void> _fireZoneReminderNotification({
    required LocationZoneModel zone,
    required bool justEntered,
    List<LocationTaskModel>? overrideTasks,
  }) async {
    final tasks = overrideTasks ?? pendingTasksByType(zone.type);
    if (tasks.isEmpty) return;

    final preview = tasks
        .take(3)
        .map((t) => t.targetQuantity > 1
            ? '${t.title} (${t.completedQuantity}/${t.targetQuantity})'
            : t.title)
        .join(' • ');

    final title = justEntered
        ? '📍 ${zone.name}-এ পৌঁছেছেন! (${tasks.length}টি কাজ বাকি)'
        : '⏰ ${zone.name} রিমাইন্ডার (${tasks.length}টি কাজ বাকি)';

    await _showNotification(
      id: 99200 + zone.type.index,
      title: title,
      body: preview,
      silent: false,
    );
  }

  Future<void> _showNotification({
    required int id,
    required String title,
    required String body,
    required bool silent,
  }) async {
    if (kIsWeb) return;
    await _ensureNotifications();
    try {
      final androidDetails = AndroidNotificationDetails(
        silent ? 'tolate_mosque_silent_channel' : 'tolate_location_alarm_channel',
        silent ? 'মসজিদ অটো-সাইলেন্ট' : 'লোকেশন টাস্ক অ্যালার্ম',
        channelDescription: silent
            ? 'মসজিদে প্রবেশ ও প্রস্থানের অটো-সাইলেন্ট স্ট্যাটাস'
            : 'অফিস ও বাসার পেন্ডিং কাজের প্রতি ঘণ্টার অ্যালার্ম',
        importance: silent ? Importance.low : Importance.max,
        priority: silent ? Priority.low : Priority.high,
        playSound: !silent,
        enableVibration: !silent,
      );
      await _notifPlugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(android: androidDetails),
      );
    } catch (_) {}
  }
}
