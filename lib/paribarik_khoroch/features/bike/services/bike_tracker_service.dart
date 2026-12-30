import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../../core/services/cloud_sync_service.dart';
import '../../../core/services/gemini_ai_service.dart';
import '../../../shared/controllers/finance_provider.dart';
import '../../../shared/enums/transaction_type.dart';
import '../../../shared/models/transaction_model.dart';
import '../../smart_location/models/location_zone_model.dart';
import '../../smart_location/services/smart_location_service.dart';
import '../models/bike_tracker_models.dart';

class BikeTrackerService extends ChangeNotifier {
  static final BikeTrackerService instance = BikeTrackerService._();
  BikeTrackerService._();

  static const _prefProfileKey = 'bike_tracker_profile_v1';
  static const _prefLogsKey = 'bike_tracker_logs_v1';
  static const _models = ['gemini-3-flash-preview', 'gemini-3.5-flash-lite', 'gemini-2.5-flash'];

  BikeProfileModel _profile = const BikeProfileModel();
  List<BikeLogEntry> _logs = [];
  bool _loaded = false;

  BikeProfileModel get profile => _profile;
  List<BikeLogEntry> get logs => List.unmodifiable(_logs);

  List<BikeLogEntry> get fuelLogs =>
      _logs.where((e) => e.isFuel).toList()..sort((a, b) => a.date.compareTo(b.date));

  List<BikeLogEntry> get oilLogs =>
      _logs.where((e) => e.isOil).toList()..sort((a, b) => b.date.compareTo(a.date));

  double get latestOdometerKm {
    if (_logs.isEmpty) return 0;
    return _logs.map((e) => e.odometerKm).reduce((a, b) => a > b ? a : b);
  }

  BikeLogEntry? get lastOilChange => oilLogs.isNotEmpty ? oilLogs.first : null;

  double get kmSinceLastOilChange {
    final lastOil = lastOilChange;
    if (lastOil == null) return 0;
    final diff = latestOdometerKm - lastOil.odometerKm;
    return diff > 0 ? diff : 0;
  }

  double get remainingKmForOilChange {
    final lastOil = lastOilChange;
    if (lastOil == null) return _profile.oilChangeIntervalKm.toDouble();
    return _profile.oilChangeIntervalKm - kmSinceLastOilChange;
  }

  Future<void> init() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    final rawProf = prefs.getString(_prefProfileKey);
    if (rawProf != null && rawProf.isNotEmpty) {
      try {
        _profile = BikeProfileModel.fromMap(Map<String, dynamic>.from(jsonDecode(rawProf)));
      } catch (_) {}
    }
    final rawLogs = prefs.getString(_prefLogsKey);
    if (rawLogs != null && rawLogs.isNotEmpty) {
      try {
        final list = jsonDecode(rawLogs) as List;
        _logs = list.whereType<Map>().map((e) => BikeLogEntry.fromMap(Map<String, dynamic>.from(e))).toList();
      } catch (_) {}
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefProfileKey, jsonEncode(_profile.toMap()));
    await prefs.setString(_prefLogsKey, jsonEncode(_logs.map((e) => e.toMap()).toList()));
    notifyListeners();
    _backupToCloud();
  }

  Future<void> _backupToCloud() async {
    try {
      if (Firebase.apps.isEmpty) return;
      final code = CloudSyncService.instance.familyCode;
      await FirebaseFirestore.instance
          .collection('families')
          .doc(code)
          .collection('bike_tracker')
          .doc('data')
          .set({
        'profile': _profile.toMap(),
        'logs': _logs.map((e) => e.toMap()).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  Future<void> updateProfile(BikeProfileModel updated) async {
    _profile = updated;
    await _persist();
  }

  Future<void> deleteLog(String id) async {
    _logs.removeWhere((e) => e.id == id);
    await _persist();
  }

  Future<void> addEntry({
    required FinanceProvider finance,
    required String type, // 'fuel' | 'oil'
    required DateTime date,
    required double odometerKm,
    required double amount,
    double? liters,
    required String paidBy,
    String? photoPath,
    String? note,
    bool alsoAddToLedger = true,
  }) async {
    final entry = BikeLogEntry(
      id: const Uuid().v4(),
      type: type,
      date: date,
      odometerKm: odometerKm,
      amount: amount,
      liters: liters,
      paidBy: paidBy,
      photoPath: photoPath,
      note: note,
    );
    _logs.add(entry);
    await _persist();

    if (alsoAddToLedger && amount > 0) {
      final isCard = paidBy.toLowerCase().contains('card');
      final isOil = type == 'oil';
      await finance.addTransaction(TransactionModel(
        id: const Uuid().v4(),
        type: isCard ? TransactionType.creditCardPurchase : TransactionType.expense,
        date: date,
        amount: amount,
        quantity: isOil ? 1 : liters,
        unit: isOil ? 'ltr' : (liters != null && liters > 0 ? 'ltr' : null),
        unitPrice: (liters != null && liters > 0) ? amount / liters : null,
        paidBy: paidBy,
        enteredBy: finance.settings.activeUser,
        forWhom: finance.settings.activeUser,
        category: 'Fuel / Bike',
        subcategory: isOil ? 'Engine Oil (Mobil)' : 'Bike Fuel',
        item: isOil
            ? '${_profile.bikeName} মোবিল চেঞ্জ (${odometerKm.toStringAsFixed(0)} km)'
            : '${_profile.bikeName} তেল (${odometerKm.toStringAsFixed(0)} km)',
        note: (note != null && note.trim().isNotEmpty) ? note.trim() : 'Odometer: ${odometerKm.toStringAsFixed(0)} km',
      ));
    }

    await _checkAndScheduleOilAlarmIfNeeded();
  }

  Future<void> _checkAndScheduleOilAlarmIfNeeded() async {
    final lastOil = lastOilChange;
    if (lastOil == null) return;
    final remaining = remainingKmForOilChange;
    final svc = SmartLocationService.instance;
    await svc.init();

    // Clear old oil reminders first
    final old = svc.tasks.where((t) => t.title.contains('মোবিল চেঞ্জ')).toList();
    for (final t in old) {
      await svc.deleteTask(t.id);
    }

    if (remaining <= 100) {
      final now = DateTime.now();
      final fireAt = now.add(const Duration(minutes: 15));
      final dateIso = '${fireAt.year}-${fireAt.month.toString().padLeft(2, '0')}-${fireAt.day.toString().padLeft(2, '0')}';
      final timeStr = '${fireAt.hour.toString().padLeft(2, '0')}:${fireAt.minute.toString().padLeft(2, '0')}';
      final msg = remaining <= 0
          ? '${_profile.bikeName}-এর মোবিল চেঞ্জ করুন! (${remaining.abs().toStringAsFixed(0)} কিমি ওভার হয়ে গেছে)'
          : '${_profile.bikeName}-এর মোবিল চেঞ্জ করতে হবে (আর ${remaining.toStringAsFixed(0)} কিমি বাকি)';
      await svc.addTask(
        zoneId: 'quick_alarm',
        title: msg,
        priority: TaskPriority.urgent,
        customIntervalMinutes: 180,
        repeatType: TaskRepeatType.daily,
        scheduledDateIso: dateIso,
        scheduledTime: timeStr,
        scheduledTimes: [timeStr],
      );
    }
  }

  /// Reads the total odometer kilometer reading from a motorcycle dashboard/meter photo via Gemini Vision.
  static Future<double?> readOdometerFromImage(File imageFile) async {
    try {
      final apiKey = await GeminiAiService.getApiKey();
      final bytes = await imageFile.readAsBytes();
      final b64 = base64Encode(bytes);
      final lower = imageFile.path.toLowerCase();
      final mime = lower.endsWith('.png') ? 'image/png' : (lower.endsWith('.webp') ? 'image/webp' : 'image/jpeg');

      const prompt = '''
Look at this motorcycle speedometer / odometer dashboard photo.
Read the TOTAL ODOMETER kilometer reading (usually 4 to 6 digits like 24580 or 12345.6 — ignore the speed dial numbers 0, 20, 40, 60, 80, 100 and ignore trip meter if main ODO is visible).
If the last white/red digit on a mechanical odometer is 1/10th km (tenths), treat it as decimal (e.g. 24580.4) or whole km.
Return ONLY valid JSON: {"odometerKm": 24580}
If no odometer number is visible, return {"odometerKm": 0}.
''';

      final body = jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': prompt},
              {'inline_data': {'mime_type': mime, 'data': b64}},
            ]
          }
        ],
        'generationConfig': {
          'temperature': 0.0,
          'responseMimeType': 'application/json',
        },
      });

      for (final model in _models) {
        try {
          final uri = Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey');
          final res = await http
              .post(uri, headers: {'Content-Type': 'application/json'}, body: body)
              .timeout(const Duration(seconds: 25));
          if (res.statusCode == 200) {
            final decoded = jsonDecode(res.body);
            final text = decoded['candidates']?[0]?['content']?['parts']?[0]?['text']?.toString() ?? '';
            final clean = text.replaceAll('```json', '').replaceAll('```', '').trim();
            final map = jsonDecode(clean);
            if (map is Map && map['odometerKm'] is num) {
              final val = (map['odometerKm'] as num).toDouble();
              if (val > 0) return val;
            }
          }
        } catch (_) {}
      }
    } catch (_) {}
    return null;
  }
}
